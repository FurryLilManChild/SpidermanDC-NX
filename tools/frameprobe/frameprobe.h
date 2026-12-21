// DreamBase-NX frame probe: one whole captured frame drawn through NVK (the game's own renderer)
// and through deko3d (frameprobe_dk.cpp, the same work written for deko3d), with the render
// thread's CPU time measured on each. docs/renderer.md says why: the deko3d question is the render
// thread's CPU, which SA-nx's resolve probe never measured.
#pragma once

#include <cstdint>
#include <string>
#include <vector>

#include "dream/render/display_list.h"
#include "dream/render/fog.h"
#include "dream/render/texture.h"

namespace frameprobe {

void log(const char* fmt, ...);

// What both sides draw: the game's per-triangle path (CT2-nx and every 60 fps port so far:
// opaque, punch-through, then the translucent list sorted per triangle, no per-pixel pass).
struct FrameInput {
    const dream::render::Frame* frame = nullptr;
    float alpha_ref = 1.0f / 255.0f;
    dream::render::FogSettings fog;  // describe_fog of the capture's registers, for both APIs
};

// The texture memory a capture holds, as the renderer's set_memory() takes it.
struct GuestMemory {
    const std::uint8_t* vram = nullptr;
    std::size_t vram_size = 0;
    const std::uint32_t* palette_ram = nullptr;
    dream::render::PaletteFormat palette_format{};
    std::uint32_t stride_width = 0;
};

// One API's numbers for one capture, in milliseconds.
struct Sample {
    double cpu = 0;   // render(): guard band, texture work, recording, submission
    double wait = 0;  // finish(): waiting for the GPU
    double gpu = 0;   // GPU time between the first and last timestamp
};

// The deko3d side. Mirrors vk::Offscreen::render() plus vk::Renderer (prepare() and draw() with
// Lists::All and sort_triangles), call for call where the APIs allow.
class DkFrame {
public:
    DkFrame();
    ~DkFrame();
    DkFrame(const DkFrame&) = delete;
    DkFrame& operator=(const DkFrame&) = delete;

    bool create(std::uint32_t width, std::uint32_t height);
    // A new capture: forgets every texture, as a fresh vk::Renderer does.
    void set_memory(const GuestMemory& memory);
    bool render(const FrameInput& in, bool readback);
    bool finish();
    double last_gpu_ms() const noexcept { return last_gpu_ms_; }
    const std::uint32_t* pixels() const noexcept;
    const std::string& error() const noexcept { return error_; }

    std::uint32_t draws = 0, textures = 0, uploads = 0, state_changes = 0;
    std::uint32_t cmd_bytes = 0;  // command memory the last frame used

private:
    struct Impl;
    Impl* d_ = nullptr;
    double last_gpu_ms_ = 0;
    std::string error_;
};

}  // namespace frameprobe
