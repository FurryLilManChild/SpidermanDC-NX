// DreamBase-NX frame probe: the deko3d side. The same frame, the same shaders (geometry.vert and
// geometry.frag compiled by uam instead of glslc, from the same GLSL), the same texture decoder
// and the same draw order as the game's Vulkan renderer (render/src/vk/renderer.cpp, Lists::All
// with sort_triangles; render/src/vk/offscreen.cpp, render()). Where this file departs from it,
// the comment says so: the point is that the only difference measured is the API and its driver.
#ifdef __SWITCH__
#include <deko3d.h>
#include <switch.h>

#include <algorithm>
#include <cstring>
#include <unordered_map>

#include "dream/render/guard_band.h"
#include "dream/render/tsp.h"
#include "frameprobe.h"
#include "frameprobe_shaders.h"

namespace frameprobe {
namespace {

using dream::render::Frame;
using dream::render::ListType;
using dream::render::Polygon;
using dream::render::Vertex;

std::uint32_t align(std::uint32_t v, std::uint32_t a) {
    return (v + a - 1) & ~(a - 1);
}

void debug_cb(void*, const char* context, DkResult result, const char* message) {
    log("deko3d: %s: result %d: %s\n", context ? context : "", int(result), message ? message : "");
}

// As renderer.cpp.
constexpr std::uint32_t kWholeStrip = 0xFFFFFFFFu;
constexpr std::size_t kFloatsPerVertex = 3 + 2 + 4 + 4;
constexpr std::uint32_t isp_depth_mode(std::uint32_t isp) { return (isp >> 29) & 7u; }
constexpr std::uint32_t isp_cull_mode(std::uint32_t isp) { return (isp >> 27) & 3u; }
constexpr std::uint32_t isp_z_write_disable(std::uint32_t isp) { return (isp >> 26) & 1u; }
constexpr std::uint32_t pcw_texture(std::uint32_t p) { return (p >> 3) & 1u; }
constexpr std::uint32_t pcw_offset(std::uint32_t p) { return (p >> 2) & 1u; }
constexpr std::uint64_t texture_key(const Polygon& p) {
    return dream::render::texture_sampling_key(p.tcw, p.tsp);
}
void unpack_colour(std::uint32_t argb, float* out) {
    out[0] = static_cast<float>((argb >> 16) & 0xFFu) / 255.0f;
    out[1] = static_cast<float>((argb >> 8) & 0xFFu) / 255.0f;
    out[2] = static_cast<float>(argb & 0xFFu) / 255.0f;
    out[3] = static_cast<float>((argb >> 24) & 0xFFu) / 255.0f;
}
DkCompareOp depth_compare(std::uint32_t mode) {
    static const DkCompareOp ops[8] = {DkCompareOp_Never,   DkCompareOp_Less,     DkCompareOp_Equal,
                                       DkCompareOp_Lequal,  DkCompareOp_Greater,  DkCompareOp_NotEqual,
                                       DkCompareOp_Gequal,  DkCompareOp_Always};
    return ops[mode & 7u];
}
DkFace cull_face(std::uint32_t mode) {
    return mode == 2 ? DkFace_Front : mode == 3 ? DkFace_Back : DkFace_None;
}
DkBlendFactor src_factor(std::uint32_t i) {
    static const DkBlendFactor f[8] = {DkBlendFactor_Zero,     DkBlendFactor_One,
                                       DkBlendFactor_DstColor, DkBlendFactor_InvDstColor,
                                       DkBlendFactor_SrcAlpha, DkBlendFactor_InvSrcAlpha,
                                       DkBlendFactor_DstAlpha, DkBlendFactor_InvDstAlpha};
    return f[i & 7u];
}
DkBlendFactor dst_factor(std::uint32_t i) {
    static const DkBlendFactor f[8] = {DkBlendFactor_Zero,     DkBlendFactor_One,
                                       DkBlendFactor_SrcColor, DkBlendFactor_InvSrcColor,
                                       DkBlendFactor_SrcAlpha, DkBlendFactor_InvSrcAlpha,
                                       DkBlendFactor_DstAlpha, DkBlendFactor_InvDstAlpha};
    return f[i & 7u];
}
// texture_cache.cpp's address_mode().
DkWrapMode wrap(bool clamp, bool flip, bool tiled) {
    if (clamp || !tiled)
        return DkWrapMode_ClampToEdge;
    return flip ? DkWrapMode_MirroredRepeat : DkWrapMode_Repeat;
}

struct Push {  // std140 of the Push block: the Vulkan push constants geometry.frag reads
    float scale[2];
    float offset[2];
    std::int32_t mode;
    float alpha_ref;
    float padding[2];  // clip is a vec4: 16-byte aligned
    float clip[4];
    std::int32_t clip_mode;
};

// The Fog block of shade.glsl, std140, filled as the Vulkan renderer fills its fog buffer.
struct FogBlock {
    float table_colour[4], vertex_colour[4], clamp_min[4], clamp_max[4], params[4];
    float table[64][4];
};

// Memory layout. Sizes are generous for one 640x480 Dreamcast frame; a frame that does not fit
// is reported, not drawn.
constexpr std::uint32_t kMaxTextures = 2048;  // texture_cache.cpp
constexpr std::uint32_t kMaxSamplers = 256;
constexpr std::uint32_t kVertexBytes = 16u << 20;
constexpr std::uint32_t kStagingBytes = 24u << 20;
constexpr std::uint32_t kImageBytes = 96u << 20;
constexpr std::uint32_t kCmdBytes = 8u << 20;
constexpr std::uint32_t kCmdGuard = 0x1000;  // TriAevum-Switch: bind calls can write past reserve

}  // namespace

struct DkFrame::Impl {
    DkDevice dev = nullptr;
    DkMemBlock code = nullptr, data = nullptr, images = nullptr, cmdmem = nullptr;
    DkQueue queue = nullptr;
    DkCmdBuf cmd = nullptr;
    DkShader vs{}, fs{};
    DkFence fence{};
    bool in_flight = false;

