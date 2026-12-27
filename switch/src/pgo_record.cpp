// DreamBase-NX: the recording build's side of a profile-guided build (cmake -DDREAMBASE_PGO=RECORD,
// tools/win/build_switch.ps1 -Record).
//
// The game's code and the runtime are compiled with counters on their branches. GCC would write
// them from an exit handler, to the PC's paths; here a thread writes them to the SD card once a
// minute and once more at the end, as one stream (libgcov's gcfn and gcda records), so a run that
// ends from the HOME menu loses a minute at most. tools/pgo_merge.py turns the streams into the
// files the compiler reads.
//
//   logs/pgo/counts_NN.gcfn   one per launch, never overwritten by a later one
#include <switch.h>

#include <sys/stat.h>

#include <cstdio>
#include <cstdlib>
#include <string>
#include <vector>

#include "dream_port_config.h"

extern "C" {
#include <gcov.h>
// The linker's: the section -fprofile-info-section=gcov_info fills, one pointer per source file.
extern const gcov_info* const __start_gcov_info[];
extern const gcov_info* const __stop_gcov_info[];
}

namespace {

constexpr const char* kDir = DREAM_PORT_SD_DIR "/logs/pgo";
constexpr int kEverySeconds = 60;

Thread g_thread;
bool g_started = false;
UEvent g_stop;
std::string g_path;
std::vector<unsigned char> g_out;

void put(const void* p, unsigned n, void*) {
    const auto* b = static_cast<const unsigned char*>(p);
    g_out.insert(g_out.end(), b, b + n);
}
void name(const char* file, void* arg) { __gcov_filename_to_gcfn(file, put, arg); }
void* allocate(unsigned n, void*) { return std::malloc(n); }

// The game runs on meanwhile: a counter may be a few steps behind its neighbour, which the compiler
// allows for (-fprofile-correction).
void write_counts(const char* when) {
    const u64 t0 = armGetSystemTick();
    g_out.clear();
    int files = 0;
    for (const gcov_info* const* p = __start_gcov_info; p != __stop_gcov_info; ++p, ++files)
        __gcov_info_to_gcda(*p, name, put, allocate, nullptr);
    const u64 t1 = armGetSystemTick();
    // Written beside the last one and then moved over it, so there is always one whole file. The SD
    // card's FAT refuses a rename onto an existing file: delete, then rename.
    const std::string tmp = g_path + ".tmp";
    bool ok = false;
    if (FILE* f = std::fopen(tmp.c_str(), "wb")) {
        ok = std::fwrite(g_out.data(), 1, g_out.size(), f) == g_out.size();
        ok = std::fclose(f) == 0 && ok;
    }
    if (ok) {
        std::remove(g_path.c_str());
        ok = std::rename(tmp.c_str(), g_path.c_str()) == 0;
    }
    std::printf("[record] %s: %zu bytes from %d source files, collected in %llu ms, written in %llu ms%s\n", when,
                g_out.size(), files, static_cast<unsigned long long>(armTicksToNs(t1 - t0) / 1000000),
                static_cast<unsigned long long>(armTicksToNs(armGetSystemTick() - t1) / 1000000),
                ok ? "" : ": FAILED");
    std::fflush(stdout);
}

void recorder(void*) {
    while (R_FAILED(waitSingle(waiterForUEvent(&g_stop), kEverySeconds * 1'000'000'000ull)))
        write_counts("counts");
}

}  // namespace

void pgo_record_start() {
    mkdir(DREAM_PORT_SD_DIR "/logs", 0777);
    mkdir(kDir, 0777);
    for (int n = 1; n < 1000; ++n) {
        char path[128];
        std::snprintf(path, sizeof path, "%s/counts_%02d.gcfn", kDir, n);
        struct stat st;
        if (stat(path, &st) != 0) {
            g_path = path;
            break;
        }
    }
    ueventCreate(&g_stop, false);
    // Core 2, below the sound processor and the disc worker: the game's core is never touched.
    const Result rc = threadCreate(&g_thread, recorder, nullptr, nullptr, 0x10000, 0x3B, 2);
    g_started = R_SUCCEEDED(rc) && R_SUCCEEDED(threadStart(&g_thread));
    std::printf("[record] RECORDING BUILD: slower than a normal one; counts go to %s every %d s%s\n",
                g_path.c_str(), kEverySeconds, g_started ? "" : ": NO THREAD, only at the end");
}

void pgo_record_stop() {
    if (g_started) {
        ueventSignal(&g_stop);
        threadWaitForExit(&g_thread);
        threadClose(&g_thread);
        g_started = false;
    }
    write_counts("counts at the end");
}
