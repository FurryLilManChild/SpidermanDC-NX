// DreamBase-NX frame probe. Draws whole captured frames (the PC build's F11 captures,
// capture-NNN.ta, .vram and .vram.regs) through NVK, with the game's own renderer exactly as the
// port uses it (vk::Offscreen and vk::Renderer, per-triangle translucency), and through deko3d
// (frameprobe_dk.cpp, the same work written for deko3d). It measures what docs/renderer.md says
// decides between them: the render thread's CPU time per frame. Also the GPU time, the wait, and
// whether both drew the same picture.
//
// On the Switch: put the captures in sdmc:/switch/<id>/frameprobe/, run the NRO, read
// sdmc:/switch/<id>/frameprobe.txt. The CPU runs at the port's first-run clock; GPU and memory
// clocks are left as they are and logged.
#include <dirent.h>

#include <algorithm>
#include <chrono>
#include <cmath>
#include <cstdarg>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#ifdef __SWITCH__
#include <switch.h>
#endif

#include "dream/render/background.h"
#include "dream/render/display_list.h"
#include "dream/render/port_identity.h"
#include "dream/render/vk/context.h"
#include "dream/render/vk/offscreen.h"
#include "dream/render/vk/renderer.h"
#include "frameprobe.h"

// dream_port_config.h (from games/<id>/port.cmake) names the port; these stand in without it.
#ifndef DREAM_PORT_FIRST_RUN_CPU_MHZ
#define DREAM_PORT_FIRST_RUN_CPU_MHZ 1224
#endif
#ifndef DREAM_PORT_TITLE
#define DREAM_PORT_TITLE "DreamBase-NX"
#endif
#ifndef DREAM_PORT_FS_DIR
#define DREAM_PORT_FS_DIR "/switch/dreambase"
#endif

using namespace dream::render;
using Clock = std::chrono::steady_clock;