    std::uint32_t width = 0, height = 0;
    // Data block offsets.
    std::uint32_t ubo_at = 0, fog_at = 0, report_at = 0, image_desc_at = 0, sampler_desc_at = 0, vertex_at = 0,
                  staging_at = 0, readback_at = 0;
    std::uint8_t* cpu = nullptr;
    DkGpuAddr gpu = 0;

    DkImage colour{}, depth{};
    DkImageView colour_view{}, depth_view{};
    std::uint32_t image_used = 0;  // bump allocator in `images` after the two targets
    std::uint32_t image_base = 0;

    GuestMemory memory;
    std::uint32_t palette[1024] = {};
    struct Texture {
        DkImage image{};
        std::uint32_t slot = 0;  // image descriptor; 0 is the white fallback
        bool ok = false;
    };
    std::unordered_map<std::uint64_t, Texture> textures;
    std::uint32_t next_slot = 1;
    std::unordered_map<std::uint32_t, std::uint32_t> samplers;  // tsp_sampler_key|tiled -> slot
    bool descriptors_dirty = false;
    std::uint32_t staging_used = 0;

    Frame guard_frame;
    std::vector<float> staging;
    std::unordered_map<std::uint64_t, DkResHandle> frame_handles;

    DkMemBlock block(std::uint32_t size, std::uint32_t flags) {
        DkMemBlockMaker m;
        dkMemBlockMakerDefaults(&m, dev, align(size, DK_MEMBLOCK_ALIGNMENT));
        m.flags = flags;
        return dkMemBlockCreate(&m);
    }

    std::uint32_t sampler_slot(std::uint32_t tsp, bool tiled) {
        const std::uint32_t key = dream::render::tsp_sampler_key(tsp) | (tiled ? 0x40u : 0u);
        if (auto it = samplers.find(key); it != samplers.end())
            return it->second;
        const std::uint32_t slot = static_cast<std::uint32_t>(samplers.size());
        if (slot >= kMaxSamplers)
            return 0;
        DkSampler s;
        dkSamplerDefaults(&s);
        const bool bilinear = dream::render::tsp_filter_mode(tsp) != 0;
        s.minFilter = s.magFilter = bilinear ? DkFilter_Linear : DkFilter_Nearest;
        s.wrapMode[0] = wrap(dream::render::tsp_clamp_u(tsp) != 0, dream::render::tsp_flip_u(tsp) != 0, tiled);
        s.wrapMode[1] = wrap(dream::render::tsp_clamp_v(tsp) != 0, dream::render::tsp_flip_v(tsp) != 0, tiled);
        s.wrapMode[2] = DkWrapMode_ClampToEdge;
        DkSamplerDescriptor desc;
        dkSamplerDescriptorInitialize(&desc, &s);
        std::memcpy(cpu + sampler_desc_at + slot * sizeof desc, &desc, sizeof desc);
        samplers.emplace(key, slot);
        descriptors_dirty = true;
        return slot;
    }

