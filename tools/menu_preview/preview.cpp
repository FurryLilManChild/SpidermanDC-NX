// DreamBase-NX: renders the port menu and the controls screen (patch 0049's theme) over a stand-in
// picture, to PPM files, so a change to the menus can be looked at without a game or a window.
// tools/menu_preview/preview.ps1 builds and runs it against the patched dream-recomp sources and
// turns the output into PNGs in out/menu_preview. The picture underneath is drawn here (sky,
// buildings, road), never taken from a game.
#include <cstdio>
#include <cmath>
#include <string>
#include <vector>
#include "dream/render/port_menu.h"
#include "dream/render/input_menu.h"
#include "dream/render/ui_theme.h"
using namespace dream::render;

static std::vector<std::uint32_t> scene(unsigned w, unsigned h) {
    std::vector<std::uint32_t> px(w * h);
    for (unsigned y = 0; y < h; ++y)
        for (unsigned x = 0; x < w; ++x) {
            float fy = float(y) / h, fx = float(x) / w;
            unsigned r, g, b;
            if (fy < 0.45f) { r = 90 + unsigned(80 * fy); g = 160 + unsigned(60 * fy); b = 230; }
            else { r = 120 + unsigned(40 * std::sin(fx * 40)); g = 110; b = 95; }
            if (fy > 0.3f && fy < 0.6f && std::fmod(fx * 8, 1.f) < 0.5f) { r = 200; g = 190; b = 170; }
            if (fy > 0.7f && std::fabs(fx - 0.5f) < 0.08f) { r = 240; g = 210; b = 40; }
            px[y * w + x] = 0xFF000000u | (b << 16) | (g << 8) | r;
        }
    return px;
}
static void save(const std::string& name, const std::vector<std::uint32_t>& px, unsigned w, unsigned h) {
    FILE* f = std::fopen(name.c_str(), "wb");
    std::fprintf(f, "P6\n%u %u\n255\n", w, h);
    for (auto p : px) { unsigned char c[3] = {(unsigned char)p, (unsigned char)(p >> 8), (unsigned char)(p >> 16)}; std::fwrite(c, 1, 3, f); }
    std::fclose(f);
}
int main() {
    for (unsigned w : {640u, 1280u}) {
        unsigned h = w * 3 / 4;
        PortOptions o; o.show_fps = true; o.volume = 70; o.cpu_mhz = 1224;
        { PortMenu m; m.open(o, true); m.move(1); m.move(1); auto px = scene(w, h); m.draw(px.data(), w, w, h);
          save("port_" + std::to_string(w) + ".ppm", px, w, h); }
        { PortMenu m; m.open(o, true);
          m.hints = {{"+", "MOVE", ui::kButtonKey}, {"A", "CHOOSE", ui::kButtonA}, {"B", "RESUME", ui::kButtonB}};
          for (int i = 0; i < 5; ++i) m.move(1);
          auto px = scene(w, h); m.draw(px.data(), w, w, h); save("port_switch_" + std::to_string(w) + ".ppm", px, w, h); }
        { InputMenu m; Bindings b; m.open(b); auto px = scene(w, h); m.draw(px.data(), w, w, h, {"KEYBOARD", "PRO CONTROLLER"});
          save("controls_" + std::to_string(w) + ".ppm", px, w, h); }
        { InputMenu m; Bindings b; m.open(b); for (int i = 0; i < 15; ++i) m.move(1); auto px = scene(w, h); m.draw(px.data(), w, w, h, {"KEYBOARD"});
          save("controls_scrolled_" + std::to_string(w) + ".ppm", px, w, h); }
    }
    // A 16:9 frame, with the clock rows hidden (the PC)
    { unsigned w = 1280, h = 720; PortMenu m; PortOptions o; m.open(o, false); auto px = scene(w, h); m.draw(px.data(), w, w, h); save("port_wide.ppm", px, w, h); }
    std::puts("ok");
}