namespace frameprobe {
namespace {
FILE* g_log = nullptr;
}

void log(const char* fmt, ...) {
    va_list a;
    va_start(a, fmt);
    std::vprintf(fmt, a);
    va_end(a);
    if (g_log) {
        va_start(a, fmt);
        std::vfprintf(g_log, fmt, a);
        va_end(a);
        std::fflush(g_log);  // a crash in the next driver call keeps what was measured
    }
}

namespace {

double ms_since(Clock::time_point t0) {
    return std::chrono::duration<double, std::milli>(Clock::now() - t0).count();
}

std::vector<char> read_file(const std::string& path) {
    std::vector<char> out;
    if (FILE* f = std::fopen(path.c_str(), "rb")) {
        std::fseek(f, 0, SEEK_END);
        out.resize(static_cast<std::size_t>(std::ftell(f)));
        std::fseek(f, 0, SEEK_SET);
        if (std::fread(out.data(), 1, out.size(), f) != out.size())
            out.clear();
        std::fclose(f);
    }
    return out;
}

struct Capture {
    std::string name;
    std::vector<char> ta, vram;
    std::vector<std::uint32_t> regs;
};

std::vector<Capture> load_captures(const std::string& dir) {
    std::vector<std::string> stems;
    if (DIR* d = opendir(dir.c_str())) {
        while (dirent* e = readdir(d)) {
            const std::string n = e->d_name;
            if (n.size() > 3 && n.compare(n.size() - 3, 3, ".ta") == 0)
                stems.push_back(n.substr(0, n.size() - 3));
        }
        closedir(d);
    }
    std::sort(stems.begin(), stems.end());
    if (stems.size() > 12)
        stems.resize(12);  // a run stays a few minutes long
    std::vector<Capture> out;
    for (const std::string& s : stems) {
        Capture c;
        c.name = s;
        c.ta = read_file(dir + s + ".ta");
        c.vram = read_file(dir + s + ".vram");
        const std::vector<char> regs = read_file(dir + s + ".vram.regs");
        if (c.ta.empty() || c.vram.empty() || regs.size() < 8192) {
            log("skipped %s: needs .ta, .vram and .vram.regs\n", s.c_str());
            continue;
        }
        c.regs.resize(regs.size() / 4);
        std::memcpy(c.regs.data(), regs.data(), regs.size());
        out.push_back(std::move(c));
    }
    return out;
}

struct Stats {
    std::vector<double> v;
    void add(double x) { v.push_back(x); }
    double median() {
        if (v.empty())
            return 0;
        std::sort(v.begin(), v.end());
        return v[v.size() / 2];
    }
    double p90() {
        if (v.empty())
            return 0;
        std::sort(v.begin(), v.end());
        return v[std::min(v.size() - 1, v.size() * 9 / 10)];
    }
};

struct ApiStats {
    Stats cpu, wait, gpu, wall;
    double cold_cpu = 0, cold_wall = 0;
};

// Pixels that differ by more than 2 in any channel, and the largest difference.
void compare(const std::uint32_t* a, const std::uint32_t* b, std::size_t n, std::size_t& differ,
             int& worst) {
    differ = 0;
    worst = 0;
    for (std::size_t i = 0; i < n; ++i) {
        int m = 0;
        for (int s = 0; s < 32; s += 8)
            m = std::max(m, std::abs(int((a[i] >> s) & 0xFFu) - int((b[i] >> s) & 0xFFu)));
        if (m > 2)
            ++differ;
        worst = std::max(worst, m);
    }
}

#ifdef __SWITCH__
struct ClockRow {
    PcvModuleId module;
    const char* name;
    ClkrstSession session{};
    std::uint32_t old_hz = 0;
    bool open = false;
};
ClockRow g_clocks[3] = {{PcvModuleId_CpuBus, "CPU"}, {PcvModuleId_GPU, "GPU"}, {PcvModuleId_EMC, "EMC"}};
void clocks_set() {
    if (R_FAILED(clkrstInitialize()))
        return;
    for (ClockRow& c : g_clocks)
        if (R_SUCCEEDED(clkrstOpenSession(&c.session, c.module, 3))) {
            c.open = true;
            clkrstGetClockRate(&c.session, &c.old_hz);
        }
    if (g_clocks[0].open)
        clkrstSetClockRate(&g_clocks[0].session, DREAM_PORT_FIRST_RUN_CPU_MHZ * 1000000u);
    for (ClockRow& c : g_clocks)
        if (c.open) {
            std::uint32_t hz = 0;
            clkrstGetClockRate(&c.session, &hz);
            log("clock %s: %u MHz\n", c.name, hz / 1000000u);
        }
}
void clocks_restore() {
    if (g_clocks[0].open)
        clkrstSetClockRate(&g_clocks[0].session, g_clocks[0].old_hz);
    for (ClockRow& c : g_clocks)
        if (c.open)
            clkrstCloseSession(&c.session);
    clkrstExit();
}
#endif

constexpr int kRounds = 4, kPerRound = 15;  // 60 frames per API per capture, interleaved

}  // namespace
}  // namespace frameprobe