    // Decodes with the game's own decoder, then copies into a new image: texture_cache.cpp's
    // get() and upload(), with deko3d's copy in place of vkCmdCopyBufferToImage.
    bool upload(Texture& t, std::uint32_t w, std::uint32_t h, const std::uint32_t* px) {
        const std::uint32_t bytes = w * h * 4;
        if (staging_used + bytes > kStagingBytes)
            return false;
        DkImageLayoutMaker lm;
        dkImageLayoutMakerDefaults(&lm, dev);
        lm.format = DkImageFormat_RGBA8_Unorm;
        lm.dimensions[0] = w;
        lm.dimensions[1] = h;
        DkImageLayout layout;
        dkImageLayoutInitialize(&layout, &lm);
        const std::uint32_t at = align(image_used, dkImageLayoutGetAlignment(&layout));
        const std::uint32_t size = static_cast<std::uint32_t>(dkImageLayoutGetSize(&layout));
        if (at + size > kImageBytes - image_base)
            return false;
        image_used = at + size;
        dkImageInitialize(&t.image, &layout, images, image_base + at);
        std::memcpy(cpu + staging_at + staging_used, px, bytes);
        DkImageView view;
        dkImageViewDefaults(&view, &t.image);
        const DkCopyBuf src{gpu + staging_at + staging_used, 0, 0};
        const DkImageRect rect{0, 0, 0, w, h, 1};
        dkCmdBufCopyBufferToImage(cmd, &src, &view, &rect, 0);
        staging_used += align(bytes, 0x100);
        DkImageDescriptor desc;
        dkImageDescriptorInitialize(&desc, &view, false, false);
        std::memcpy(cpu + image_desc_at + t.slot * sizeof desc, &desc, sizeof desc);
        descriptors_dirty = true;
        return true;
    }

