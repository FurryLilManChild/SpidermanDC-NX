// Offline re-render of an F11 capture through the real Vulkan renderer (headless, lavapipe here).
//   rcap STEM OUT.ppm   reads STEM.ta, STEM.vram, STEM.vram.regs
#include <cstdio>
#include <cstring>
#include <cstdlib>
#include <fstream>
#include <iterator>
#include <vector>
#include "dream/render/background.h"
#include "dream/render/display_list.h"
#include "dream/render/vk/context.h"
#include "dream/render/vk/offscreen.h"
#include "dream/render/vk/renderer.h"
using namespace dream::render;
static std::vector<char> rd(const std::string& p){std::ifstream f(p,std::ios::binary);return {std::istreambuf_iterator<char>(f),{}};}
int main(int argc,char**argv){
  if(argc<3){std::puts("rcap STEM OUT.ppm");return 2;}
  std::string stem=argv[1];
  auto ta=rd(stem+".ta"); auto vram=rd(stem+".vram"); auto regsb=rd(stem+".vram.regs");
  if(ta.empty()||vram.empty()||regsb.size()<8192){std::puts("missing capture files");return 2;}
  std::vector<std::uint32_t> regs(regsb.size()/4); std::memcpy(regs.data(),regsb.data(),regsb.size());
  vk::Context ctx; if(!ctx.create({},std::getenv("RCAP_VALIDATE")!=nullptr)){std::printf("context: %s\n",ctx.error().c_str());return 1;}
  const unsigned sc=std::getenv("RCAP_SCALE")?unsigned(std::atoi(std::getenv("RCAP_SCALE"))):1u;  // SA-nx: --scale
  vk::Offscreen off; if(!off.create(ctx,640*sc,480*sc)){std::printf("offscreen: %s\n",off.error().c_str());return 1;}
  vk::Renderer r; if(!r.create(ctx,off.render_pass())){std::printf("renderer: %s\n",r.error().c_str());return 1;}
  auto pf=static_cast<PaletteFormat>(regs[0x108/4]&3);
  r.set_memory(reinterpret_cast<const std::uint8_t*>(vram.data()),vram.size(),regs.data()+0x1000/4,pf);
  r.textures().set_stride_width((regs[0xE4/4]&31u)*32u);
  DisplayList dl; dl.feed_stream(reinterpret_cast<const std::uint32_t*>(ta.data()),ta.size()/4);
  add_background(dl.frame(),regs.data(),reinterpret_cast<const std::uint8_t*>(vram.data()),vram.size());
  vk::FrameGeometry g; g.alpha_ref=static_cast<float>(regs[0x11C/4]&0xFFu)/255.0f;
  off.readback = std::getenv("RCAP_NO_READBACK") == nullptr;  // pixels() then copies on demand
  off.lean_oit = std::getenv("RCAP_LEAN") != nullptr;  // the 8-layer resolve
  r.sort_triangles = std::getenv("RCAP_TRIANGLES") != nullptr;  // per-triangle sort (with DREAM_NO_OIT=1)
  // RCAP_SWITCH=PREFIX: the launcher's resolution switching (switch-test16): one renderer, targets
  // at 1x, 2x and 1.5x used in turn as pick_target does, each frame written to PREFIX-N-WxH.ppm.
  if(const char* pre=std::getenv("RCAP_SWITCH")){
    vk::Offscreen o2,o15; if(!o2.create(ctx,1280,960)||!o15.create(ctx,960,720)){std::puts("targets");return 1;}
    vk::Offscreen* seq[]={&off,&o2,&off,&o15,&o2,&off};
    for(int i=0;i<6;++i){
      vk::Offscreen* t=seq[i]; t->readback=true; t->lean_oit=off.lean_oit;
      if(i>0){seq[i-1]->finish(); t->rebind_oit();}
      if(!t->render(r,dl.frame(),g)){std::printf("render %d: %s\n",i,t->error().c_str());return 1;}
      const std::uint32_t* p=t->pixels(); char name[512]; std::snprintf(name,sizeof name,"%s-%d-%ux%u.ppm",pre,i,t->width(),t->height());
      FILE*f=std::fopen(name,"wb"); std::fprintf(f,"P6 %u %u 255\n",t->width(),t->height());
      for(std::uint32_t k=0;k<t->width()*t->height();k++){unsigned char c[3]={(unsigned char)p[k],(unsigned char)(p[k]>>8),(unsigned char)(p[k]>>16)};std::fwrite(c,1,3,f);}
      std::fclose(f); std::printf("wrote %s\n",name);}
    return 0;}
  // RCAP_OVERLAP=STEM2: SpidermanDC-nx, renders in flight. This capture and STEM2 drawn in turn, up
  // to 9 frames without waiting, all textures dropped before each, with 1 and with 2 in flight;
  // every run's last frame must equal the one drawn on its own. RCAP_OVERLAP=shift uses this
  // capture with its corners moved instead of a second one, and keeps the textures, so recording is
  // quick enough for the GPU to fall behind (the test then catches buffers shared between frames).
  if(const char* second=std::getenv("RCAP_OVERLAP")){
    const bool shift=!std::strcmp(second,"shift"); std::string s2=shift?stem:second; auto ta2=rd(s2+".ta"); auto vram2=rd(s2+".vram"); auto regsb2=rd(s2+".vram.regs");
    if(ta2.empty()||vram2.empty()||regsb2.size()<8192){std::puts("missing second capture");return 2;}
    std::vector<std::uint32_t> regs2(regsb2.size()/4); std::memcpy(regs2.data(),regsb2.data(),regsb2.size());
    DisplayList dl2; dl2.feed_stream(reinterpret_cast<const std::uint32_t*>(ta2.data()),ta2.size()/4);
    add_background(dl2.frame(),regs2.data(),reinterpret_cast<const std::uint8_t*>(vram2.data()),vram2.size());
    vk::FrameGeometry g2; g2.alpha_ref=static_cast<float>(regs2[0x11C/4]&0xFFu)/255.0f;
    describe_fog(regs.data(),g.fog); describe_fog(regs2.data(),g2.fog);
    off.readback=false;
    if(shift) for(auto& v:dl2.frame().vertices){v.x=640.0f-v.x*0.7f; v.y=v.y*0.8f+30.0f;}
    bool loaded=false;
    const auto draw=[&](int which){
      if(shift&&loaded) return off.finish_next()&&off.render(r,(which?dl2:dl).frame(),which?g2:g);
      loaded=true;
      auto& rg=which?regs2:regs; auto& vm=which?vram2:vram;
      r.set_memory(reinterpret_cast<const std::uint8_t*>(vm.data()),vm.size(),rg.data()+0x1000/4,static_cast<PaletteFormat>(rg[0x108/4]&3));
      r.textures().set_stride_width((rg[0xE4/4]&31u)*32u);
      return off.finish_next()&&off.render(r,(which?dl2:dl).frame(),which?g2:g);};
    const std::size_t count=std::size_t(off.width())*off.height();
    std::vector<std::uint32_t> ref[2]; int bad=0,tests=0;
    for(int w=0;w<2;++w){if(!draw(w)){std::printf("render: %s\n",off.error().c_str());return 1;} const auto*p=off.pixels(); ref[w].assign(p,p+count);}
    std::printf("the two pictures differ: %s\n",ref[0]==ref[1]?"NO (useless test)":"yes");
    for(std::uint32_t fl=1;fl<=2;++fl){off.set_in_flight(fl);
      for(int first=0;first<2;++first) for(int k=1;k<=9;++k){
        for(int i=0;i<k;++i) if(!draw((first+i)&1)){std::printf("render: %s\n",off.error().c_str());return 1;}
        const auto*p=off.pixels(); const auto& want=ref[(first+k-1)&1]; std::size_t d=0;
        for(std::size_t i=0;i<count;++i) d+=p[i]!=want[i];
        ++tests; if(d){++bad; std::printf("in flight %u, %d frames, first %d: %zu pixels differ\n",fl,k,first,d);}}}
    // The frame before the last, which the runs above cannot see (the images are shared): a second
    // target records the other picture while this one is still being drawn, one slot apart, so a
    // vertex or fog buffer shared between the frames spoils this one.
    vk::Offscreen other; if(!other.create(ctx,off.width(),off.height())){std::puts("second target");return 1;}
    off.finish(); off.allow_oit=other.allow_oit=false; other.readback=false; off.set_in_flight(1); off.set_in_flight(2); other.set_in_flight(2);
    const auto on=[&](vk::Offscreen& t,int which){return t.finish_next()&&t.render(r,(which?dl2:dl).frame(),which?g2:g);};
    if(shift){
      if(!on(off,0)) return 1;
      while(other.newest_slot()==off.newest_slot()) if(!on(other,1)) return 1;
      std::vector<std::uint32_t> want; {const auto*p=off.pixels(); want.assign(p,p+count);}
      for(int i=0;i<20;++i){
        // off twice (on the GPU the second waits for the first), then other, whose second frame of
        // the round takes the slot off's last one does not use.
        if(!on(other,1)||!on(off,0)||!on(off,0)||!on(other,1)){std::puts("render");return 1;}
        if(other.newest_slot()==off.newest_slot()){std::puts("slots");return 1;}
        const auto*p=off.pixels(); std::size_t d=0; for(std::size_t k=0;k<count;++k) d+=p[k]!=want[k];
        ++tests; if(d){++bad; std::printf("frame before the last, round %d: %zu pixels differ\n",i,d);}}}
    std::printf("overlap test at %ux%u: %d of %d runs equal on %s\n",off.width(),off.height(),tests-bad,tests,ctx.caps().device_name.c_str());
    return bad?1:0;}
  if(!off.render(r,dl.frame(),g)){std::printf("render: %s\n",off.error().c_str());return 1;}
  const std::uint32_t* px0=off.pixels(); (void)px0;
  std::printf("layers per pixel (estimate): %.2f, translucent polygons %zu, fragments %u of %u, long lists %llu, unterminated %llu, longest %u\n", static_cast<double>(off.stats.depth_max), dl.frame().lists[2].size(), off.stats.fragments_max, off.stats.capacity, (unsigned long long)off.stats.long_lists, (unsigned long long)off.stats.unterminated, off.stats.longest_walk);
  // RCAP_DUMP_OIT=FILE: the per-pixel lists this render built, for the resolve probe
  // (switch/probe): "SAOIT1\0\0", width, height, node count, heads, then the nodes.
  if(const char* dump=std::getenv("RCAP_DUMP_OIT")){
    std::vector<std::uint32_t> heads,nodes;
    if(!off.read_oit(heads,nodes)){std::puts("no per-pixel lists to dump");return 1;}
    FILE*d=std::fopen(dump,"wb"); const std::uint32_t hdr[3]={off.width(),off.height(),static_cast<std::uint32_t>(nodes.size()/4)};
    std::fwrite("SAOIT1\0\0",1,8,d); std::fwrite(hdr,4,3,d); std::fwrite(heads.data(),4,heads.size(),d); std::fwrite(nodes.data(),4,nodes.size(),d); std::fclose(d);
    std::printf("wrote %s: %u nodes\n",dump,hdr[2]);}
  const std::uint32_t* px=off.pixels(); FILE*f=std::fopen(argv[2],"wb");
  std::fprintf(f,"P6 %u %u 255\n",off.width(),off.height());
  for(std::uint32_t i=0;i<off.width()*off.height();i++){unsigned char c[3]={(unsigned char)px[i],(unsigned char)(px[i]>>8),(unsigned char)(px[i]>>16)};std::fwrite(c,1,3,f);}
  std::fclose(f); std::printf("ok %ux%u on %s\n",off.width(),off.height(),ctx.caps().device_name.c_str()); return 0;}