int main(int argc, char** argv) {
    using namespace frameprobe;
#ifdef __SWITCH__
    (void)argc;
    (void)argv;
    const std::string dir = DREAM_PORT_SD_DIR "/frameprobe/";
    g_log = std::fopen(DREAM_PORT_SD_DIR "/frameprobe.txt", "w");
    // The render thread's core in the port (switch_main.cpp pins it to core 0).
    svcSetThreadCoreMask(CUR_THREAD_HANDLE, 0, 1);
    clocks_set();
#else
    const std::string dir = argc > 1 ? std::string(argv[1]) + "/" : "./";
#endif
    log("DreamBase-NX frame probe (%s)\n", DREAM_PORT_TITLE);
    log("Both APIs draw each capture %d times, in %d interleaved rounds of %d; the first frame of\n"
        "each (texture decode and upload, pipeline builds) is reported apart as cold.\n"
        "cpu: render(): guard band cut, textures, recording, submission. wait: until the GPU is\n"
        "done. gpu: between the first and last timestamp. All in ms, median (p90).\n\n",
        kRounds * kPerRound, kRounds, kPerRound);
    std::vector<Capture> captures = load_captures(dir);
    if (captures.empty())
        log("no captures in %s (capture-NNN.ta, .vram, .vram.regs from the PC build's F11)\n",
            dir.c_str());

    vk::Context ctx;
    if (!ctx.create({}, false)) {
        log("NVK: no context: %s\n", ctx.error().c_str());
        return 1;
    }
    log("NVK device: %s\n", ctx.caps().device_name.c_str());
    DkFrame dk;
    const bool dk_ok = dk.create(640, 480);
    if (!dk_ok)
        log("deko3d: %s\n", dk.error().c_str());

    double sum_vk = 0, sum_dk = 0;
    int counted = 0;
    for (const Capture& c : captures) {
        const auto pf = static_cast<PaletteFormat>(c.regs[0x108 / 4] & 3);
        const std::uint32_t stride = (c.regs[0xE4 / 4] & 31u) * 32u;
        const auto t_decode = Clock::now();
        DisplayList dl;
        dl.feed_stream(reinterpret_cast<const std::uint32_t*>(c.ta.data()), c.ta.size() / 4);
        add_background(dl.frame(), c.regs.data(), reinterpret_cast<const std::uint8_t*>(c.vram.data()),
                       c.vram.size());
        const double decode_ms = ms_since(t_decode);
        const Frame& frame = dl.frame();
        log("\n%s: %zu vertices; polygons opaque %zu, punch-through %zu, translucent %zu; display "
            "list decode %.2f ms (the same for both APIs)\n",
            c.name.c_str(), frame.vertices.size(), frame.lists[0].size(), frame.lists[4].size(),
            frame.lists[2].size(), decode_ms);

        // NVK: the port's own renderer, set up as boot_main does for a per-triangle port.
        vk::Offscreen off;
        vk::Renderer r;
        if (!off.create(ctx, 640, 480) || !r.create(ctx, off.render_pass())) {
            log("  NVK: cannot create the renderer: %s %s\n", off.error().c_str(), r.error().c_str());
            continue;
        }
        r.set_memory(reinterpret_cast<const std::uint8_t*>(c.vram.data()), c.vram.size(),
                     c.regs.data() + 0x1000 / 4, pf);
        r.textures().set_stride_width(stride);
        r.sort_triangles = true;
        off.allow_oit = false;
        off.readback = false;
        vk::FrameGeometry g;
        g.alpha_ref = static_cast<float>(c.regs[0x11C / 4] & 0xFFu) / 255.0f;
        dream::render::describe_fog(c.regs.data(), g.fog);  // as boot_main does each render

        GuestMemory mem;
        mem.vram = reinterpret_cast<const std::uint8_t*>(c.vram.data());
        mem.vram_size = c.vram.size();
        mem.palette_ram = c.regs.data() + 0x1000 / 4;
        mem.palette_format = pf;
        mem.stride_width = stride;
        if (dk_ok)
            dk.set_memory(mem);
        FrameInput in;
        in.frame = &frame;
        in.alpha_ref = g.alpha_ref;
        in.fog = g.fog;

        ApiStats vs, ds;
        bool vk_failed = false, dk_failed = !dk_ok;
        std::vector<std::uint32_t> vk_pixels;
        auto run_vk = [&](int n, bool cold) {
            for (int i = 0; i < n && !vk_failed; ++i) {
                const bool last = !cold && i == n - 1;
                off.readback = last && vk_pixels.empty();
                const auto gpu0 = off.gpu;
                const auto t0 = Clock::now();
                if (!off.render(r, frame, g)) {
                    vk_failed = true;
                    break;
                }
                const double cpu = ms_since(t0);
                const auto t1 = Clock::now();
                if (!off.finish()) {
                    vk_failed = true;
                    break;
                }
                const double wait = ms_since(t1);
                const double gpu = off.gpu.frames > gpu0.frames
                                       ? static_cast<double>(off.gpu.total_ns - gpu0.total_ns) / 1e6
                                       : 0.0;
                if (cold) {
                    vs.cold_cpu = cpu;
                    vs.cold_wall = cpu + wait;
                } else {
                    vs.cpu.add(cpu);
                    vs.wait.add(wait);
                    vs.gpu.add(gpu);
                    vs.wall.add(cpu + wait);
                }
                if (off.readback)
                    if (const std::uint32_t* px = off.pixels())
                        vk_pixels.assign(px, px + 640 * 480);
            }
            if (vk_failed)
                log("  NVK: render failed: %s\n", off.error().c_str());
        };
        bool dk_read = false;
        auto run_dk = [&](int n, bool cold) {
            for (int i = 0; i < n && !dk_failed; ++i) {
                const bool readback = !cold && i == n - 1 && !dk_read;
                const auto t0 = Clock::now();
                if (!dk.render(in, readback)) {
                    dk_failed = true;
                    break;
                }
                const double cpu = ms_since(t0);
                const auto t1 = Clock::now();
                if (!dk.finish()) {
                    dk_failed = true;
                    break;
                }
                const double wait = ms_since(t1);
                if (cold) {
                    ds.cold_cpu = cpu;
                    ds.cold_wall = cpu + wait;
                } else {
                    ds.cpu.add(cpu);
                    ds.wait.add(wait);
                    ds.gpu.add(dk.last_gpu_ms());
                    ds.wall.add(cpu + wait);
                }
                dk_read = dk_read || readback;
            }
            if (dk_failed && dk_ok)
                log("  deko3d: render failed: %s\n", dk.error().c_str());
        };
        run_vk(1, true);
        run_dk(1, true);
        for (int round = 0; round < kRounds; ++round) {
            // Alternate which goes first, so neither always follows the other's heat.
            if (round & 1) {
                run_dk(kPerRound, false);
                run_vk(kPerRound, false);
            } else {
                run_vk(kPerRound, false);
                run_dk(kPerRound, false);
            }
        }

        auto line = [](const char* api, ApiStats& s) {
            log("  %-6s cpu %6.2f (%6.2f)  wait %6.2f (%6.2f)  gpu %6.2f (%6.2f)  wall %6.2f  "
                "cold: cpu %7.2f wall %7.2f\n",
                api, s.cpu.median(), s.cpu.p90(), s.wait.median(), s.wait.p90(), s.gpu.median(),
                s.gpu.p90(), s.wall.median(), s.cold_cpu, s.cold_wall);
        };
        if (!vk_failed)
            line("NVK", vs);
        if (!dk_failed)
            line("deko3d", ds);
        if (!vk_failed && !dk_failed) {
            log("  deko3d: %u draws, %u state changes, %u textures\n", dk.draws, dk.state_changes,
                dk.textures);
            const double a = vs.cpu.median(), b = ds.cpu.median();
            if (a > 0) {
                log("  render-thread CPU, deko3d against NVK: %.0f%%\n", 100.0 * b / a);
                sum_vk += a;
                sum_dk += b;
                ++counted;
            }
            if (!vk_pixels.empty() && dk_read) {
                std::size_t differ = 0;
                int worst = 0;
                compare(vk_pixels.data(), dk.pixels(), 640 * 480, differ, worst);
                log("  picture: %zu of 307200 pixels differ by more than 2 (largest %d)\n", differ,
                    worst);
            }
        }
    }
    if (counted)
        log("\nall captures: render-thread CPU, deko3d against NVK: %.0f%% (%.2f ms against %.2f ms "
            "per frame, mean of the medians)\n",
            100.0 * sum_dk / sum_vk, sum_dk / counted, sum_vk / counted);
    log("\ndone\n");
#ifdef __SWITCH__
    clocks_restore();
    if (g_log)
        std::fclose(g_log);
    g_log = nullptr;
    consoleInit(nullptr);
    padConfigureInput(1, HidNpadStyleSet_NpadStandard);
    PadState pad;
    padInitializeDefault(&pad);
    std::printf("DreamBase-NX frame probe: done.\n\nResults are in %s/frameprobe.txt\n\n"
                "Press + to return to the homebrew menu.\n",
                DREAM_PORT_FS_DIR);
    consoleUpdate(nullptr);
    while (appletMainLoop()) {
        padUpdate(&pad);
        if (padGetButtonsDown(&pad) & HidNpadButton_Plus)
            break;
        consoleUpdate(nullptr);
    }
    consoleExit(nullptr);
#endif
    return 0;
}