    DkResHandle get(std::uint32_t tcw, std::uint32_t tsp, bool tiled, std::uint32_t& uploads) {
        std::uint64_t key = dream::render::texture_sampling_key(tcw, tsp) | (tiled ? 0x40u : 0u);
        const bool stride_tex = ((tcw >> 25) & 1u) != 0;
        if (stride_tex)
            key |= static_cast<std::uint64_t>((memory.stride_width / 32u) & 31u) << 16;
        const std::uint32_t sampler = sampler_slot(tsp, tiled);
        if (auto it = textures.find(key); it != textures.end())
            return it->second.ok ? dkMakeTextureHandle(it->second.slot, sampler) : 0;
        Texture t;
        dream::render::TextureInfo info;
        std::vector<std::uint32_t> px;
        if (next_slot < kMaxTextures &&
            dream::render::describe_texture(tcw, tsp, stride_tex ? memory.stride_width : 0, info) &&
            dream::render::decode_texture(info, memory.vram, memory.vram_size, palette, px)) {
            t.slot = next_slot;
            if (upload(t, info.width, info.height, px.data())) {
                ++next_slot;
                t.ok = true;
                ++uploads;
            }
        }
        textures.emplace(key, t);
        return t.ok ? dkMakeTextureHandle(t.slot, sampler) : 0;
    }
};

DkFrame::DkFrame() : d_(new Impl) {}

DkFrame::~DkFrame() {
    if (d_->queue)
        dkQueueWaitIdle(d_->queue);
    if (d_->cmd) dkCmdBufDestroy(d_->cmd);
    if (d_->queue) dkQueueDestroy(d_->queue);
    if (d_->cmdmem) dkMemBlockDestroy(d_->cmdmem);
    if (d_->images) dkMemBlockDestroy(d_->images);
    if (d_->data) dkMemBlockDestroy(d_->data);
    if (d_->code) dkMemBlockDestroy(d_->code);
    if (d_->dev) dkDeviceDestroy(d_->dev);
    delete d_;
}

bool DkFrame::create(std::uint32_t width, std::uint32_t height) {
    Impl& d = *d_;
    d.width = width;
    d.height = height;
    DkDeviceMaker dm;
    dkDeviceMakerDefaults(&dm);  // depth 0 to 1, origin upper left: Vulkan's conventions
    dm.cbDebug = debug_cb;
    d.dev = dkDeviceCreate(&dm);
    if (!d.dev) {
        error_ = "no device";
        return false;
    }

    // Shaders: geometry.vert and geometry.frag, each at its own 256-byte boundary.
    const std::uint32_t vs_at = 0, fs_at = align(kFrameVsSize, DK_SHADER_CODE_ALIGNMENT);
    d.code = d.block(fs_at + align(kFrameFsSize, DK_SHADER_CODE_ALIGNMENT) + DK_SHADER_CODE_UNUSABLE_SIZE,
                     DkMemBlockFlags_CpuUncached | DkMemBlockFlags_GpuCached | DkMemBlockFlags_Code);
    if (!d.code) {
        error_ = "no code memory";
        return false;
    }
    auto* code = static_cast<std::uint8_t*>(dkMemBlockGetCpuAddr(d.code));
    std::memcpy(code + vs_at, kFrameVs, kFrameVsSize);
    std::memcpy(code + fs_at, kFrameFs, kFrameFsSize);
    DkShaderMaker sm;
    dkShaderMakerDefaults(&sm, d.code, vs_at);
    dkShaderInitialize(&d.vs, &sm);
    dkShaderMakerDefaults(&sm, d.code, fs_at);
    dkShaderInitialize(&d.fs, &sm);
    if (!dkShaderIsValid(&d.vs) || !dkShaderIsValid(&d.fs)) {
        error_ = "a shader is not valid";
        return false;
    }

    // Data: uniform block, timestamp reports, descriptors, vertices, upload staging, readback.
    std::uint32_t at = 0;
    d.ubo_at = at;
    at += 0x100;
    d.fog_at = at;
    at += align(static_cast<std::uint32_t>(sizeof(FogBlock)), 0x100);
    d.report_at = at;
    at += 0x100;
    d.image_desc_at = at;
    at += align(kMaxTextures * sizeof(DkImageDescriptor), 0x100);
    d.sampler_desc_at = at;
    at += align(kMaxSamplers * sizeof(DkSamplerDescriptor), 0x100);
    d.vertex_at = align(at, 0x1000);
    at = d.vertex_at + kVertexBytes;
    d.staging_at = at;
    at += kStagingBytes;
    d.readback_at = at;
    at += align(width * height * 4, 0x1000);
    d.data = d.block(at, DkMemBlockFlags_CpuUncached | DkMemBlockFlags_GpuCached);
    if (!d.data) {
        error_ = "no data memory";
        return false;
    }
    d.cpu = static_cast<std::uint8_t*>(dkMemBlockGetCpuAddr(d.data));
    d.gpu = dkMemBlockGetGpuAddr(d.data);
    std::memset(d.cpu, 0, d.vertex_at);

    // Targets: RGBA8 colour (Offscreen's VK_FORMAT_R8G8B8A8_UNORM) and 32-bit float depth.
    DkImageLayoutMaker lm;
    dkImageLayoutMakerDefaults(&lm, d.dev);
    lm.dimensions[0] = width;
    lm.dimensions[1] = height;
    lm.format = DkImageFormat_RGBA8_Unorm;
    lm.flags = DkImageFlags_UsageRender | DkImageFlags_Usage2DEngine | DkImageFlags_HwCompression;
    DkImageLayout colour_layout;
    dkImageLayoutInitialize(&colour_layout, &lm);
    lm.format = DkImageFormat_ZF32;
    lm.flags = DkImageFlags_UsageRender | DkImageFlags_HwCompression;
    DkImageLayout depth_layout;
    dkImageLayoutInitialize(&depth_layout, &lm);
    const std::uint32_t depth_at = align(static_cast<std::uint32_t>(dkImageLayoutGetSize(&colour_layout)),
                                         dkImageLayoutGetAlignment(&depth_layout));
    d.image_base = align(depth_at + static_cast<std::uint32_t>(dkImageLayoutGetSize(&depth_layout)), 0x1000);
    d.images = d.block(kImageBytes, DkMemBlockFlags_GpuCached | DkMemBlockFlags_Image);
    if (!d.images || d.image_base >= kImageBytes) {
        error_ = "no image memory";
        return false;
    }
    dkImageInitialize(&d.colour, &colour_layout, d.images, 0);
    dkImageInitialize(&d.depth, &depth_layout, d.images, depth_at);
    dkImageViewDefaults(&d.colour_view, &d.colour);
    dkImageViewDefaults(&d.depth_view, &d.depth);

    DkQueueMaker qm;
    dkQueueMakerDefaults(&qm, d.dev);
    qm.flags = DkQueueFlags_Graphics;
    d.queue = dkQueueCreate(&qm);
    d.cmdmem = d.block(kCmdBytes, DkMemBlockFlags_CpuUncached | DkMemBlockFlags_GpuCached);
    DkCmdBufMaker cm;
    dkCmdBufMakerDefaults(&cm, d.dev);
    d.cmd = dkCmdBufCreate(&cm);
    if (!d.queue || !d.cmdmem || !d.cmd) {
        error_ = "no queue or command buffer";
        return false;
    }
    return true;
}

void DkFrame::set_memory(const GuestMemory& memory) {
    Impl& d = *d_;
    finish();
    d.memory = memory;
    dream::render::unpack_palette(memory.palette_ram, memory.palette_format, d.palette);
    d.textures.clear();
    d.samplers.clear();
    d.next_slot = 1;
    d.image_used = 0;
    d.frame_handles.clear();
}

bool DkFrame::render(const FrameInput& in, bool readback) {
    Impl& d = *d_;
    if (!finish())
        return false;
    // Offscreen::render(): the guard band cut first.
    dream::render::GuardBand band;
    const Frame& frame = dream::render::clip_to_guard_band(*in.frame, band, d.guard_frame);

    dkCmdBufClear(d.cmd);
    dkCmdBufAddMemory(d.cmd, d.cmdmem, 0, kCmdBytes - kCmdGuard);
    d.staging_used = 0;
    dkCmdBufReportCounter(d.cmd, DkCounter_Timestamp, d.gpu + d.report_at);

    // Renderer::prepare(): every texture the frame samples, with repeat for any that tiles.
    if (d.next_slot == 1 && d.textures.empty()) {
        // The fallback, as TextureCache::fallback(): one white texel in slot 0.
        const std::uint32_t white = 0xFFFFFFFFu;
        Impl::Texture t;
        t.slot = 0;
        if (d.upload(t, 1, 1, &white))
            t.ok = true;
        d.textures.emplace(~0ull, t);
        d.sampler_slot(0, false);
    }
    struct Use {
        std::uint32_t tcw = 0, tsp = 0;
        bool tiled = false;
    };
    std::unordered_map<std::uint64_t, Use> used;
    for (const auto& list : frame.lists)
        for (const Polygon& p : list) {
            if (!pcw_texture(p.pcw))
                continue;
            Use& u = used[texture_key(p)];
            u.tcw = p.tcw;
            u.tsp = p.tsp;
            u.tiled = u.tiled || dream::render::polygon_tiles(frame, p);
        }
    d.frame_handles.clear();
    uploads = 0;
    for (const auto& [key, u] : used)
        d.frame_handles[key] = d.get(u.tcw, u.tsp, u.tiled, uploads);
    const DkResHandle fallback = dkMakeTextureHandle(0, 0);
    textures = static_cast<std::uint32_t>(d.textures.size());
    if (uploads || d.descriptors_dirty) {
        dkCmdBufBarrier(d.cmd, DkBarrier_Full, DkInvalidateFlags_Image | DkInvalidateFlags_Descriptors);
        d.descriptors_dirty = false;
    }

    // Offscreen::render(): the target, cleared to black and depth 0 (nearer is larger).
    const DkImageView* colours[1] = {&d.colour_view};
    dkCmdBufBindRenderTargets(d.cmd, colours, 1, &d.depth_view);
    const DkViewport vp{0, 0, float(d.width), float(d.height), 0.0f, 1.0f};
    const DkScissor sc{0, 0, d.width, d.height};
    dkCmdBufSetViewports(d.cmd, 0, &vp, 1);
    dkCmdBufSetScissors(d.cmd, 0, &sc, 1);
    dkCmdBufClearColorFloat(d.cmd, 0, DkColorMask_RGBA, 0.0f, 0.0f, 0.0f, 1.0f);
    dkCmdBufClearDepthStencil(d.cmd, true, 0.0f, 0, 0);

    draws = 0;
    state_changes = 0;
    if (!frame.vertices.empty()) {
        // Renderer::draw(): the vertices in the shader's layout.
        d.staging.resize(frame.vertices.size() * kFloatsPerVertex);
        float* out = d.staging.data();
        for (const Vertex& v : frame.vertices) {
            out[0] = v.x;
            out[1] = v.y;
            out[2] = v.z;
            out[3] = v.u;
            out[4] = v.v;
            unpack_colour(v.base, out + 5);
            unpack_colour(v.offset, out + 9);
            out += kFloatsPerVertex;
        }
        const std::uint32_t bytes = static_cast<std::uint32_t>(d.staging.size() * sizeof(float));
        if (bytes > kVertexBytes) {
            error_ = "the frame has more vertices than the probe's buffer";
            return false;
        }
        std::memcpy(d.cpu + d.vertex_at, d.staging.data(), bytes);

        // What a Vulkan pipeline fixes and deko3d binds as state: shaders and the vertex format.
        const DkShader* shaders[2] = {&d.vs, &d.fs};
        dkCmdBufBindShaders(d.cmd, DkStageFlag_GraphicsMask, shaders, 2);
        const DkVtxAttribState attribs[4] = {
            {0, 0, 0, DkVtxAttribSize_3x32, DkVtxAttribType_Float, 0},
            {0, 0, 12, DkVtxAttribSize_2x32, DkVtxAttribType_Float, 0},
            {0, 0, 20, DkVtxAttribSize_4x32, DkVtxAttribType_Float, 0},
            {0, 0, 36, DkVtxAttribSize_4x32, DkVtxAttribType_Float, 0},
        };
        dkCmdBufBindVtxAttribState(d.cmd, attribs, 4);
        const DkVtxBufferState vbs{static_cast<std::uint32_t>(kFloatsPerVertex * sizeof(float)), 0};
        dkCmdBufBindVtxBufferState(d.cmd, &vbs, 1);
        dkCmdBufBindVtxBuffer(d.cmd, 0, d.gpu + d.vertex_at, bytes);
        dkCmdBufBindImageDescriptorSet(d.cmd, d.gpu + d.image_desc_at, kMaxTextures);
        dkCmdBufBindSamplerDescriptorSet(d.cmd, d.gpu + d.sampler_desc_at, kMaxSamplers);
        dkCmdBufBindUniformBuffer(d.cmd, DkStage_Vertex, 0, d.gpu + d.ubo_at, 0x100);
        dkCmdBufBindUniformBuffer(d.cmd, DkStage_Fragment, 0, d.gpu + d.ubo_at, 0x100);
        {
            FogBlock fb{};
            const auto rgba = [](std::uint32_t c, float* o) {
                for (int i = 0; i < 4; ++i) o[i] = static_cast<float>((c >> (8 * i)) & 0xFFu) / 255.0f;
            };
            rgba(in.fog.table_colour, fb.table_colour);
            rgba(in.fog.vertex_colour, fb.vertex_colour);
            unpack_colour(in.fog.clamp_min, fb.clamp_min);  // ARGB, as the vertex colours
            unpack_colour(in.fog.clamp_max, fb.clamp_max);
            fb.params[0] = in.fog.density;
            for (std::size_t i = 0; i < 128; ++i) {
                fb.table[i / 2][(i & 1) * 2] = static_cast<float>(in.fog.factor[i]) / 255.0f;
                fb.table[i / 2][(i & 1) * 2 + 1] = static_cast<float>(in.fog.delta[i]) / 255.0f;
            }
            std::memcpy(d.cpu + d.fog_at, &fb, sizeof fb);
        }
        dkCmdBufBindUniformBuffer(d.cmd, DkStage_Fragment, 1, d.gpu + d.fog_at,
                                  align(static_cast<std::uint32_t>(sizeof(FogBlock)), 0x100));
        DkColorWriteState cw;
        dkColorWriteStateDefaults(&cw);
        dkCmdBufBindColorWriteState(d.cmd, &cw);

        Push push{};
        push.scale[0] = 2.0f / 640.0f;
        push.scale[1] = 2.0f / 480.0f;
        push.offset[0] = -1.0f;
        push.offset[1] = -1.0f;

        struct Item {
            const Polygon* poly;
            float depth;
            bool blended, alpha_test;
            std::uint32_t triangle = kWholeStrip;
        };
        std::vector<Item> items;
        const auto add_list = [&](ListType list, bool blended, bool alpha_test) {
            for (const Polygon& p : frame.lists[static_cast<unsigned>(list)]) {
                if (list == ListType::Translucent) {
                    for (std::uint32_t t = 0; t + 2 < p.count; ++t) {
                        const float far = std::min({frame.vertices[p.first + t].z,
                                                    frame.vertices[p.first + t + 1].z,
                                                    frame.vertices[p.first + t + 2].z});
                        items.push_back({&p, far, blended, alpha_test, t});
                    }
                    continue;
                }
                float nearest = 0.0f;
                for (std::uint32_t i = 0; i < p.count; ++i)
                    nearest = std::max(nearest, frame.vertices[p.first + i].z);
                items.push_back({&p, nearest, blended, alpha_test});
            }
        };
        add_list(ListType::Opaque, false, false);
        add_list(ListType::PunchThrough, false, true);
        const std::size_t translucent_start = items.size();
        add_list(ListType::Translucent, true, false);
        std::stable_sort(items.begin() + static_cast<std::ptrdiff_t>(translucent_start), items.end(),
                         [](const Item& a, const Item& b) { return a.depth < b.depth; });

        std::uint32_t bound = 0xFFFFFFFFu;
        for (const Item& item : items) {
            const Polygon& p = *item.poly;
            const std::uint32_t depth_mode = isp_depth_mode(p.isp) & 7u;
            const std::uint32_t depth_write = (item.blended || isp_z_write_disable(p.isp)) ? 0u : 1u;
            std::uint32_t cull_mode = isp_cull_mode(p.isp) & 3u;
            if (item.triangle != kWholeStrip && (item.triangle & 1u) && cull_mode >= 2u)
                cull_mode ^= 1u;
            const std::uint32_t src = dream::render::tsp_src_instr(p.tsp) & 7u;
            const std::uint32_t dst = dream::render::tsp_dst_instr(p.tsp) & 7u;
            const std::uint32_t blend = item.blended ? 1u : 0u;
            const std::uint32_t key = depth_mode | (depth_write << 3) | (cull_mode << 4) |
                                      (src << 6) | (dst << 9) | (blend << 12);
            // Where Vulkan binds a pipeline when the key changes, deko3d binds the state objects.
            if (key != bound) {
                DkRasterizerState rs;
                dkRasterizerStateDefaults(&rs);
                rs.cullMode = cull_face(cull_mode);
                rs.frontFace = DkFrontFace_CCW;
                dkCmdBufBindRasterizerState(d.cmd, &rs);
                DkDepthStencilState ds;
                dkDepthStencilStateDefaults(&ds);
                ds.depthTestEnable = 1;
                ds.depthWriteEnable = depth_write;
                ds.depthCompareOp = depth_compare(depth_mode);
                dkCmdBufBindDepthStencilState(d.cmd, &ds);
                DkColorState cs;
                dkColorStateDefaults(&cs);
                cs.blendEnableMask = blend;
                dkCmdBufBindColorState(d.cmd, &cs);
                if (blend) {
                    DkBlendState bs;
                    dkBlendStateDefaults(&bs);
                    dkBlendStateSetOps(&bs, DkBlendOp_Add, DkBlendOp_Add);
                    dkBlendStateSetFactors(&bs, src_factor(src), dst_factor(dst), src_factor(src),
                                           dst_factor(dst));
                    dkCmdBufBindBlendStates(d.cmd, 0, &bs, 1);
                }
                bound = key;
                ++state_changes;
            }
            // As the Vulkan code binds a descriptor set for every polygon, a texture is bound for
            // every polygon here too.
            DkResHandle handle = 0;
            if (pcw_texture(p.pcw))
                if (const auto it = d.frame_handles.find(texture_key(p)); it != d.frame_handles.end())
                    handle = it->second;
            push.mode = 0;
            if (handle) {
                push.mode = static_cast<std::int32_t>(dream::render::tsp_shading_instruction(p.tsp)) | 4;
                if (dream::render::tsp_ignore_texture_alpha(p.tsp))
                    push.mode |= 8;
                dkCmdBufBindTexture(d.cmd, DkStage_Fragment, 0, handle);
            } else {
                dkCmdBufBindTexture(d.cmd, DkStage_Fragment, 0, fallback);
            }
            if (pcw_offset(p.pcw))
                push.mode |= 16;
            if (item.alpha_test)
                push.mode |= 32;
            if (dream::render::tsp_use_alpha(p.tsp))
                push.mode |= 64;
            push.mode |= static_cast<std::int32_t>(dream::render::tsp_fog_control(p.tsp) << 7);
            if (dream::render::tsp_colour_clamp(p.tsp))
                push.mode |= 512;
            push.alpha_ref = in.alpha_ref;
            push.clip_mode = static_cast<std::int32_t>(p.tile_clip);
            push.clip[0] = p.clip_x0;
            push.clip[1] = p.clip_y0;
            push.clip[2] = p.clip_x1;
            push.clip[3] = p.clip_y1;
            // The depth comparison at bits 16-18, as the Vulkan renderer puts it (depth_variant 0).
            push.mode |= static_cast<std::int32_t>(depth_mode << 16);
            dkCmdBufPushConstants(d.cmd, d.gpu + d.ubo_at, 0x100, 0, sizeof push, &push);
            if (item.triangle != kWholeStrip)
                dkCmdBufDraw(d.cmd, DkPrimitive_TriangleStrip, 3, 1, p.first + item.triangle, 0);
            else
                dkCmdBufDraw(d.cmd, DkPrimitive_TriangleStrip, p.count, 1, p.first, 0);
            ++draws;
        }
    }
    dkCmdBufReportCounter(d.cmd, DkCounter_Timestamp, d.gpu + d.report_at + 16);
    if (readback) {
        dkCmdBufBarrier(d.cmd, DkBarrier_Fragments, 0);
        const DkCopyBuf dst{d.gpu + d.readback_at, 0, 0};
        const DkImageRect rect{0, 0, 0, d.width, d.height, 1};
        dkCmdBufCopyImageToBuffer(d.cmd, &d.colour_view, &rect, &dst, 0);
        dkCmdBufBarrier(d.cmd, DkBarrier_Full, 0);
    }
    dkCmdBufSignalFence(d.cmd, &d.fence, true);
    const DkCmdList list = dkCmdBufFinishList(d.cmd);
    dkQueueSubmitCommands(d.queue, list);
    dkQueueFlush(d.queue);
    d.in_flight = true;
    return true;
}

bool DkFrame::finish() {
    Impl& d = *d_;
    if (!d.in_flight)
        return true;
    d.in_flight = false;
    if (dkFenceWait(&d.fence, 30'000'000'000ll) != DkResult_Success || dkQueueIsInErrorState(d.queue)) {
        error_ = "the queue failed";
        return false;
    }
    // Each report is 16 bytes: the counter, then the GPU timestamp.
    std::uint64_t r0[2], r1[2];
    std::memcpy(r0, d.cpu + d.report_at, 16);
    std::memcpy(r1, d.cpu + d.report_at + 16, 16);
    // A timestamp report keeps the time in its second word (SA-nx and mp2-nx read it there); fall
    // back to the first if a driver leaves the second empty.
    const std::uint64_t t0 = r0[1] ? r0[1] : r0[0], t1 = r1[1] ? r1[1] : r1[0];
    last_gpu_ms_ = t1 > t0 ? static_cast<double>(dkTimestampToNs(t1 - t0)) / 1e6 : 0.0;
    return true;
}

const std::uint32_t* DkFrame::pixels() const noexcept {
    return reinterpret_cast<const std::uint32_t*>(d_->cpu + d_->readback_at);
}

}  // namespace frameprobe
#endif
