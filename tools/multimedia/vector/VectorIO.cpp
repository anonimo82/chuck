// Optional SVG I/O using librsvg and Cairo; synchronous, offline operations.
#include "chuck_dl.h"
#include "../file_compat.h"
#include "../keyframe/keyframe.h"
#include <librsvg/rsvg.h>
#include <cairo.h>
#include <pango/pangocairo.h>
#include <cstdio>
#include <memory>
#include <string>
#include <array>
#include <cmath>
#include <cstdint>
#include <limits>
#include <new>
#include <fstream>
#include <sstream>
#include <locale>
#include <iomanip>
#include <vector>
#include <algorithm>
#include <cstring>
#include <map>
#include <zlib.h>
#include <mutex>
#if __has_include(<MagickWand/MagickWand.h>)
#include <MagickWand/MagickWand.h>
#else
#include <wand/MagickWand.h>
#endif

namespace {
using Handle = std::unique_ptr<RsvgHandle, decltype(&g_object_unref)>;
Handle load(const std::string &path) {
    // Load local SVG bytes without a base URI for external relative resources.
    gchar *data = nullptr;
    gsize size = 0;
    if(!g_file_get_contents(path.c_str(), &data, &size, nullptr))
        return Handle(nullptr, g_object_unref);
    std::unique_ptr<gchar, decltype(&g_free)> bytes(data, g_free);
    return Handle(rsvg_handle_new_from_data(
        reinterpret_cast<const guint8 *>(data), size, nullptr), g_object_unref);
}
bool writeNew(const std::string &path, const unsigned char *bytes, size_t size) {
    FILE *f = mediaio::openNew(path.c_str());
    if(!f) return false;
    bool ok = std::fwrite(bytes, 1, size, f) == size;
    if(std::fclose(f) != 0) ok = false;
    if(!ok) std::remove(path.c_str());
    return ok;
}
cairo_status_t writePng(void *closure, const unsigned char *data, unsigned int size) {
    return std::fwrite(data, 1, size, static_cast<FILE *>(closure)) == size
        ? CAIRO_STATUS_SUCCESS : CAIRO_STATUS_WRITE_ERROR;
}
}
CK_DLL_SFUN(vector_valid) {
    RETURN->v_int = 0;
    try {
        auto path = GET_NEXT_STRING_SAFE(ARGS);
        RETURN->v_int = load(path) ? 1 : 0;
    } catch(...) {}
}
CK_DLL_SFUN(vector_save) {
    RETURN->v_int = 0;
    try {
        auto svg = GET_NEXT_STRING_SAFE(ARGS);
        auto path = GET_NEXT_STRING_SAFE(ARGS);
        Handle h(rsvg_handle_new_from_data(
            reinterpret_cast<const guint8 *>(svg.data()), svg.size(), nullptr), g_object_unref);
        if(h && writeNew(path, reinterpret_cast<const unsigned char *>(svg.data()), svg.size()))
            RETURN->v_int = 1;
    } catch(...) {}
}
CK_DLL_SFUN(vector_render) {
    RETURN->v_int = 0;
    try {
        auto source = GET_NEXT_STRING_SAFE(ARGS);
        auto dest = GET_NEXT_STRING_SAFE(ARGS);
        auto width = GET_NEXT_INT(ARGS);
        auto height = GET_NEXT_INT(ARGS);
        if(width <= 0 || height <= 0 || width > 4096 || height > 4096) return;
        auto h = load(source);
        if(!h) return;
        std::unique_ptr<cairo_surface_t, decltype(&cairo_surface_destroy)> surface(
            cairo_image_surface_create(CAIRO_FORMAT_ARGB32, static_cast<int>(width),
            static_cast<int>(height)), cairo_surface_destroy);
        if(cairo_surface_status(surface.get()) != CAIRO_STATUS_SUCCESS) return;
        std::unique_ptr<cairo_t, decltype(&cairo_destroy)> cr(
            cairo_create(surface.get()), cairo_destroy);
        RsvgRectangle viewport = {0, 0, static_cast<double>(width), static_cast<double>(height)};
        if(!rsvg_handle_render_document(h.get(), cr.get(), &viewport, nullptr)
           || cairo_status(cr.get()) != CAIRO_STATUS_SUCCESS) return;
        FILE *f = mediaio::openNew(dest.c_str());
        if(!f) return;
        bool ok = cairo_surface_write_to_png_stream(surface.get(), writePng, f)
                  == CAIRO_STATUS_SUCCESS;
        if(std::fclose(f) != 0) ok = false;
        if(!ok) { std::remove(dest.c_str()); return; }
        RETURN->v_int = 1;
    } catch(...) {}
}

namespace {
bool hasLockedLayer(const std::string &node) {
    return node.find(" data-ck-locked=\"1\"")!=std::string::npos;
}
bool ownLockedLayer(const std::string &node) {
    return node.find(" data-ck-locked=\"1\"")<node.find('>');
}
struct VectorImageState {
    Handle handle{nullptr,g_object_unref};
    std::string markup;
    int canvasW=0,canvasH=0;
    double fps=24.0, duration=0.0;
    std::string title, description;
    void resetDocumentProperties() noexcept {
        fps=24.0; duration=0.0; title.clear(); description.clear();
    }
    std::vector<std::string> shapes, gradients, masks, compositions;
    std::array<double,6> controls{{0,0,1,1,0,1}};
    void reset() { controls={{0,0,1,1,0,1}}; }
    bool setSvg(const std::string &svg) {
        if(svg.empty() || svg.size()>16*1024*1024) return false;
        Handle candidate(rsvg_handle_new_from_data(
            reinterpret_cast<const guint8 *>(svg.data()),svg.size(),nullptr),g_object_unref);
        if(!candidate) return false;
        std::string copy=svg;
        handle=std::move(candidate);
        markup=std::move(copy);
        canvasW=canvasH=0; shapes.clear(); gradients.clear(); masks.clear(); compositions.clear();
        resetDocumentProperties(); reset();
        return true;
    }
    bool loadFile(const std::string &path) {
        std::ifstream in(path,std::ios::binary);
        if(!in) return false;
        in.seekg(0,std::ios::end);
        auto n=in.tellg();
        if(n<=0 || n>16*1024*1024) return false;
        in.seekg(0,std::ios::beg);
        std::string svg(static_cast<size_t>(n),'\0');
        if(!in.read(svg.data(),static_cast<std::streamsize>(n))) return false;
        return setSvg(svg);
    }
    static std::string document(int w,int h,const std::vector<std::string> &items,const std::vector<std::string> &defs,const std::vector<std::string> &maskDefs,const std::vector<std::string> &compositionDefs) {
        std::string svg="<svg xmlns=\"http://www.w3.org/2000/svg\""+std::string(" xmlns:xlink=\"http://www.w3.org/1999/xlink\"")+" width=\""+std::to_string(w)+
            "\" height=\""+std::to_string(h)+"\" viewBox=\"0 0 "+std::to_string(w)+" "+std::to_string(h)+"\">\n";
        if(!defs.empty()||!maskDefs.empty()||!compositionDefs.empty()) {
            svg+="<defs>\n";
            for(const auto &def:defs) {
                if(svg.size()+def.size()+32>16*1024*1024) return {};
                svg+=def; svg+='\n';
            }
            for(const auto &def:maskDefs) {
                if(svg.size()+def.size()+32>16*1024*1024) return {};
                svg+=def; svg+='\n';
            }
            for(const auto &def:compositionDefs) {
                if(svg.size()+def.size()+32>16*1024*1024) return {};
                svg+=def; svg+='\n';
            }
            svg+="</defs>\n";
        }
        for(const auto &item:items) {
            if(svg.size()+item.size()+16>16*1024*1024) return {};
            svg+=item; svg+='\n';
        }
        svg+="</svg>\n"; return svg;
    }
    bool replaceShapes(int w,int h,std::vector<std::string> next) {
        return replaceDocument(w,h,std::move(next),gradients,masks);
    }
    bool replaceDocument(int w,int h,std::vector<std::string> next,std::vector<std::string> defs) {
        const std::vector<std::string> empty;
        return replaceDocument(w,h,std::move(next),std::move(defs),{},&empty);
    }
    bool replaceDocument(int w,int h,std::vector<std::string> next,std::vector<std::string> defs,std::vector<std::string> maskDefs,const std::vector<std::string> *newCompositions=nullptr) {
        size_t nodes=0;
        for(const auto &item:next) {
            int depth=0;
            for(size_t i=0;i<item.size();++i) {
                if(item[i]=='<') {
                    if(i+1<item.size()&&item[i+1]=='/') --depth;
                    else {
                        if(++nodes>4096) return false;
                        if((item.compare(i,3,"<g>")==0||item.compare(i,3,"<g ")==0)&&++depth>16) return false;
                    }
                }
            }
            if(depth!=0) return false;
        }
        auto comp=newCompositions?*newCompositions:compositions;
        if(comp.size()>16) return false;
        for(const auto &def:comp) {
            size_t pos=def.find('>');
            if(pos==std::string::npos) return false;
            for(++pos;pos<def.size();++pos)
                if(def[pos]=='<'&&pos+1<def.size()&&def[pos+1]!='/'&&++nodes>4096) return false;
        }
        std::vector<size_t> costs;
        auto cost=[&](const std::string &node,size_t &total) {
            const std::string key=" xlink:href=\"#ckc";
            for(size_t pos=0;pos<node.size();++pos) {
                if(node[pos]=='<'&&pos+1<node.size()&&node[pos+1]!='/'&&++total>65536) return false;
                if(node.compare(pos,key.size(),key)==0) {
                    auto start=pos+key.size(),end=node.find('"',start);
                    if(end==std::string::npos||end==start||end-start>3) return false;
                    auto id=node.substr(start,end-start);
                    if(id.find_first_not_of("0123456789")!=std::string::npos) return false;
                    auto index=std::stoul(id);
                    if(index>=costs.size()||costs[index]>65536-total) return false;
                    total+=costs[index]; pos=end;
                }
            }
            return true;
        };
        for(const auto &def:comp) {
            size_t total=0;
            if(!cost(def,total)) return false;
            costs.push_back(total);
        }
        size_t expanded=0;
        for(const auto &item:next) if(!cost(item,expanded)) return false;
        auto svg=document(w,h,next,defs,maskDefs,comp);
        if(svg.empty()) return false;
        Handle candidate(rsvg_handle_new_from_data(reinterpret_cast<const guint8 *>(svg.data()),svg.size(),nullptr),g_object_unref);
        if(!candidate) return false;
        handle=std::move(candidate); markup=std::move(svg);
        canvasW=w; canvasH=h; shapes=std::move(next); gradients=std::move(defs); masks=std::move(maskDefs); compositions=std::move(comp);
        return true;
    }
    bool addShape(std::string shape) {
        if(!canvasW || shapes.size()>=4096) return false;
        auto next=shapes; next.push_back(std::move(shape));
        return replaceShapes(canvasW,canvasH,std::move(next));
    }
    bool removeShape(t_CKINT index) {
        if(!canvasW || index<0 || static_cast<uint64_t>(index)>=shapes.size()) return false;
        if(hasLockedLayer(shapes[index])) return false;
        auto next=shapes; next.erase(next.begin()+index);
        return replaceShapes(canvasW,canvasH,std::move(next));
    }
    using Surface=std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)>;
    Surface rasterize(int w,int h,RsvgHandle *sample=nullptr) {
        if(!handle || w<1 || h<1 || w>4096 || h>4096) return Surface(nullptr,cairo_surface_destroy);
        std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)> surface(
            cairo_image_surface_create(CAIRO_FORMAT_ARGB32,w,h),cairo_surface_destroy);
        if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return Surface(nullptr,cairo_surface_destroy);
        std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
        if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return Surface(nullptr,cairo_surface_destroy);
        cairo_translate(cr.get(),controls[0]+w/2.0,controls[1]+h/2.0);
        cairo_rotate(cr.get(),std::remainder(controls[4],360.0)*3.14159265358979323846/180.0);
        cairo_scale(cr.get(),controls[2],controls[3]);
        cairo_translate(cr.get(),-w/2.0,-h/2.0);
        cairo_push_group(cr.get());
        RsvgRectangle viewport={0,0,static_cast<double>(w),static_cast<double>(h)};
        bool rendered=rsvg_handle_render_document(sample?sample:handle.get(),cr.get(),&viewport,nullptr);
        cairo_pop_group_to_source(cr.get());
        cairo_paint_with_alpha(cr.get(),controls[5]);
        if(!rendered || cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return Surface(nullptr,cairo_surface_destroy);
        cairo_surface_flush(surface.get());
        return surface;
    }
    bool render(const std::string &path,int w,int h) {
        auto surface=rasterize(w,h);
        if(!surface) return false;
        FILE *out=mediaio::openNew(path.c_str());
        if(!out) return false;
        bool ok=cairo_surface_write_to_png_stream(surface.get(),writePng,out)==CAIRO_STATUS_SUCCESS;
        if(std::fclose(out)!=0) ok=false;
        if(!ok) std::remove(path.c_str());
        return ok;
    }
};
t_CKUINT vectorImageOffset=0;
VectorImageState *vectorState(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<VectorImageState *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,vectorImageOffset)));
}
double vectorGet(VectorImageState *p,size_t i) {
    return p?p->controls[i]:std::numeric_limits<double>::quiet_NaN();
}
double vectorSet(VectorImageState *p,size_t i,double v) {
    if(!p || !std::isfinite(v) ||
       (i<2 && std::abs(v)>32768) ||
       ((i==2 || i==3) && (v<0.001 || v>64)) ||
       (i==4 && std::abs(v)>1e9) ||
       (i==5 && (v<0 || v>1))) return std::numeric_limits<double>::quiet_NaN();
    return p->controls[i]=v;
}
}
CK_DLL_CTOR(vector_image_ctor) {
    static_assert(sizeof(t_CKUINT)>=sizeof(uintptr_t),"ChucK integer must hold native pointer");
    OBJ_MEMBER_UINT(SELF,vectorImageOffset)=0;
    auto *p=new(std::nothrow) VectorImageState;
    OBJ_MEMBER_UINT(SELF,vectorImageOffset)=reinterpret_cast<uintptr_t>(p);
}
CK_DLL_DTOR(vector_image_dtor) {
    delete vectorState(SELF,API);
    OBJ_MEMBER_UINT(SELF,vectorImageOffset)=0;
}
CK_DLL_MFUN(vector_image_load) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(p && p->loadFile(path)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_svg) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto svg=GET_NEXT_STRING_SAFE(ARGS);
        if(p && p->setSvg(svg)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_loaded) {
    auto *p=vectorState(SELF,API);
    RETURN->v_int=p && p->handle;
}
CK_DLL_MFUN(vector_image_render) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        if(p && w>=1 && w<=4096 && h>=1 && h<=4096 &&
           p->render(path,static_cast<int>(w),static_cast<int>(h))) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_reset) {
    if(auto *p=vectorState(SELF,API)) p->reset();
}
CK_DLL_MFUN(vector_image_clear) {
    if(auto *p=vectorState(SELF,API)) { p->handle.reset(); p->markup.clear(); p->shapes.clear(); p->gradients.clear(); p->masks.clear(); p->compositions.clear(); p->canvasW=p->canvasH=0; p->resetDocumentProperties(); p->reset(); }
}
CK_DLL_MFUN(vector_image_get_x) {
    RETURN->v_float=vectorGet(vectorState(SELF,API),0);
}
CK_DLL_MFUN(vector_image_set_x) {
    RETURN->v_float=vectorSet(vectorState(SELF,API),0,GET_NEXT_FLOAT(ARGS));
}
CK_DLL_MFUN(vector_image_get_y) {
    RETURN->v_float=vectorGet(vectorState(SELF,API),1);
}
CK_DLL_MFUN(vector_image_set_y) {
    RETURN->v_float=vectorSet(vectorState(SELF,API),1,GET_NEXT_FLOAT(ARGS));
}
CK_DLL_MFUN(vector_image_get_scaleX) {
    RETURN->v_float=vectorGet(vectorState(SELF,API),2);
}
CK_DLL_MFUN(vector_image_set_scaleX) {
    RETURN->v_float=vectorSet(vectorState(SELF,API),2,GET_NEXT_FLOAT(ARGS));
}
CK_DLL_MFUN(vector_image_get_scaleY) {
    RETURN->v_float=vectorGet(vectorState(SELF,API),3);
}
CK_DLL_MFUN(vector_image_set_scaleY) {
    RETURN->v_float=vectorSet(vectorState(SELF,API),3,GET_NEXT_FLOAT(ARGS));
}
CK_DLL_MFUN(vector_image_get_rotation) {
    RETURN->v_float=vectorGet(vectorState(SELF,API),4);
}
CK_DLL_MFUN(vector_image_set_rotation) {
    RETURN->v_float=vectorSet(vectorState(SELF,API),4,GET_NEXT_FLOAT(ARGS));
}
CK_DLL_MFUN(vector_image_get_opacity) {
    RETURN->v_float=vectorGet(vectorState(SELF,API),5);
}
CK_DLL_MFUN(vector_image_set_opacity) {
    RETURN->v_float=vectorSet(vectorState(SELF,API),5,GET_NEXT_FLOAT(ARGS));
}


namespace {
bool coord(double v) { return std::isfinite(v) && std::abs(v)<=1000000; }
bool color(t_CKINT rgb,double alpha) {
    return rgb>=0 && rgb<=0xffffff && std::isfinite(alpha) && alpha>=0 && alpha<=1;
}
std::ostringstream svgStream() {
    std::ostringstream o; o.imbue(std::locale::classic()); o<<std::setprecision(17); return o;
}
std::string style(t_CKINT rgb,double alpha,bool stroke) {
    auto o=svgStream();
    o<<(stroke?" stroke=\"#":" fill=\"#")<<std::hex<<std::setw(6)<<std::setfill('0')<<rgb
     <<"\""<<(stroke?" stroke-opacity=\"":" fill-opacity=\"")<<std::dec<<alpha<<"\"";
    return o.str();
}
}
CK_DLL_MFUN(vector_image_create) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        if(p && w>=1 && w<=4096 && h>=1 && h<=4096 && p->replaceDocument(w,h,{},{})) {
            p->resetDocumentProperties(); p->reset(); RETURN->v_int=1;
        }
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_rect) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),w=GET_NEXT_FLOAT(ARGS),h=GET_NEXT_FLOAT(ARGS);
        auto rgb=GET_NEXT_INT(ARGS); auto alpha=GET_NEXT_FLOAT(ARGS);
        if(!p || !coord(x)||!coord(y)||!coord(w)||!coord(h)||w<=0||h<=0||!color(rgb,alpha)) return;
        auto o=svgStream();
        o<<"<rect x=\""<<x<<"\" y=\""<<y<<"\" width=\""<<w<<"\" height=\""<<h<<"\""<<style(rgb,alpha,false)<<"/>";
        RETURN->v_int=p->addShape(o.str());
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_circle) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),r=GET_NEXT_FLOAT(ARGS);
        auto rgb=GET_NEXT_INT(ARGS); auto alpha=GET_NEXT_FLOAT(ARGS);
        if(!p || !coord(x)||!coord(y)||!coord(r)||r<=0||!color(rgb,alpha)) return;
        auto o=svgStream();
        o<<"<circle cx=\""<<x<<"\" cy=\""<<y<<"\" r=\""<<r<<"\""<<style(rgb,alpha,false)<<"/>";
        RETURN->v_int=p->addShape(o.str());
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_line) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),x2=GET_NEXT_FLOAT(ARGS),y2=GET_NEXT_FLOAT(ARGS),w=GET_NEXT_FLOAT(ARGS);
        auto rgb=GET_NEXT_INT(ARGS); auto alpha=GET_NEXT_FLOAT(ARGS);
        if(!p || !coord(x)||!coord(y)||!coord(x2)||!coord(y2)||!coord(w)||w<=0||!color(rgb,alpha)) return;
        auto o=svgStream();
        o<<"<line x1=\""<<x<<"\" y1=\""<<y<<"\" x2=\""<<x2<<"\" y2=\""<<y2<<"\" stroke-width=\""<<w<<"\""<<style(rgb,alpha,true)<<"/>";
        RETURN->v_int=p->addShape(o.str());
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_polygon) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto rgb=GET_NEXT_INT(ARGS); auto alpha=GET_NEXT_FLOAT(ARGS);
        if(!p || !a || !color(rgb,alpha)) return;
        auto n=API->object->array_float_size(a);
        if(n<6 || n>8192 || n%2) return;
        auto o=svgStream(); o<<"<polygon points=\"";
        for(t_CKINT i=0;i<n;i+=2) {
            double x=API->object->array_float_get_idx(a,i),y=API->object->array_float_get_idx(a,i+1);
            if(!coord(x)||!coord(y)) return;
            o<<x<<','<<y<<' ';
        }
        o<<"\""<<style(rgb,alpha,false)<<"/>";
        RETURN->v_int=p->addShape(o.str());
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_count) {
    auto *p=vectorState(SELF,API);
    RETURN->v_int=p && p->canvasW?static_cast<t_CKINT>(p->shapes.size()):-1;
}
CK_DLL_MFUN(vector_image_remove) {
    RETURN->v_int=0;
    try { auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS); if(p) RETURN->v_int=p->removeShape(i); } catch(...) {}
}
namespace {
// These helpers operate only on markup generated by VectorImage itself.
const std::string *shapeAt(VectorImageState *p,t_CKINT i) {
    return p&&p->canvasW&&i>=0&&static_cast<uint64_t>(i)<p->shapes.size()?&p->shapes[i]:nullptr;
}
std::string shapeTag(const std::string &s) {
    auto end=s.find_first_of(" >");
    return end==std::string::npos?"":s.substr(1,end-1);
}
bool shapeAttribute(const std::string &s,const std::string &name,std::string &value) {
    auto key=" "+name+"=\"";
    auto start=s.find(key);
    if(start==std::string::npos||start>=s.find('>')) return false;
    start+=key.size();
    auto end=s.find('"',start);
    if(end==std::string::npos) return false;
    value=s.substr(start,end-start);
    return true;
}
bool parseGeometry(const std::string &s,std::vector<double> &values) {
    auto tag=shapeTag(s);
    std::vector<std::string> names;
    if(tag=="rect"||tag=="image") names={"x","y","width","height"};
    else if(tag=="circle") names={"cx","cy","r"};
    else if(tag=="line") names={"x1","y1","x2","y2","stroke-width"};
    else if(tag=="polygon") {
        std::string points;
        if(!shapeAttribute(s,"points",points)) return false;
        std::replace(points.begin(),points.end(),',',' ');
        std::istringstream in(points); in.imbue(std::locale::classic());
        double v;
        while(in>>v) { if(!coord(v)||values.size()>=8192) return false; values.push_back(v); }
        return in.eof()&&values.size()>=6&&values.size()%2==0;
    } else return false;
    for(const auto &name:names) {
        std::string value;
        if(!shapeAttribute(s,name,value)) return false;
        std::istringstream in(value); in.imbue(std::locale::classic());
        double v;
        if(!(in>>v)||!coord(v)) return false;
        in>>std::ws;
        if(!in.eof()) return false;
        values.push_back(v);
    }
    return true;
}
bool erasePrimitive(std::string &s) {
    const std::string key=" data-ck-primitive=\"";

    auto start=s.find(key);if(start==std::string::npos)return true;
    auto end=s.find('"',start+key.size());if(end==std::string::npos)return false;
    s.erase(start,end+1-start);return true;
}
bool eraseNodeModes(std::string &s) {
    const std::string key=" data-ck-node-modes=\"";
    auto start=s.find(key);if(start==std::string::npos)return true;
    auto end=s.find('"',start+key.size());if(end==std::string::npos)return false;
    s.erase(start,end+1-start);return true;
}
bool replaceAttribute(std::string &s,const std::string &name,const std::string &value) {
    auto key=" "+name+"=\"";
    auto start=s.find(key);
    if(start==std::string::npos) return false;
    start+=key.size();
    auto end=s.find('"',start);
    if(end==std::string::npos) return false;
    s.replace(start,end-start,value);
    return true;
}
bool updateGeometry(std::string &s,const std::vector<double> &v) {
    auto tag=shapeTag(s);
    std::vector<std::string> names;
    if(tag=="rect"||tag=="image") { if(v.size()!=4||v[2]<=0||v[3]<=0) return false; names={"x","y","width","height"}; }
    else if(tag=="circle") { if(v.size()!=3||v[2]<=0) return false; names={"cx","cy","r"}; }
    else if(tag=="line") { if(v.size()!=5||v[4]<=0) return false; names={"x1","y1","x2","y2","stroke-width"}; }
    else if(tag=="polygon") {
        if(v.size()<6||v.size()>8192||v.size()%2) return false;
        auto o=svgStream();
        for(size_t i=0;i<v.size();i+=2) o<<v[i]<<','<<v[i+1]<<' ';
        return replaceAttribute(s,"points",o.str());
    } else return false;
    for(size_t i=0;i<names.size();++i) {
        auto o=svgStream(); o<<v[i];
        if(!replaceAttribute(s,names[i],o.str())) return false;
    }
    return true;
}
}
// Canonical editable path subset: explicit absolute M,L,Q,C,Z commands.
// Existing H/V paths remain accepted by the legacy editable importer.
namespace {
bool canonicalPath(const std::string &input,std::string &output) {
    if(input.empty()||input.size()>1024*1024)return false;
    std::istringstream in(input);in.imbue(std::locale::classic());
    auto o=svgStream();bool active=false,drawn=false;size_t count=0;
    char cmd;
    while(in>>cmd){
        if(++count>4096)return false;
        int n=0;
        if(cmd=='M'){n=2;active=true;}
        else if(cmd=='Z'){if(!active||!drawn)return false;active=false;}
        else if(active&&(cmd=='L'||cmd=='Q'||cmd=='C')){n=cmd=='L'?2:cmd=='Q'?4:6;drawn=true;}
        else return false;
        if(count>1)o<<' ';
        o<<cmd;
        for(int i=0;i<n;i++){
            double v;if(!(in>>v)||!coord(v))return false;
            o<<' '<<v;
        }
        if(cmd=='M')drawn=false;
    }
    if(!in.eof()||count==0)return false;
    output=o.str();return true;
}
}
namespace {
std::string textHex(const std::string &s) {
    const char *digits="0123456789abcdef"; std::string out;
    for(unsigned char c:s) { out+=digits[c>>4]; out+=digits[c&15]; }
    return out;
}
bool textUnhex(const std::string &s,std::string &out) {
    if(s.empty()||s.size()>8192||s.size()%2) return false;
    out.clear();
    for(size_t i=0;i<s.size();i+=2) {
        auto digit=[](char c)->int { return c>='0'&&c<='9'?c-'0':c>='a'&&c<='f'?c-'a'+10:-1; };
        int a=digit(s[i]),b=digit(s[i+1]); if(a<0||b<0||!(a||b)) return false;
        out+=static_cast<char>(a*16+b);
    }
    return g_utf8_validate(out.c_str(),static_cast<gssize>(out.size()),nullptr);
}
bool textOutline(const std::string &text,const std::string &family,double size,int weight,bool italic,double x,double y,std::string &d) {
    if(text.empty()||text.size()>4096||family.empty()||family.size()>256||!g_utf8_validate(text.c_str(),-1,nullptr)||
       !g_utf8_validate(family.c_str(),-1,nullptr)||!coord(x)||!coord(y)||!std::isfinite(size)||size<1||size>512||weight<100||weight>1000) return false;
    std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)> surface(cairo_recording_surface_create(CAIRO_CONTENT_COLOR_ALPHA,nullptr),cairo_surface_destroy);
    std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
    std::unique_ptr<PangoLayout,decltype(&g_object_unref)> layout(pango_cairo_create_layout(cr.get()),g_object_unref);
    std::unique_ptr<PangoFontDescription,decltype(&pango_font_description_free)> font(pango_font_description_new(),pango_font_description_free);
    if(!layout||!font||cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return false;
    pango_font_description_set_family(font.get(),family.c_str());
    pango_font_description_set_absolute_size(font.get(),size*PANGO_SCALE);
    pango_font_description_set_weight(font.get(),static_cast<PangoWeight>(weight));
    pango_font_description_set_style(font.get(),italic?PANGO_STYLE_ITALIC:PANGO_STYLE_NORMAL);
    pango_layout_set_font_description(layout.get(),font.get());
    pango_layout_set_text(layout.get(),text.c_str(),static_cast<int>(text.size()));
    cairo_move_to(cr.get(),x,y); pango_cairo_layout_path(cr.get(),layout.get());
    std::unique_ptr<cairo_path_t,decltype(&cairo_path_destroy)> path(cairo_copy_path(cr.get()),cairo_path_destroy);
    if(!path||path->status!=CAIRO_STATUS_SUCCESS||cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return false;
    auto o=svgStream(); bool drawn=false;
    for(int i=0;i<path->num_data;) {
        auto *p=&path->data[i]; int n=0;
        switch(p->header.type) {
            case CAIRO_PATH_MOVE_TO:o<<" M";n=1;break;
            case CAIRO_PATH_LINE_TO:o<<" L";n=1;drawn=true;break;
            case CAIRO_PATH_CURVE_TO:o<<" C";n=3;drawn=true;break;
            case CAIRO_PATH_CLOSE_PATH:o<<" Z";break;
            default:return false;
        }
        if(p->header.length!=n+1||i+n>=path->num_data) return false;
        for(int j=1;j<=n;++j) o<<' '<<p[j].point.x<<' '<<p[j].point.y;
        i+=p->header.length;
    }
    return drawn&&canonicalPath(o.str(),d);
}
bool textMetadata(const std::string &node,std::string &text,std::string &family,double &size,int &weight,bool &italic,double &x,double &y) {
    std::string t,f,v; int it;
    if(shapeTag(node)!="path"||!shapeAttribute(node,"data-ck-text",t)||!shapeAttribute(node,"data-ck-font",f)||
       !shapeAttribute(node,"data-ck-typography",v)||!textUnhex(t,text)||!textUnhex(f,family)) return false;
    std::istringstream in(v);in.imbue(std::locale::classic());
    if(!(in>>size>>weight>>it>>x>>y)||(it!=0&&it!=1)) return false;
    in>>std::ws; italic=it!=0;
    return in.eof()&&family.size()<=256&&std::isfinite(size)&&size>=1&&size<=512&&weight>=100&&weight<=1000&&coord(x)&&coord(y);
}
std::string typography(double size,int weight,bool italic,double x,double y) {
    auto o=svgStream();o<<size<<' '<<weight<<' '<<(italic?1:0)<<' '<<x<<' '<<y;return o.str();
}
bool textAttributes(const std::string &key) {
    return key=="data-ck-text"||key=="data-ck-font"||key=="data-ck-typography";
}
}
CK_DLL_MFUN(vector_image_add_text) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto text=GET_NEXT_STRING_SAFE(ARGS); auto family=GET_NEXT_STRING_SAFE(ARGS);
        auto size=GET_NEXT_FLOAT(ARGS); auto weight=GET_NEXT_INT(ARGS); auto italic=GET_NEXT_INT(ARGS);
        auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);auto rgb=GET_NEXT_INT(ARGS);auto alpha=GET_NEXT_FLOAT(ARGS);
        std::string d;
        if(!p||!color(rgb,alpha)||(italic!=0&&italic!=1)||weight<100||weight>1000||!textOutline(text,family,size,static_cast<int>(weight),italic!=0,x,y,d)) return;
        RETURN->v_int=p->addShape("<path d=\""+d+"\""+style(rgb,alpha,false)+" data-ck-text=\""+textHex(text)+"\" data-ck-font=\""+textHex(family)+"\" data-ck-typography=\""+typography(size,static_cast<int>(weight),italic!=0,x,y)+"\"/>");
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_get_text) {
    std::string t,f;double size,x,y;int weight;bool italic;
    try {auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));if(!s||!textMetadata(*s,t,f,size,weight,italic,x,y))t.clear();} catch(...) {t.clear();}
    RETURN->v_string=API->object->create_string(VM,t.c_str(),FALSE);
}
CK_DLL_MFUN(vector_image_text_font) {
    std::string t,f;double size,x,y;int weight;bool italic;
    try {auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));if(!s||!textMetadata(*s,t,f,size,weight,italic,x,y))f.clear();}catch(...){f.clear();}
    RETURN->v_string=API->object->create_string(VM,f.c_str(),FALSE);
}
CK_DLL_MFUN(vector_image_text_typography) {
    RETURN->v_int=0;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::string t,f;double size,x,y;int weight;bool italic;
        if(!s||!out||API->object->array_float_size(out)!=5||!textMetadata(*s,t,f,size,weight,italic,x,y))return;
        double v[]={size,static_cast<double>(weight),italic?1.0:0.0,x,y};
        for(int j=0;j<5;++j)API->object->array_float_set_idx(out,j,v[j]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(vector_image_set_text_position) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
        auto *s=shapeAt(p,i);std::string t,f,d;double size,oldX,oldY;int weight;bool italic;
        if(!s||!coord(x)||!coord(y)||!textMetadata(*s,t,f,size,weight,italic,oldX,oldY)||
           !textOutline(t,f,size,weight,italic,x,y,d))return;
        auto next=p->shapes;
        if(!replaceAttribute(next[i],"d",d)||!replaceAttribute(next[i],"data-ck-typography",typography(size,weight,italic,x,y)))return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_edit_text) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);auto text=GET_NEXT_STRING_SAFE(ARGS);auto family=GET_NEXT_STRING_SAFE(ARGS);
        auto size=GET_NEXT_FLOAT(ARGS);auto weight=GET_NEXT_INT(ARGS);auto italic=GET_NEXT_INT(ARGS);
        auto *s=shapeAt(p,i);std::string old,f,d;double oldSize,x,y;int oldWeight;bool oldItalic;
        if(!s||!textMetadata(*s,old,f,oldSize,oldWeight,oldItalic,x,y)||(italic!=0&&italic!=1)||weight<100||weight>1000||
           !textOutline(text,family,size,static_cast<int>(weight),italic!=0,x,y,d))return;
        auto next=p->shapes;auto &node=next[i];
        if(!replaceAttribute(node,"d",d)||!replaceAttribute(node,"data-ck-text",textHex(text))||
           !replaceAttribute(node,"data-ck-font",textHex(family))||!replaceAttribute(node,"data-ck-typography",typography(size,static_cast<int>(weight),italic!=0,x,y)))return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_text_to_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);auto *s=shapeAt(p,i);
        std::string t,f;double size,x,y;int weight;bool italic;
        if(!s||!textMetadata(*s,t,f,size,weight,italic,x,y))return;
        auto next=p->shapes;auto &node=next[i];
        for(const auto *key:{"data-ck-text","data-ck-font","data-ck-typography"}) {
            std::string v;if(!shapeAttribute(node,key,v))return;
            auto pos=node.find(" "+std::string(key)+"=\"");
            node.erase(pos,std::string(key).size()+4+v.size());
        }
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_add_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto raw=GET_NEXT_STRING_SAFE(ARGS);
        auto rgb=GET_NEXT_INT(ARGS);auto alpha=GET_NEXT_FLOAT(ARGS);
        std::string d;
        if(!p||!color(rgb,alpha)||!canonicalPath(raw,d))return;
        RETURN->v_int=p->addShape("<path d=\""+d+"\""+style(rgb,alpha,false)+"/>");
    }catch(...){}
}
CK_DLL_MFUN(vector_image_get_path) {
    std::string d;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        if(s&&shapeTag(*s)=="path")shapeAttribute(*s,"d",d);
    }catch(...){}
    RETURN->v_string=API->object->create_string(VM,d.c_str(),FALSE);
}
CK_DLL_MFUN(vector_image_set_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);
        auto raw=GET_NEXT_STRING_SAFE(ARGS);
        auto *s=shapeAt(p,i);std::string d;
        if(!s||shapeTag(*s)!="path"||!canonicalPath(raw,d))return;
        auto next=p->shapes;
        if(!erasePrimitive(next[i])||!eraseNodeModes(next[i])||!replaceAttribute(next[i],"d",d))return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}

namespace {
struct PathSegment { char cmd; double startX,startY; std::array<double,6> v{}; };
struct PathSub { double x=0,y=0; bool closed=false; std::vector<PathSegment> segments; };
bool reversePath(const std::string &raw,std::string &out) {
    std::string canonical;
    if(!canonicalPath(raw,canonical))return false;
    std::istringstream in(canonical);in.imbue(std::locale::classic());
    std::vector<PathSub> subs;double x=0,y=0;char cmd;
    while(in>>cmd){
        if(cmd=='M'){
            in>>x>>y;subs.push_back(PathSub{});subs.back().x=x;subs.back().y=y;
        }else if(cmd=='Z'){subs.back().closed=true;}
        else{
            PathSegment s{cmd,x,y,{}};
            int n=cmd=='L'?2:cmd=='Q'?4:6;
            for(int i=0;i<n;i++)in>>s.v[i];
            x=s.v[n-2];y=s.v[n-1];subs.back().segments.push_back(s);
        }
    }
    auto o=svgStream();
    for(const auto &sub:subs){
        if(o.tellp()>0)o<<' ';
        double endX=sub.x,endY=sub.y;
        if(!sub.segments.empty()){
            const auto &s=sub.segments.back();int n=s.cmd=='L'?2:s.cmd=='Q'?4:6;
            endX=s.v[n-2];endY=s.v[n-1];
        }
        o<<"M "<<endX<<' '<<endY;
        for(auto it=sub.segments.rbegin();it!=sub.segments.rend();++it){
            const auto &s=*it;o<<' '<<s.cmd;
            if(s.cmd=='Q')o<<' '<<s.v[0]<<' '<<s.v[1];
            if(s.cmd=='C')o<<' '<<s.v[2]<<' '<<s.v[3]<<' '<<s.v[0]<<' '<<s.v[1];
            o<<' '<<s.startX<<' '<<s.startY;
        }
        if(sub.closed)o<<" Z";
    }
    return canonicalPath(o.str(),out);
}
}
namespace {
int segmentArity(char cmd) { return cmd=='L'?2:cmd=='Q'?4:6; }
bool readPathSubs(const std::string &raw,std::vector<PathSub> &subs) {
    std::string canonical;
    if(!canonicalPath(raw,canonical)) return false;
    std::istringstream in(canonical); in.imbue(std::locale::classic());
    double x=0,y=0; char cmd;
    while(in>>cmd) {
        if(cmd=='M') { in>>x>>y; subs.push_back(PathSub{}); subs.back().x=x; subs.back().y=y; }
        else if(cmd=='Z') subs.back().closed=true;
        else {
            PathSegment s{cmd,x,y,{}};
            int n=segmentArity(cmd);
            for(int i=0;i<n;++i) in>>s.v[i];
            x=s.v[n-2]; y=s.v[n-1]; subs.back().segments.push_back(s);
        }
    }
    return !subs.empty();
}
bool pathSubs(VectorImageState *p,t_CKINT i,std::vector<PathSub> &subs) {
    auto *s=shapeAt(p,i); std::string raw;
    return s&&shapeTag(*s)=="path"&&shapeAttribute(*s,"d",raw)&&readPathSubs(raw,subs);
}
using NodeModes=std::map<std::pair<size_t,size_t>,int>;
bool closingAlias(const PathSub &s) {
    if(!s.closed||s.segments.empty())return false;
    const auto &last=s.segments.back();int n=segmentArity(last.cmd);
    return last.v[n-2]==s.x&&last.v[n-1]==s.y;
}
size_t canonicalNode(const PathSub &s,size_t node) {
    return node==s.segments.size()&&closingAlias(s)?0:node;
}
bool readNodeModes(const std::string &node,const std::vector<PathSub> &subs,NodeModes &modes) {
    std::string raw;
    if(!shapeAttribute(node,"data-ck-node-modes",raw))return true;
    if(raw.empty()||raw.size()>65536)return false;
    std::istringstream in(raw);in.imbue(std::locale::classic());
    while(true) {
        in>>std::ws;if(in.eof())break;
        size_t sub,n;int mode;
        if(!(in>>sub>>n>>mode)||sub>=subs.size()||n>subs[sub].segments.size()||
           mode<1||mode>2||(!subs[sub].closed&&(n==0||n==subs[sub].segments.size()))||
           canonicalNode(subs[sub],n)!=n||modes.size()>=4096||!modes.emplace(std::make_pair(sub,n),mode).second)return false;
    }
    return true;
}
bool commitPathSubs(VectorImageState *p,t_CKINT i,const std::vector<PathSub> &subs,const NodeModes *modes=nullptr) {
    auto o=svgStream();
    for(const auto &sub:subs) {
        if(o.tellp()>0) o<<' ';
        o<<"M "<<sub.x<<' '<<sub.y;
        for(const auto &s:sub.segments) {
            o<<' '<<s.cmd;
            for(int k=0;k<segmentArity(s.cmd);++k) o<<' '<<s.v[k];
        }
        if(sub.closed) o<<" Z";
    }
    std::string d;
    if(!canonicalPath(o.str(),d)) return false;
    auto next=p->shapes;
    if(!erasePrimitive(next[i])||!eraseNodeModes(next[i])||!replaceAttribute(next[i],"d",d))return false;
    if(modes&&!modes->empty()) {
        auto meta=svgStream();
        for(const auto &entry:*modes)meta<<entry.first.first<<' '<<entry.first.second<<' '<<entry.second<<' ';
        next[i].insert(next[i].size()-2," data-ck-node-modes=\""+meta.str()+"\"");
    }
    return p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
}
bool subIndex(const std::vector<PathSub> &subs,t_CKINT sub) {
    return sub>=0&&static_cast<size_t>(sub)<subs.size();
}
bool segIndex(const PathSub &sub,t_CKINT seg) {
    return seg>=0&&static_cast<size_t>(seg)<sub.segments.size();
}
}
CK_DLL_MFUN(vector_image_subpath_count) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs;
        if(pathSubs(p,i,subs)) RETURN->v_int=static_cast<t_CKINT>(subs.size());
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_segment_count) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),sub=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs;
        if(pathSubs(p,i,subs)&&subIndex(subs,sub)) RETURN->v_int=static_cast<t_CKINT>(subs[sub].segments.size());
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_move_path_node) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),sub=GET_NEXT_INT(ARGS),node=GET_NEXT_INT(ARGS);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
        std::vector<PathSub> subs;
        if(!coord(x)||!coord(y)||!pathSubs(p,i,subs)||!subIndex(subs,sub)||node<0||
           static_cast<size_t>(node)>subs[sub].segments.size()) return;
        auto &s=subs[sub];
        NodeModes modes;if(!readNodeModes(p->shapes[i],subs,modes))return;
        bool alias=closingAlias(s);node=static_cast<t_CKINT>(canonicalNode(s,static_cast<size_t>(node)));
        double ox=s.x,oy=s.y;
        if(node>0){const auto &seg=s.segments[node-1];int n=segmentArity(seg.cmd);ox=seg.v[n-2];oy=seg.v[n-1];}
        double dx=x-ox,dy=y-oy;
        bool constrained=modes.count({static_cast<size_t>(sub),static_cast<size_t>(node)})!=0;
        if(node==0) {
            s.x=x;s.y=y;
            if(alias){auto &last=s.segments.back();int n=segmentArity(last.cmd);last.v[n-2]=x;last.v[n-1]=y;}
        } else {auto &seg=s.segments[node-1];int n=segmentArity(seg.cmd);seg.v[n-2]=x;seg.v[n-1]=y;}
        if(constrained) {
            size_t incoming=node==0?s.segments.size()-1:static_cast<size_t>(node-1);
            size_t outgoing=static_cast<size_t>(node);
            if(incoming<s.segments.size()&&s.segments[incoming].cmd=='C'){s.segments[incoming].v[2]+=dx;s.segments[incoming].v[3]+=dy;}
            if(outgoing<s.segments.size()&&s.segments[outgoing].cmd=='C'){s.segments[outgoing].v[0]+=dx;s.segments[outgoing].v[1]+=dy;}
        }
        RETURN->v_int=commitPathSubs(p,i,subs,&modes);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_split_path_segment) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),sub=GET_NEXT_INT(ARGS),seg=GET_NEXT_INT(ARGS);
        double t=GET_NEXT_FLOAT(ARGS);
        std::vector<PathSub> subs;
        if(!std::isfinite(t)||t<=0||t>=1||!pathSubs(p,i,subs)||!subIndex(subs,sub)) return;
        auto &path=subs[sub]; auto &segments=path.segments;
        if(path.closed&&seg>=0&&static_cast<size_t>(seg)==segments.size()&&!segments.empty()) {
            const auto &last=segments.back();int n=segmentArity(last.cmd);
            double x=last.v[n-2],y=last.v[n-1];
            if(x==path.x&&y==path.y)return;
            PathSegment middle{'L',x,y,{}};
            middle.v[0]=(1-t)*x+t*path.x;middle.v[1]=(1-t)*y+t*path.y;
            segments.push_back(middle);
            RETURN->v_int=commitPathSubs(p,i,subs);return;
        }
        if(!segIndex(path,seg))return;
        auto s=segments[seg],a=s,b=s;
        int degree=segmentArity(s.cmd)/2;
        std::array<std::array<double,2>,4> points{};
        points[0]={{s.startX,s.startY}};
        for(int k=1;k<=degree;++k) points[k]={{s.v[2*k-2],s.v[2*k-1]}};
        for(int level=1;level<=degree;++level) {
            for(int k=0;k<=degree-level;++k)
                for(int axis=0;axis<2;++axis) points[k][axis]=(1-t)*points[k][axis]+t*points[k+1][axis];
            a.v[2*level-2]=points[0][0]; a.v[2*level-1]=points[0][1];
            if(level<degree) {
                b.v[2*(degree-level)-2]=points[degree-level][0];
                b.v[2*(degree-level)-1]=points[degree-level][1];
            }
        }
        segments[seg]=a; segments.insert(segments.begin()+seg+1,b);
        RETURN->v_int=commitPathSubs(p,i,subs);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_remove_path_node) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),sub=GET_NEXT_INT(ARGS),node=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs;
        if(!pathSubs(p,i,subs)||!subIndex(subs,sub)||node<0||
           static_cast<size_t>(node)>subs[sub].segments.size()) return;
        auto &s=subs[sub];
        if(s.segments.size()<=1) return;
        if(node==0) {
            const auto &first=s.segments.front();int n=segmentArity(first.cmd);
            s.x=first.v[n-2];s.y=first.v[n-1];
            s.segments.erase(s.segments.begin());
        } else s.segments.erase(s.segments.begin()+node-1);
        RETURN->v_int=commitPathSubs(p,i,subs);
    } catch(...) {}
}

namespace {
// Elevate a line or quadratic to cubic without changing its geometry.
void cubicSegment(PathSegment &s) {
    if(s.cmd=='C') return;
    double x=s.startX,y=s.startY;
    if(s.cmd=='L') {
        double ex=s.v[0],ey=s.v[1];
        s.v={{x+(ex-x)/3,y+(ey-y)/3,x+2*(ex-x)/3,y+2*(ey-y)/3,ex,ey}};
    } else {
        double qx=s.v[0],qy=s.v[1],ex=s.v[2],ey=s.v[3];
        s.v={{x+2*(qx-x)/3,y+2*(qy-y)/3,ex+2*(qx-ex)/3,ey+2*(qy-ey)/3,ex,ey}};
    }
    s.cmd='C';
}
// Materialize a nonzero implicit closing edge only when a handle needs it.
bool tangentSegment(PathSub &s,t_CKINT node,t_CKINT side,size_t &index) {
    if(node<0||static_cast<size_t>(node)>s.segments.size()||s.segments.empty())return false;
    size_t n=s.segments.size();
    const auto &last=s.segments.back();int arity=segmentArity(last.cmd);
    double x=last.v[arity-2],y=last.v[arity-1];
    bool coincident=x==s.x&&y==s.y;
    if(side==0&&node==0) {
        if(!s.closed)return false;
        if(!coincident) {
            PathSegment edge{'L',x,y,{}};edge.v[0]=s.x;edge.v[1]=s.y;
            s.segments.push_back(edge);
        }
        index=s.segments.size()-1;return true;
    }
    if(side==1&&static_cast<size_t>(node)==n) {
        if(!s.closed)return false;
        if(coincident){index=0;return true;}
        PathSegment edge{'L',x,y,{}};edge.v[0]=s.x;edge.v[1]=s.y;
        s.segments.push_back(edge);index=n;return true;
    }
    index=static_cast<size_t>(side==0?node-1:node);return true;
}
bool pathNodePoint(const PathSub &s,t_CKINT node,double &x,double &y) {
    if(node<0||static_cast<size_t>(node)>s.segments.size()) return false;
    if(node==0) { x=s.x; y=s.y; }
    else { const auto &a=s.segments[node-1]; int n=segmentArity(a.cmd); x=a.v[n-2]; y=a.v[n-1]; }
    return true;
}
}
namespace {
bool constrainHandles(PathSub &s,t_CKINT node,t_CKINT side,int mode) {
    double x,y;if(!pathNodePoint(s,node,x,y))return false;
    size_t incoming,outgoing;
    if(!tangentSegment(s,node,0,incoming)||!tangentSegment(s,node,1,outgoing)||incoming==outgoing)return false;
    auto &a=s.segments[incoming];auto &b=s.segments[outgoing];
    cubicSegment(a);cubicSegment(b);
    double *source=side==0?&a.v[2]:&b.v[0];
    double *target=side==0?&b.v[0]:&a.v[2];
    double dx=x-source[0],dy=y-source[1],len=std::hypot(dx,dy);
    if(len<=1e-12){if(mode==2){target[0]=x;target[1]=y;}return true;}
    double factor=mode==2?1:std::hypot(target[0]-x,target[1]-y)/len;
    target[0]=x+dx*factor;target[1]=y+dy*factor;return true;
}
}
CK_DLL_MFUN(vector_image_set_path_tangent) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),sub=GET_NEXT_INT(ARGS),node=GET_NEXT_INT(ARGS);
        auto side=GET_NEXT_INT(ARGS); double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
        std::vector<PathSub> subs; double nx,ny;
        if(!coord(x)||!coord(y)||(side!=0&&side!=1)||!pathSubs(p,i,subs)||!subIndex(subs,sub)) return;
        auto &s=subs[sub];
        if(!pathNodePoint(s,node,nx,ny)) return;
        NodeModes modes;if(!readNodeModes(p->shapes[i],subs,modes))return;
        node=static_cast<t_CKINT>(canonicalNode(s,static_cast<size_t>(node)));
        size_t index;
        if(!tangentSegment(s,node,side,index))return;
        auto &a=s.segments[index]; cubicSegment(a);
        int k=side==0?2:0; a.v[k]=x; a.v[k+1]=y;
        auto it=modes.find({static_cast<size_t>(sub),static_cast<size_t>(node)});
        if(it!=modes.end()&&!constrainHandles(s,node,side,it->second))return;
        RETURN->v_int=commitPathSubs(p,i,subs,&modes);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_path_node_mode) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),sub=GET_NEXT_INT(ARGS),node=GET_NEXT_INT(ARGS),mode=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs; double x,y;
        if(mode<0||mode>2||!pathSubs(p,i,subs)||!subIndex(subs,sub)) return;
        auto &s=subs[sub];
        if(!pathNodePoint(s,node,x,y))return;
        size_t incoming,outgoing;
        if(!tangentSegment(s,node,0,incoming)||!tangentSegment(s,node,1,outgoing)||incoming==outgoing)return;
        NodeModes modes;if(!readNodeModes(p->shapes[i],subs,modes))return;
        auto key=std::make_pair(static_cast<size_t>(sub),canonicalNode(s,static_cast<size_t>(node)));
        bool had=modes.erase(key)!=0;
        // Corner leaves independent handles untouched; smooth aligns, symmetric equalizes.
        if(mode==0) { RETURN->v_int=had?commitPathSubs(p,i,subs,&modes):1; return; }
        auto &a=s.segments[incoming]; auto &b=s.segments[outgoing];
        cubicSegment(a); cubicSegment(b);
        double dx=x-a.v[2],dy=y-a.v[3],len=std::hypot(dx,dy);
        double out=std::hypot(b.v[0]-x,b.v[1]-y);
        if(len<=1e-12) return;
        double factor=mode==2?1:out/len;
        b.v[0]=x+dx*factor; b.v[1]=y+dy*factor;
        RETURN->v_int=commitPathSubs(p,i,subs,&modes);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_remove_path_tangent) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),sub=GET_NEXT_INT(ARGS),node=GET_NEXT_INT(ARGS),side=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs; double x,y;
        if((side!=0&&side!=1)||!pathSubs(p,i,subs)||!subIndex(subs,sub)) return;
        auto &s=subs[sub];
        NodeModes modes;if(!readNodeModes(p->shapes[i],subs,modes))return;
        if(!pathNodePoint(s,node,x,y))return;
        node=static_cast<t_CKINT>(canonicalNode(s,static_cast<size_t>(node)));
        size_t index;if(!tangentSegment(s,node,side,index))return;
        auto &a=s.segments[index]; cubicSegment(a);
        int k=side==0?2:0; a.v[k]=x; a.v[k+1]=y;
        auto it=modes.find({static_cast<size_t>(sub),static_cast<size_t>(node)});
        if(it!=modes.end()&&!constrainHandles(s,node,side,it->second))return;
        RETURN->v_int=commitPathSubs(p,i,subs,&modes);
    } catch(...) {}
}

CK_DLL_MFUN(vector_image_get_node_mode) {
    RETURN->v_int=-1;try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS),sub=GET_NEXT_INT(ARGS),node=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs;NodeModes modes;double x,y;
        if(!pathSubs(p,i,subs)||!subIndex(subs,sub)||!pathNodePoint(subs[sub],node,x,y)||!readNodeModes(p->shapes[i],subs,modes))return;
        auto it=modes.find({static_cast<size_t>(sub),canonicalNode(subs[sub],static_cast<size_t>(node))});
        RETURN->v_int=it==modes.end()?0:it->second;
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_set_node_mode) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS),sub=GET_NEXT_INT(ARGS),node=GET_NEXT_INT(ARGS),mode=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs;NodeModes modes;double x,y;
        if(mode<0||mode>2||!pathSubs(p,i,subs)||!subIndex(subs,sub)||!pathNodePoint(subs[sub],node,x,y)||!readNodeModes(p->shapes[i],subs,modes))return;
        auto &s=subs[sub];node=static_cast<t_CKINT>(canonicalNode(s,static_cast<size_t>(node)));
        auto key=std::make_pair(static_cast<size_t>(sub),static_cast<size_t>(node));
        if(mode==0)modes.erase(key);
        else {if(!constrainHandles(s,node,0,mode))return;modes[key]=static_cast<int>(mode);}
        RETURN->v_int=commitPathSubs(p,i,subs,&modes);
    }catch(...) {}
}
namespace {
constexpr double bezierCircleK=0.5522847498307936;
std::string ellipsePath(double x,double y,double rx,double ry) {
    auto o=svgStream(); double kx=rx*bezierCircleK,ky=ry*bezierCircleK;
    o<<"M "<<x+rx<<' '<<y
     <<" C "<<x+rx<<' '<<y+ky<<' '<<x+kx<<' '<<y+ry<<' '<<x<<' '<<y+ry
     <<" C "<<x-kx<<' '<<y+ry<<' '<<x-rx<<' '<<y+ky<<' '<<x-rx<<' '<<y
     <<" C "<<x-rx<<' '<<y-ky<<' '<<x-kx<<' '<<y-ry<<' '<<x<<' '<<y-ry
     <<" C "<<x+kx<<' '<<y-ry<<' '<<x+rx<<' '<<y-ky<<' '<<x+rx<<' '<<y<<" Z";
    return o.str();
}
bool primitiveGeometry(int kind,const std::vector<double> &v,std::string &value) {
    for(double q:v) if(!coord(q)) return false;
    if(kind==0&&v.size()==4) {
        if(v[2]<=0||v[3]<=0) return false;
        return canonicalPath(ellipsePath(v[0],v[1],v[2],v[3]),value);
    }
    if(kind==1&&v.size()==6) {
        double x=v[0],y=v[1],w=v[2],h=v[3],rx=v[4],ry=v[5];
        if(w<=0||h<=0||rx<0||ry<0||rx>w/2||ry>h/2||((rx==0)!=(ry==0))) return false;
        auto o=svgStream();
        double r=x+w,b=y+h,kx=rx*bezierCircleK,ky=ry*bezierCircleK;
        o<<"M "<<x+rx<<' '<<y<<" L "<<r-rx<<' '<<y;
        if(rx>0) o<<" C "<<r-rx+kx<<' '<<y<<' '<<r<<' '<<y+ry-ky<<' '<<r<<' '<<y+ry;
        o<<" L "<<r<<' '<<b-ry;
        if(rx>0) o<<" C "<<r<<' '<<b-ry+ky<<' '<<r-rx+kx<<' '<<b<<' '<<r-rx<<' '<<b;
        o<<" L "<<x+rx<<' '<<b;
        if(rx>0) o<<" C "<<x+rx-kx<<' '<<b<<' '<<x<<' '<<b-ry+ky<<' '<<x<<' '<<b-ry;
        o<<" L "<<x<<' '<<y+ry;
        if(rx>0) o<<" C "<<x<<' '<<y+ry-ky<<' '<<x+rx-kx<<' '<<y<<' '<<x+rx<<' '<<y;
        o<<" Z";
    
        return canonicalPath(o.str(),value);
    }
    if(kind==2&&v.size()==6) {
        double x=v[0],y=v[1],outer=v[2],inner=v[3],vertices=v[4],degrees=v[5];
        if(outer<=0||inner<=0||inner>outer||vertices<3||vertices>1024||std::floor(vertices)!=vertices) return false;
        int count=static_cast<int>(vertices)*(inner<outer?2:1);
        auto o=svgStream();
        for(int i=0;i<count;++i) {
            double a=(degrees+360.0*i/count)*3.14159265358979323846/180.0;
            double r=i%2&&inner<outer?inner:outer;
            double px=x+r*std::cos(a),py=y+r*std::sin(a);
            if(!coord(px)||!coord(py)) return false;
            o<<px<<','<<py<<' ';
        }
        value=o.str();return true;
    }
    return false;
}
std::string primitiveData(int kind,const std::vector<double> &v) {
    auto o=svgStream();o<<kind;for(double q:v)o<<' '<<q;return o.str();
}
bool readPrimitive(const std::string &node,int &kind,std::vector<double> &v) {
    std::string raw,expected,actual;
    if(!shapeAttribute(node,"data-ck-primitive",raw)||raw.size()>512) return false;
    std::istringstream in(raw);in.imbue(std::locale::classic());
    if(!(in>>kind)||kind<0||kind>2) return false;
    v.resize(kind==0?4:6);
    for(auto &q:v) if(!(in>>q)) return false;
    in>>std::ws;
    if(!in.eof()||!primitiveGeometry(kind,v,expected)||
       shapeTag(node)!=(kind==2?"polygon":"path")||
       !shapeAttribute(node,kind==2?"points":"d",actual)) return false;
    if(kind==2) {
        std::vector<double> a,b;
        return parseGeometry(node,a)&&parseGeometry("<polygon points=\""+expected+"\"/>",b)&&a==b;
    }
    std::string normalized;
    return canonicalPath(actual,normalized)&&normalized==expected;
}
bool addPrimitive(VectorImageState *p,int kind,const std::vector<double> &v,t_CKINT rgb,double alpha) {
    std::string value;
    if(!p||!color(rgb,alpha)||!primitiveGeometry(kind,v,value)) return false;
    return p->addShape(std::string(kind==2?"<polygon points=\"":"<path d=\"")+value+"\""+
        style(rgb,alpha,false)+" data-ck-primitive=\""+primitiveData(kind,v)+"\"/>");
}
}
CK_DLL_MFUN(vector_image_ellipse) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),rx=GET_NEXT_FLOAT(ARGS),ry=GET_NEXT_FLOAT(ARGS);
        auto rgb=GET_NEXT_INT(ARGS);double alpha=GET_NEXT_FLOAT(ARGS);
        RETURN->v_int=addPrimitive(p,0,{x,y,rx,ry},rgb,alpha);
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_rounded_rect) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),w=GET_NEXT_FLOAT(ARGS),h=GET_NEXT_FLOAT(ARGS),
            rx=GET_NEXT_FLOAT(ARGS),ry=GET_NEXT_FLOAT(ARGS);
        auto rgb=GET_NEXT_INT(ARGS);double alpha=GET_NEXT_FLOAT(ARGS);
        RETURN->v_int=addPrimitive(p,1,{x,y,w,h,rx,ry},rgb,alpha);
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_radial_polygon) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),outer=GET_NEXT_FLOAT(ARGS),inner=GET_NEXT_FLOAT(ARGS);
        auto vertices=GET_NEXT_INT(ARGS);double degrees=GET_NEXT_FLOAT(ARGS);
        auto rgb=GET_NEXT_INT(ARGS);double alpha=GET_NEXT_FLOAT(ARGS);
        RETURN->v_int=addPrimitive(p,2,{x,y,outer,inner,static_cast<double>(vertices),degrees},rgb,alpha);
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_primitive_kind) {
    RETURN->v_int=-1;try {
        auto *node=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));int kind;std::vector<double> v;
        if(node&&readPrimitive(*node,kind,v)) RETURN->v_int=kind;
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_get_primitive) {
    RETURN->v_int=0;try {
        auto *node=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        int kind;std::vector<double> v;
        if(!node||!a||!readPrimitive(*node,kind,v)||API->object->array_float_size(a)!=static_cast<t_CKINT>(v.size())) return;
        for(size_t i=0;i<v.size();++i) API->object->array_float_set_idx(a,i,v[i]);
        RETURN->v_int=1;
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_set_primitive) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *node=shapeAt(p,i);int kind;std::vector<double> v;
        if(!node||!a||!readPrimitive(*node,kind,v)||API->object->array_float_size(a)!=static_cast<t_CKINT>(v.size())) return;
        for(size_t k=0;k<v.size();++k)v[k]=API->object->array_float_get_idx(a,k);
        std::string value;if(!primitiveGeometry(kind,v,value))return;
        auto next=p->shapes;
        if(!replaceAttribute(next[i],kind==2?"points":"d",value)||
           !replaceAttribute(next[i],"data-ck-primitive",primitiveData(kind,v)))return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_primitive_to_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto *s=shapeAt(p,i); std::vector<double> g;
        if(!s) return;
        auto tag=shapeTag(*s);
        if(tag=="path") {
            std::string v;
            if(!shapeAttribute(*s,"data-ck-primitive",v)) {RETURN->v_int=1;return;}
            auto next=p->shapes;if(!erasePrimitive(next[i]))return;
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));return;
        }
        if(!parseGeometry(*s,g)) return;
        auto o=svgStream();
        if(tag=="rect") {
            o<<"M "<<g[0]<<' '<<g[1]<<" L "<<g[0]+g[2]<<' '<<g[1]
             <<" L "<<g[0]+g[2]<<' '<<g[1]+g[3]<<" L "<<g[0]<<' '<<g[1]+g[3]<<" Z";
        } else if(tag=="circle") o<<ellipsePath(g[0],g[1],g[2],g[2]);
        else if(tag=="line") o<<"M "<<g[0]<<' '<<g[1]<<" L "<<g[2]<<' '<<g[3];
        else if(tag=="polygon") {
            for(size_t k=0;k<g.size();k+=2) o<<(k?" L ":"M ")<<g[k]<<' '<<g[k+1];
            o<<" Z";
        } else return;
        std::string d;
        if(!canonicalPath(o.str(),d)) return;
        std::string item="<path d=\""+d+"\"";
        // An SVG line has no implicit fill, but a path defaults to black.
        std::string originalFill;
        if(tag=="line"&&!shapeAttribute(*s,"fill",originalFill)) item+=" fill=\"none\"";
        for(const auto *key:{"fill","fill-opacity","stroke","stroke-opacity","stroke-width","opacity","transform","fill-rule","stroke-linecap","stroke-linejoin","stroke-miterlimit","clip-path","mask"}) {
            std::string val;
            if(shapeAttribute(*s,key,val)) item+=" "+std::string(key)+"=\""+val+"\"";
        }
        item+="/>";
        auto next=p->shapes; next[i]=std::move(item);
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}

namespace {
using PathPoint=std::array<double,2>;
bool sampledPath(const PathSub &sub,int samples,std::vector<PathPoint> &points,std::vector<double> &lengths) {
    points.push_back({{sub.x,sub.y}}); lengths.push_back(0);
    auto append=[&](PathPoint q) {
        double d=std::hypot(q[0]-points.back()[0],q[1]-points.back()[1]);
        if(d>1e-12) { points.push_back(q); lengths.push_back(lengths.back()+d); }
    };
    for(const auto &s:sub.segments) {
        int degree=segmentArity(s.cmd)/2;
        int n=degree==1?1:samples;
        for(int j=1;j<=n;++j) {
            double t=double(j)/n;
            PathPoint p[4]={{s.startX,s.startY}};
            for(int k=1;k<=degree;++k) p[k]={{s.v[2*k-2],s.v[2*k-1]}};
            for(int level=degree;level>0;--level)
                for(int k=0;k<level;++k)
                    for(int a=0;a<2;++a) p[k][a]=(1-t)*p[k][a]+t*p[k+1][a];
            append(p[0]);
            if(points.size()>4095) return false;
        }
    }
    if(sub.closed) append({{sub.x,sub.y}});
    return points.size()>1&&points.size()<=4095;
}
CK_DLL_MFUN(vector_image_sample_closed_subpath) {
    RETURN->v_int=0;
    try {
        auto *state=vectorState(SELF,API);
        const auto shape=GET_NEXT_INT(ARGS),subpath=GET_NEXT_INT(ARGS);
        const auto samples=GET_NEXT_INT(ARGS);
        auto output=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<PathSub> subs;
        if(!output || samples<2 || samples>128 || !pathSubs(state,shape,subs) ||
           !subIndex(subs,subpath)) return;
        const auto &sub=subs[subpath];
        std::vector<PathPoint> points;
        std::vector<double> lengths;
        // Some glyph contours return to their start without an explicit Z.
        if(!sampledPath(sub,samples,points,lengths) || points.size()<4 ||
           points.front()!=points.back()) return;
        points.pop_back();
        const auto size=API->object->array_float_size(output);
        if(size && size!=static_cast<t_CKINT>(2*points.size())) return;
        for(size_t i=0;size && i<points.size();++i) {
            API->object->array_float_set_idx(output,2*i,points[i][0]);
            API->object->array_float_set_idx(output,2*i+1,-points[i][1]);
        }
        RETURN->v_int=points.size();
    } catch(...) {}
}

PathPoint pointAt(const std::vector<PathPoint> &p,const std::vector<double> &l,double distance) {
    if(distance<=0) return p.front();
    if(distance>=l.back()) return p.back();
    auto k=static_cast<size_t>(std::upper_bound(l.begin(),l.end(),distance)-l.begin());
    double t=(distance-l[k-1])/(l[k]-l[k-1]);
    return {{p[k-1][0]+t*(p[k][0]-p[k-1][0]),p[k-1][1]+t*(p[k][1]-p[k-1][1])}};
}
void polylineSegment(PathSub &sub,PathPoint p) {
    PathSegment s{'L',sub.x,sub.y,{}};
    if(!sub.segments.empty()) { s.startX=sub.segments.back().v[0]; s.startY=sub.segments.back().v[1]; }
    s.v[0]=p[0]; s.v[1]=p[1]; sub.segments.push_back(s);
}
PathSub slicePath(const std::vector<PathPoint> &p,const std::vector<double> &l,double a,double b) {
    auto start=pointAt(p,l,a); PathSub sub; sub.x=start[0]; sub.y=start[1];
    for(size_t k=1;k+1<p.size();++k)
        if(l[k]>a&&l[k]<b) polylineSegment(sub,p[k]);
    polylineSegment(sub,pointAt(p,l,b)); return sub;
}
}
namespace {
bool applytrimModifier(const std::vector<PathSub> &subs,double start,double end,double offset,int samples,std::vector<PathSub> &result) {
        if(!std::isfinite(start)||!std::isfinite(end)||!std::isfinite(offset)||
           start<0||end>1||start>=end||samples<2||samples>128||subs.empty()) return false;
        if(start==0&&end==1) { result=subs; return true; }
        double a=std::fmod(start+std::fmod(offset,1.0),1.0); if(a<0) a+=1;
        double b=a+end-start;
        for(const auto &sub:subs) {
            std::vector<PathPoint> points; std::vector<double> lengths;
            if(!sampledPath(sub,static_cast<int>(samples),points,lengths)) return false;
            double total=lengths.back();
            result.push_back(slicePath(points,lengths,a*total,std::min(b,1.0)*total));
            if(b>1) result.push_back(slicePath(points,lengths,0,(b-1)*total));
        }
    return true;
}
}
CK_DLL_MFUN(vector_image_trim_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto index=GET_NEXT_INT(ARGS);
        double start=GET_NEXT_FLOAT(ARGS),end=GET_NEXT_FLOAT(ARGS),offset=GET_NEXT_FLOAT(ARGS);
        auto samples=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs,result;
        if(pathSubs(p,index,subs)&&applytrimModifier(subs,start,end,offset,samples,result)) RETURN->v_int=commitPathSubs(p,index,result);
    } catch(...) {}
}
namespace {
bool applyzigzagModifier(const std::vector<PathSub> &subs,double amplitude,int teeth,int samples,std::vector<PathSub> &result) {
        if(!coord(amplitude)||amplitude<0||teeth<1||teeth>1024||samples<2||samples>128||subs.empty()) return false;
        for(const auto &sub:subs) {
            std::vector<PathPoint> points; std::vector<double> lengths;
            if(!sampledPath(sub,static_cast<int>(samples),points,lengths)) return false;
            PathSub out; out.x=sub.x; out.y=sub.y; out.closed=sub.closed;
            double total=lengths.back(),step=total/(2*teeth);
            for(t_CKINT k=1;k<2*teeth;++k) {
                double d=k*step;
                auto q=pointAt(points,lengths,d);
                auto before=pointAt(points,lengths,d-step*0.01),after=pointAt(points,lengths,d+step*0.01);
                double dx=after[0]-before[0],dy=after[1]-before[1],n=std::hypot(dx,dy);
                if(n<=1e-12) return false;
                double sign=k%2?1:-1;
                q[0]-=sign*amplitude*dy/n; q[1]+=sign*amplitude*dx/n;
                polylineSegment(out,q);
            }
            if(!sub.closed) polylineSegment(out,points.back());
            result.push_back(std::move(out));
        }
    return true;
}
}
CK_DLL_MFUN(vector_image_zigzag_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto index=GET_NEXT_INT(ARGS);
        double amplitude=GET_NEXT_FLOAT(ARGS); auto teeth=GET_NEXT_INT(ARGS),samples=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs,result;
        if(pathSubs(p,index,subs)&&applyzigzagModifier(subs,amplitude,teeth,samples,result)) RETURN->v_int=commitPathSubs(p,index,result);
    } catch(...) {}
}

namespace {
bool offsetPolyline(std::vector<PathPoint> points,bool closed,double distance,double miter,std::vector<PathPoint> &out) {
    if(closed&&points.front()==points.back()) points.pop_back();
    size_t n=points.size();
    if(n<(closed?3u:2u)) return false;
    double side=1;
    if(closed) {
        double area=0;
        for(size_t k=0;k<n;++k) {
            const auto &a=points[k],&b=points[(k+1)%n];
            area+=a[0]*b[1]-a[1]*b[0];
        }
        if(std::abs(area)<=1e-12) return false;
        side=area>0?-1:1;
    }
    auto normal=[&](size_t a,size_t b) {
        double dx=points[b][0]-points[a][0],dy=points[b][1]-points[a][1];
        double length=std::hypot(dx,dy);
        return length>1e-12?PathPoint{{-side*dy/length,side*dx/length}}:PathPoint{{0,0}};
    };
    for(size_t k=0;k<n;++k) {
        PathPoint q=points[k];
        if(!closed&&(k==0||k==n-1)) {
            auto a=k==0?normal(0,1):normal(n-2,n-1);
            q[0]+=distance*a[0]; q[1]+=distance*a[1];
        } else {
            auto a=normal((k+n-1)%n,k),b=normal(k,(k+1)%n);
            double denominator=1+a[0]*b[0]+a[1]*b[1];
            if(denominator<=1e-12) return false;
            double dx=(a[0]+b[0])/denominator,dy=(a[1]+b[1])/denominator;
            if(std::hypot(dx,dy)>miter) {
                PathPoint first{{q[0]+distance*a[0],q[1]+distance*a[1]}};
                if(!coord(first[0])||!coord(first[1])) return false;
                out.push_back(first);
                q[0]+=distance*b[0]; q[1]+=distance*b[1];
            } else { q[0]+=distance*dx; q[1]+=distance*dy; }
        }
        if(!coord(q[0])||!coord(q[1])) return false;
        out.push_back(q);
    }
    return out.size()>=2&&out.size()<=4095;
}
}
namespace {
bool applyoffsetModifier(const std::vector<PathSub> &subs,double distance,double miter,int samples,std::vector<PathSub> &result) {
        if(!coord(distance)||!std::isfinite(miter)||miter<1||miter>1000000||
           samples<2||samples>128||subs.empty()) return false;
        if(distance==0) { result=subs; return true; }
        for(const auto &sub:subs) {
            std::vector<PathPoint> points,out; std::vector<double> lengths;
            if(!sampledPath(sub,static_cast<int>(samples),points,lengths)||
               !offsetPolyline(std::move(points),sub.closed,distance,miter,out)) return false;
            PathSub next; next.x=out[0][0]; next.y=out[0][1]; next.closed=sub.closed;
            for(size_t k=1;k<out.size();++k) polylineSegment(next,out[k]);
            result.push_back(std::move(next));
        }
    return true;
}
}
CK_DLL_MFUN(vector_image_offset_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto index=GET_NEXT_INT(ARGS);
        double distance=GET_NEXT_FLOAT(ARGS),miter=GET_NEXT_FLOAT(ARGS);
        auto samples=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs,result;
        if(pathSubs(p,index,subs)&&applyoffsetModifier(subs,distance,miter,samples,result)) RETURN->v_int=commitPathSubs(p,index,result);
    } catch(...) {}
}
namespace {
bool applyinflateModifier(const std::vector<PathSub> &subs,double amount,int samples,std::vector<PathSub> &result) {
        if(!coord(amount)||samples<2||samples>128||subs.empty()) return false;
        if(amount==0) { result=subs; return true; }
        // Radial deformation about each sampled subpath's bounding-box center.
        for(const auto &sub:subs) {
            std::vector<PathPoint> points; std::vector<double> lengths;
            if(!sampledPath(sub,static_cast<int>(samples),points,lengths)) return false;
            if(sub.closed&&points.front()==points.back()) points.pop_back();
            double minx=points[0][0],maxx=minx,miny=points[0][1],maxy=miny;
            for(const auto &q:points) {
                minx=std::min(minx,q[0]); maxx=std::max(maxx,q[0]);
                miny=std::min(miny,q[1]); maxy=std::max(maxy,q[1]);
            }
            double cx=(minx+maxx)/2,cy=(miny+maxy)/2;
            for(auto &q:points) {
                double dx=q[0]-cx,dy=q[1]-cy,r=std::hypot(dx,dy);
                if(r<=1e-12) continue;
                if(r+amount<=0) return false;
                q[0]=cx+dx*(r+amount)/r; q[1]=cy+dy*(r+amount)/r;
                if(!coord(q[0])||!coord(q[1])) return false;
            }
            PathSub next; next.x=points[0][0]; next.y=points[0][1]; next.closed=sub.closed;
            for(size_t k=1;k<points.size();++k) polylineSegment(next,points[k]);
            result.push_back(std::move(next));
        }
    return true;
}
}
CK_DLL_MFUN(vector_image_inflate_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto index=GET_NEXT_INT(ARGS);
        double amount=GET_NEXT_FLOAT(ARGS);
        auto samples=GET_NEXT_INT(ARGS);
        std::vector<PathSub> subs,result;
        if(pathSubs(p,index,subs)&&applyinflateModifier(subs,amount,samples,result)) RETURN->v_int=commitPathSubs(p,index,result);
    } catch(...) {}
}

namespace {
bool compatiblePaths(const std::vector<PathSub> &a,const std::vector<PathSub> &b) {
    if(a.size()!=b.size()) return false;
    for(size_t i=0;i<a.size();++i) {
        if(a[i].closed!=b[i].closed||a[i].segments.size()!=b[i].segments.size()) return false;
        for(size_t j=0;j<a[i].segments.size();++j)
            if(a[i].segments[j].cmd!=b[i].segments[j].cmd) return false;
    }
    return true;
}
}
CK_DLL_MFUN(vector_image_paths_compatible) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
        std::vector<PathSub> x,y;
        RETURN->v_int=pathSubs(p,a,x)&&pathSubs(p,b,y)&&compatiblePaths(x,y);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_morph_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto dst=GET_NEXT_INT(ARGS),a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
        double t=GET_NEXT_FLOAT(ARGS);
        std::vector<PathSub> x,y,original;
        if(!std::isfinite(t)||t<0||t>1||!pathSubs(p,dst,original)||
           !pathSubs(p,a,x)||!pathSubs(p,b,y)||!compatiblePaths(x,y)) return;
        auto mix=[t](double u,double v) { return t==0?u:t==1?v:(1-t)*u+t*v; };
        for(size_t i=0;i<x.size();++i) {
            auto &s=x[i]; const auto &r=y[i];
            s.x=mix(s.x,r.x); s.y=mix(s.y,r.y);
            double px=s.x,py=s.y;
            for(size_t j=0;j<s.segments.size();++j) {
                auto &seg=s.segments[j]; const auto &other=r.segments[j];
                seg.startX=px; seg.startY=py;
                int n=segmentArity(seg.cmd);
                for(int k=0;k<n;++k) seg.v[k]=mix(seg.v[k],other.v[k]);
                px=seg.v[n-2]; py=seg.v[n-1];
            }
        }
        RETURN->v_int=commitPathSubs(p,dst,x);
    } catch(...) {}
}

namespace {
bool eraseShapeAttribute(std::string &s,const std::string &key) {
    auto prefix=" "+key+"=\"";
    auto begin=s.find(prefix);
    if(begin==std::string::npos) return true;
    auto end=s.find('"',begin+prefix.size());
    if(end==std::string::npos) return false;
    s.erase(begin,end+1-begin); return true;
}
}
namespace {
// Paint helpers are implemented below the mask API.
bool validPaint(double v);
bool validAlpha(double v);
std::string paintAttribute(t_CKINT rgb);
bool putAttribute(std::string &s,const std::string &name,const std::string &value);
bool readPaint(const std::string &s,const std::string &name,t_CKINT fallback,double &v);
bool readNumber(const std::string &s,const std::string &name,double fallback,double &v);
}
CK_DLL_MFUN(vector_image_set_path_mask) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),kind=GET_NEXT_INT(ARGS);
        auto raw=GET_NEXT_STRING_SAFE(ARGS);
        auto rgb=GET_NEXT_INT(ARGS); double alpha=GET_NEXT_FLOAT(ARGS);
        auto *s=shapeAt(p,i); std::string d;
        if(!s||shapeTag(*s)=="g"||shapeTag(*s)=="use"||kind<0||kind>2||rgb<0||!validPaint(rgb)||
           !validAlpha(alpha)||!canonicalPath(raw,d)||p->masks.size()>=256) return;
        std::string id="ckm"+std::to_string(p->masks.size());
        auto o=svgStream();
        if(kind==0) {
            o<<"<clipPath id=\""<<id<<"\" clipPathUnits=\"userSpaceOnUse\"><path d=\""<<d<<"\"/></clipPath>";
        } else {
            // White with input alpha is equivalent to an alpha mask under luminance compositing.
            auto paint=kind==1?"#ffffff":paintAttribute(rgb);
            o<<"<mask id=\""<<id<<"\" maskUnits=\"objectBoundingBox\" maskContentUnits=\"userSpaceOnUse\""
             <<" x=\"-0.1\" y=\"-0.1\" width=\"1.2\" height=\"1.2\">"
             <<"<path d=\""<<d<<"\" fill=\""<<paint<<"\" fill-opacity=\""<<alpha<<"\"/></mask>";
        }
        auto next=p->shapes; auto masks=p->masks;
        if(!eraseShapeAttribute(next[i],"clip-path")||!eraseShapeAttribute(next[i],"mask")||
           !eraseShapeAttribute(next[i],"data-ck-mask-alpha")||!eraseShapeAttribute(next[i],"data-ck-mask-luminance")||
           !eraseShapeAttribute(next[i],"data-ck-mask-morph-path")||!eraseShapeAttribute(next[i],"data-ck-mask-morph-curve")||
           !putAttribute(next[i],kind==0?"clip-path":"mask","url(#"+id+")")) return;
        masks.push_back(o.str());
        RETURN->v_int=p->replaceDocument(p->canvasW,p->canvasH,std::move(next),p->gradients,std::move(masks));
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_clear_path_mask) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto *s=shapeAt(p,i);
        if(!s||shapeTag(*s)=="g") return;
        auto next=p->shapes;
        if(!eraseShapeAttribute(next[i],"clip-path")||!eraseShapeAttribute(next[i],"mask")||
           !eraseShapeAttribute(next[i],"data-ck-mask-alpha")||!eraseShapeAttribute(next[i],"data-ck-mask-luminance")||
           !eraseShapeAttribute(next[i],"data-ck-mask-morph-path")||!eraseShapeAttribute(next[i],"data-ck-mask-morph-curve")) return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_has_path_mask) {
    RETURN->v_int=0;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS)); std::string value;
        if(s&&shapeTag(*s)!="g") RETURN->v_int=shapeAttribute(*s,"clip-path",value)||shapeAttribute(*s,"mask",value);
    } catch(...) {}
}

namespace {
bool maskResource(VectorImageState *p,t_CKINT index,size_t &resource,bool &clip) {
    auto *s=shapeAt(p,index); std::string value;
    if(!s||shapeTag(*s)=="g") return false;
    clip=shapeAttribute(*s,"clip-path",value);
    if(!clip&&!shapeAttribute(*s,"mask",value)) return false;
    for(resource=0;resource<p->masks.size();++resource)
        if(value=="url(#ckm"+std::to_string(resource)+")") return true;
    return false;
}
}
CK_DLL_MFUN(vector_image_invert_path_mask) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto index=GET_NEXT_INT(ARGS);
        size_t resource; bool clip;
        if(!maskResource(p,index,resource,clip)||p->masks.size()>=256) return;
        const auto &old=p->masks[resource];
        auto start=old.find("<path "),end=old.find("/>",start);
        if(start==std::string::npos||end==std::string::npos) return;
        // Only ordinary generated masks are accepted; inversion is one-shot.
        if(old.find("<rect ")!=std::string::npos) return;
        auto path=old.substr(start,end+2-start); std::string d,canonical;
        if(!shapeAttribute(path,"d",d)||!canonicalPath(d,canonical)) return;
        double rgb=16777215,alpha=1;
        if(!clip&&(!readPaint(path,"fill",16777215,rgb)||!validPaint(rgb)||rgb<0||
                   !readNumber(path,"fill-opacity",1,alpha)||!validAlpha(alpha))) return;
        // Use the same SVG luminance coefficients as a conventional luminance mask.
        auto color=static_cast<unsigned>(rgb);
        double luminance=(0.2126*((color>>16)&255)+0.7152*((color>>8)&255)+0.0722*(color&255))/255.0;
        std::string id="ckm"+std::to_string(p->masks.size());
        auto o=svgStream();
        o<<"<mask id=\""<<id<<"\" maskUnits=\"objectBoundingBox\" maskContentUnits=\"userSpaceOnUse\""
         <<" x=\"-0.1\" y=\"-0.1\" width=\"1.2\" height=\"1.2\">"
         <<"<rect x=\"-1000000\" y=\"-1000000\" width=\"2000000\" height=\"2000000\" fill=\"#ffffff\"/>"
         <<"<path d=\""<<canonical<<"\" fill=\"#000000\" fill-opacity=\""<<alpha*luminance<<"\"/></mask>";
        auto next=p->shapes; auto masks=p->masks;
        if(!eraseShapeAttribute(next[index],"clip-path")||!eraseShapeAttribute(next[index],"mask")||
           !eraseShapeAttribute(next[index],"data-ck-mask-alpha")||!eraseShapeAttribute(next[index],"data-ck-mask-luminance")||
           !putAttribute(next[index],"mask","url(#"+id+")")) return;
        masks.push_back(o.str());
        RETURN->v_int=p->replaceDocument(p->canvasW,p->canvasH,std::move(next),p->gradients,std::move(masks));
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_mask_count) {
    auto *p=vectorState(SELF,API);
    RETURN->v_int=p&&p->canvasW?static_cast<t_CKINT>(p->masks.size()):-1;
}
CK_DLL_MFUN(vector_image_compact_masks) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);
        if(p&&std::any_of(p->compositions.begin(),p->compositions.end(),hasLockedLayer)) return;
        if(p&&std::any_of(p->shapes.begin(),p->shapes.end(),hasLockedLayer)) return;
        if(!p||!p->canvasW) return;
        auto next=p->shapes; auto comps=p->compositions; std::vector<std::string> masks;
        for(size_t i=0;i<p->masks.size();++i) {
            auto old="ckm"+std::to_string(i),reference="url(#"+old+")";
            bool used=false;
            for(const auto &item:next) if(item.find(reference)!=std::string::npos) { used=true; break; }
            if(!used) for(const auto &item:comps) if(item.find(reference)!=std::string::npos) { used=true; break; }
            if(!used) continue;
            auto id="ckm"+std::to_string(masks.size()),replacement="url(#"+id+")";
            auto def=p->masks[i];
            if(!replaceAttribute(def,"id",id)) return;
            masks.push_back(std::move(def));
            if(id!=old) for(auto *items:{&next,&comps}) for(auto &item:*items) {
                size_t pos=0;
                while((pos=item.find(reference,pos))!=std::string::npos) {
                    item.replace(pos,reference.size(),replacement); pos+=replacement.size();
                }
            }
        }
        auto removed=p->masks.size()-masks.size();
        if(p->replaceDocument(p->canvasW,p->canvasH,std::move(next),p->gradients,std::move(masks),&comps))
            RETURN->v_int=static_cast<t_CKINT>(removed);
    } catch(...) {}
}

CK_DLL_MFUN(vector_image_reverse_path) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);
        auto *s=shapeAt(p,i);std::string raw,d;
        if(!s||shapeTag(*s)!="path"||!shapeAttribute(*s,"d",raw)||!reversePath(raw,d))return;
        auto next=p->shapes;
        if(!erasePrimitive(next[i])||!eraseNodeModes(next[i])||!replaceAttribute(next[i],"d",d))return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
// Append a second canonical path as distinct subpaths in the first shape.
// Both shapes must have identical non-geometry attributes (including transform).
// This is a compound path operation, not a boolean union.
CK_DLL_MFUN(vector_image_join_paths) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
        auto *s=shapeAt(p,a);auto *t=shapeAt(p,b);
        if(!s||!t||a==b||shapeTag(*s)!="path"||shapeTag(*t)!="path")return;
        std::string da,db,ca,cb,d,sa=*s,sb=*t;
        if(!shapeAttribute(*s,"d",da)||!shapeAttribute(*t,"d",db)||
           !canonicalPath(da,ca)||!canonicalPath(db,cb)||
           !replaceAttribute(sa,"d","")||!replaceAttribute(sb,"d","")||sa!=sb||
           !canonicalPath(ca+" "+cb,d))return;
        auto next=p->shapes;
        if(!erasePrimitive(next[a])||!eraseNodeModes(next[a])||!replaceAttribute(next[a],"d",d))return;
        next.erase(next.begin()+b);
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}

CK_DLL_MFUN(vector_image_shape_type) {
    std::string tag;
    try { if(auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS))) tag=shapeTag(*s); } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,tag.c_str(),FALSE);
}
CK_DLL_MFUN(vector_image_geometry_size) {
    RETURN->v_int=-1;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        std::vector<double> values;
        if(s&&parseGeometry(*s,values)) RETURN->v_int=static_cast<t_CKINT>(values.size());
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_get_geometry) {
    RETURN->v_int=0;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<double> values;
        if(!s||!a||!parseGeometry(*s,values)||API->object->array_float_size(a)!=static_cast<t_CKINT>(values.size())) return;
        for(size_t i=0;i<values.size();++i) API->object->array_float_set_idx(a,i,values[i]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_geometry) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *s=shapeAt(p,i);
        if(!s||!a) return;
        auto n=API->object->array_float_size(a);
        if(n<3||n>8192) return;
        std::vector<double> values;
        for(t_CKINT k=0;k<n;++k) {
            double v=API->object->array_float_get_idx(a,k);
            if(!coord(v)) return;
            values.push_back(v);
        }
        auto next=p->shapes;
        if(erasePrimitive(next[i])&&updateGeometry(next[i],values)) RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}
namespace {
using ShapeMatrix=std::array<double,6>;
bool readLocalTransform(const std::string &s,ShapeMatrix &m) {
    m={{1,0,0,1,0,0}};
    std::string value;
    if(!shapeAttribute(s,"transform",value)) return true;
    if(value.size()<8||value.substr(0,7)!="matrix("||value.back()!=')') return false;
    std::istringstream in(value.substr(7,value.size()-8));
    in.imbue(std::locale::classic());
    for(auto &v:m) if(!(in>>v)||!std::isfinite(v)) return false;
    in>>std::ws;
    return in.eof();
}
bool readTransform(const std::string &s,ShapeMatrix &m) {
    return shapeTag(s)!="g"&&readLocalTransform(s,m);
}
bool validTransform(const ShapeMatrix &m) {
    for(double v:m) if(!coord(v)) return false;
    double det=m[0]*m[3]-m[1]*m[2];
    return std::isfinite(det)&&std::abs(det)>=1e-12;
}
ShapeMatrix multiplyTransform(const ShapeMatrix &a,const ShapeMatrix &b) {
    return {{a[0]*b[0]+a[2]*b[1],a[1]*b[0]+a[3]*b[1],
        a[0]*b[2]+a[2]*b[3],a[1]*b[2]+a[3]*b[3],
        a[0]*b[4]+a[2]*b[5]+a[4],a[1]*b[4]+a[3]*b[5]+a[5]}};
}
bool writeLocalTransform(std::string &s,const ShapeMatrix &m) {
    if(!validTransform(m)) return false;
    auto o=svgStream(); o<<"matrix(";
    for(size_t k=0;k<m.size();++k) { if(k) o<<' '; o<<m[k]; }
    o<<')';
    std::string previous;
    if(shapeAttribute(s,"transform",previous)) return replaceAttribute(s,"transform",o.str());
    auto end=s.find('>');
    if(end==std::string::npos)return false;
    if(end&&s[end-1]=='/')--end;
    s.insert(end," transform=\""+o.str()+"\"");
    return true;
}
bool writeTransform(std::string &s,const ShapeMatrix &m) {
    return shapeTag(s)!="g"&&writeLocalTransform(s,m);
}
bool setTransform(VectorImageState *p,t_CKINT index,const ShapeMatrix &m) {
    if(!shapeAt(p,index)||!validTransform(m)) return false;
    auto next=p->shapes;
    return writeTransform(next[index],m)&&p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
}
// Compose in SVG canvas coordinates: new operation times the existing matrix.
bool composeTransform(VectorImageState *p,t_CKINT index,const ShapeMatrix &op) {
    auto *s=shapeAt(p,index);
    ShapeMatrix m;
    if(!s||!validTransform(op)||!readTransform(*s,m)) return false;
    ShapeMatrix next{{op[0]*m[0]+op[2]*m[1],op[1]*m[0]+op[3]*m[1],
        op[0]*m[2]+op[2]*m[3],op[1]*m[2]+op[3]*m[3],
        op[0]*m[4]+op[2]*m[5]+op[4],op[1]*m[4]+op[3]*m[5]+op[5]}};
    return setTransform(p,index,next);
}
}
CK_DLL_MFUN(vector_image_fps) {
    auto *p=vectorState(SELF,API); RETURN->v_float=p&&p->handle?p->fps:-1;
}
CK_DLL_MFUN(vector_image_duration) {
    auto *p=vectorState(SELF,API); RETURN->v_float=p&&p->handle?p->duration:-1;
}
CK_DLL_MFUN(vector_image_set_timing) {
    RETURN->v_int=0;
    auto *p=vectorState(SELF,API);
    double fps=GET_NEXT_FLOAT(ARGS),seconds=GET_NEXT_FLOAT(ARGS);
    if(!p||!p->handle||!std::isfinite(fps)||!std::isfinite(seconds)||
       fps<0.001||fps>1000||seconds<0||seconds>86400) return;
    p->fps=fps; p->duration=seconds; RETURN->v_int=1;
}
CK_DLL_MFUN(vector_image_title) {
    auto *p=vectorState(SELF,API);
    RETURN->v_string=API->object->create_string(VM,p&&p->handle?p->title.c_str():"",FALSE);
}
CK_DLL_MFUN(vector_image_description) {
    auto *p=vectorState(SELF,API);
    RETURN->v_string=API->object->create_string(VM,p&&p->handle?p->description.c_str():"",FALSE);
}
CK_DLL_MFUN(vector_image_set_metadata) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto title=GET_NEXT_STRING_SAFE(ARGS),desc=GET_NEXT_STRING_SAFE(ARGS);
        if(!p||!p->handle||title.size()>4096||desc.size()>65536||
           !g_utf8_validate(title.c_str(),static_cast<gssize>(title.size()),nullptr)||
           !g_utf8_validate(desc.c_str(),static_cast<gssize>(desc.size()),nullptr)) return;
        p->title.swap(title); p->description.swap(desc); RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(vector_image_width) {
    auto *p=vectorState(SELF,API); RETURN->v_int=p&&p->canvasW?p->canvasW:-1;
}
CK_DLL_MFUN(vector_image_height) {
    auto *p=vectorState(SELF,API); RETURN->v_int=p&&p->canvasH?p->canvasH:-1;
}
CK_DLL_MFUN(vector_image_resize_canvas) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        if(p&&p->canvasW&&w>=1&&w<=4096&&h>=1&&h<=4096)
            RETURN->v_int=p->replaceShapes(w,h,p->shapes);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_copy_from) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto *obj=GET_NEXT_OBJECT(ARGS);
        auto *src=obj?vectorState(obj,API):nullptr;
        if(!p||!src||!src->handle) return;
        if(p==src) { RETURN->v_int=1; return; }
        VectorImageState next;
        if(!next.setSvg(src->markup)) return;
        next.shapes=src->shapes; next.gradients=src->gradients; next.masks=src->masks; next.compositions=src->compositions;
        next.canvasW=src->canvasW; next.canvasH=src->canvasH;
        next.controls=src->controls;
        next.fps=src->fps; next.duration=src->duration;
        next.title=src->title; next.description=src->description;
        *p=std::move(next);
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
bool groupChildren(const std::string &s,std::vector<std::string> &out);
bool transformSubtree(std::string &s,const ShapeMatrix &op) {
    if(hasLockedLayer(s)) return false;
    if(shapeTag(s)=="g") {
        std::string local;
        if(shapeAttribute(s,"transform",local)) {
            ShapeMatrix m;
            return readLocalTransform(s,m)&&writeLocalTransform(s,multiplyTransform(op,m));
        }
        std::vector<std::string> children;
        if(!groupChildren(s,children)) return false;
        std::string next=s.substr(0,s.find('>')+1);
        for(auto &child:children) {
            if(!transformSubtree(child,op)) return false;
            next+=child;
        }
        s=next+"</g>"; return true;
    }
    ShapeMatrix m;
    if(!readTransform(s,m)) return false;
    ShapeMatrix next{{op[0]*m[0]+op[2]*m[1],op[1]*m[0]+op[3]*m[1],
        op[0]*m[2]+op[2]*m[3],op[1]*m[2]+op[3]*m[3],
        op[0]*m[4]+op[2]*m[5]+op[4],op[1]*m[4]+op[3]*m[5]+op[5]}};
    return writeTransform(s,next);
}
}
CK_DLL_MFUN(vector_image_resize_content) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        if(!p||!p->canvasW||w<1||w>4096||h<1||h>4096) return;
        const double sx=double(w)/p->canvasW,sy=double(h)/p->canvasH;
        auto next=p->shapes;
        ShapeMatrix op{{sx,0,0,sy,0,0}};
        for(auto &s:next) if(!transformSubtree(s,op)) return;
        RETURN->v_int=p->replaceShapes(w,h,std::move(next));
    } catch(...) {}
}

CK_DLL_MFUN(vector_image_get_transform) {
    RETURN->v_int=0;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        ShapeMatrix m;
        if(!s||!out||API->object->array_float_size(out)!=6||!readTransform(*s,m)) return;
        for(size_t k=0;k<6;++k) API->object->array_float_set_idx(out,k,m[k]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_transform) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto in=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!in||API->object->array_float_size(in)!=6) return;
        ShapeMatrix m;
        for(size_t k=0;k<6;++k) m[k]=API->object->array_float_get_idx(in,k);
        RETURN->v_int=setTransform(p,i,m);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_reset_transform) {
    RETURN->v_int=0;
    try { auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        RETURN->v_int=setTransform(p,i,{{1,0,0,1,0,0}});
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_translate_shape) {
    RETURN->v_int=0;
    try { auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
        RETURN->v_int=composeTransform(p,i,{{1,0,0,1,x,y}});
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_rotate_shape) {
    RETURN->v_int=0;
    try { auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        double angle=GET_NEXT_FLOAT(ARGS),x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
        if(!std::isfinite(angle)||std::abs(angle)>1e9||!coord(x)||!coord(y)) return;
        double rad=std::remainder(angle,360.0)*3.14159265358979323846/180.0;
        double c=std::cos(rad),s=std::sin(rad);
        RETURN->v_int=composeTransform(p,i,{{c,s,-s,c,x-c*x+s*y,y-s*x-c*y}});
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_scale_shape) {
    RETURN->v_int=0;
    try { auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        double sx=GET_NEXT_FLOAT(ARGS),sy=GET_NEXT_FLOAT(ARGS),x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
        if(!std::isfinite(sx)||!std::isfinite(sy)||std::abs(sx)<0.001||std::abs(sy)<0.001||
            std::abs(sx)>64||std::abs(sy)>64||!coord(x)||!coord(y)) return;
        RETURN->v_int=composeTransform(p,i,{{sx,0,0,sy,x-sx*x,y-sy*y}});
    } catch(...) {}
}
namespace {
bool putAttribute(std::string &s,const std::string &name,const std::string &value) {
    std::string old;
    if(shapeAttribute(s,name,old)) return replaceAttribute(s,name,value);
    if(s.size()<2||s.substr(s.size()-2)!="/>") return false;
    s.insert(s.size()-2," "+name+"=\""+value+"\"");
    return true;
}
std::string numberAttribute(double v) { auto o=svgStream(); o<<v; return o.str(); }
std::string paintAttribute(t_CKINT rgb) {
    if(rgb==-1) return "none";
    auto o=svgStream(); o<<'#'<<std::hex<<std::setw(6)<<std::setfill('0')<<rgb; return o.str();
}
bool readNumber(const std::string &s,const std::string &name,double fallback,double &v) {
    std::string value;
    if(!shapeAttribute(s,name,value)) { v=fallback; return true; }
    std::istringstream in(value); in.imbue(std::locale::classic());
    if(!(in>>v)||!std::isfinite(v)) return false;
    in>>std::ws; return in.eof();
}
bool readPaint(const std::string &s,const std::string &name,t_CKINT fallback,double &v) {
    std::string value;
    if(!shapeAttribute(s,name,value)) { v=fallback; return true; }
    if(value=="none") { v=-1; return true; }
    if(value.size()>9&&value.compare(0,8,"url(#ckg")==0&&value.back()==')'&&
       value.substr(8,value.size()-9).find_first_not_of("0123456789")==std::string::npos) { v=-2; return true; }
    if(value.size()!=7||value[0]!='#') return false;
    unsigned rgb=0;
    for(size_t k=1;k<7;++k) {
        char ch=value[k];
        unsigned n=ch>='0'&&ch<='9'?ch-'0':ch>='a'&&ch<='f'?ch-'a'+10:16;
        if(n>15) return false;
        rgb=rgb*16+n;
    }
    v=rgb; return true;
}
using ShapePaint=std::array<double,6>;
bool readStyle(const std::string &s,ShapePaint &v) {
    if(shapeTag(s)=="g"||shapeTag(s)=="use") return false;
    return readPaint(s,"fill",shapeTag(s)=="line"?-1:0,v[0])&&
        readNumber(s,"fill-opacity",1,v[1])&&readPaint(s,"stroke",-1,v[2])&&
        readNumber(s,"stroke-opacity",1,v[3])&&readNumber(s,"stroke-width",1,v[4])&&
        readNumber(s,"opacity",1,v[5]);
}
bool validPaint(double v) { return std::isfinite(v)&&v>=-1&&v<=0xffffff&&std::floor(v)==v; }
bool validAlpha(double v) { return std::isfinite(v)&&v>=0&&v<=1; }
bool setStyle(VectorImageState *p,t_CKINT i,const ShapePaint &v) {
    auto *old=shapeAt(p,i); ShapePaint previous;
    if(!old||!readStyle(*old,previous)||
       !(validPaint(v[0])||(v[0]==-2&&previous[0]==-2))||
       !(validPaint(v[2])||(v[2]==-2&&previous[2]==-2))||
       !validAlpha(v[1])||!validAlpha(v[3])||!validAlpha(v[5])||
       !coord(v[4])||v[4]<=0) return false;
    auto next=p->shapes; auto &s=next[i];
    if(shapeTag(s)=="g"||(shapeTag(s)=="line"&&v[0]!=-1)) return false;
    if((v[0]!=-2&&!putAttribute(s,"fill",paintAttribute(static_cast<t_CKINT>(v[0]))))||
       !putAttribute(s,"fill-opacity",numberAttribute(v[1]))||
       (v[2]!=-2&&!putAttribute(s,"stroke",paintAttribute(static_cast<t_CKINT>(v[2]))))||
       !putAttribute(s,"stroke-opacity",numberAttribute(v[3]))||
       !putAttribute(s,"stroke-width",numberAttribute(v[4]))||
       !putAttribute(s,"opacity",numberAttribute(v[5]))) return false;
    return p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
}
}
namespace {
const char *const fillRules[]={"nonzero","evenodd"};
const char *const lineCaps[]={"butt","round","square"};
const char *const lineJoins[]={"miter","round","bevel"};
int enumAttribute(const std::string &s,const char *key,const char *const *values,int n) {
    std::string value;
    if(!shapeAttribute(s,key,value)) return 0;
    for(int k=0;k<n;++k) if(value==values[k]) return k;
    return -1;
}
bool readAdvancedPaint(const std::string &s,std::array<double,4> &v) {
    if(shapeTag(s)=="g"||shapeTag(s)=="use") return false;
    v[0]=enumAttribute(s,"fill-rule",fillRules,2);
    v[1]=enumAttribute(s,"stroke-linecap",lineCaps,3);
    v[2]=enumAttribute(s,"stroke-linejoin",lineJoins,3);
    return v[0]>=0&&v[1]>=0&&v[2]>=0&&readNumber(s,"stroke-miterlimit",4,v[3])&&v[3]>=1&&v[3]<=1000000;
}
}
CK_DLL_MFUN(vector_image_gradient) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),target=GET_NEXT_INT(ARGS),kind=GET_NEXT_INT(ARGS);
        auto geometry=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto stops=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *s=shapeAt(p,i);
        if(!s||shapeTag(*s)=="g"||shapeTag(*s)=="use"||(target==0&&shapeTag(*s)=="line")||
           target<0||target>1||kind<0||kind>1||!geometry||!stops||p->gradients.size()>=256) return;
        int n=kind==0?4:3;
        if(API->object->array_float_size(geometry)!=n) return;
        double g[4]={};
        for(int k=0;k<n;++k) {
            g[k]=API->object->array_float_get_idx(geometry,k);
            if(!std::isfinite(g[k])||g[k]<0||g[k]>1) return;
        }
        if((kind==0&&g[0]==g[2]&&g[1]==g[3])||(kind==1&&g[2]<=0)) return;
        auto count=API->object->array_float_size(stops);
        if(count<6||count>768||count%3) return;
        std::string id="ckg"+std::to_string(p->gradients.size());
        auto o=svgStream();
        if(kind==0) o<<"<linearGradient id=\""<<id<<"\" x1=\""<<g[0]<<"\" y1=\""<<g[1]<<"\" x2=\""<<g[2]<<"\" y2=\""<<g[3]<<"\">";
        else o<<"<radialGradient id=\""<<id<<"\" cx=\""<<g[0]<<"\" cy=\""<<g[1]<<"\" r=\""<<g[2]<<"\">";
        double previous=-1;
        for(t_CKINT k=0;k<count;k+=3) {
            double offset=API->object->array_float_get_idx(stops,k),
                rgb=API->object->array_float_get_idx(stops,k+1),
                alpha=API->object->array_float_get_idx(stops,k+2);
            if(!validAlpha(offset)||offset<previous||!validPaint(rgb)||rgb<0||!validAlpha(alpha)) return;
            previous=offset;
            o<<"<stop offset=\""<<offset<<"\" stop-color=\""<<paintAttribute(static_cast<t_CKINT>(rgb))
             <<"\" stop-opacity=\""<<alpha<<"\"/>";
        }
        o<<(kind==0?"</linearGradient>":"</radialGradient>");
        auto defs=p->gradients; defs.push_back(o.str()); auto next=p->shapes;
        if(!putAttribute(next[i],target==0?"fill":"stroke","url(#"+id+")")) return;
        RETURN->v_int=p->replaceDocument(p->canvasW,p->canvasH,std::move(next),std::move(defs),p->masks);
    } catch(...) {}
}

namespace {
struct GradientData {
    int kind=0;
    std::vector<double> geometry,stops,focus;
};
bool readGradientDefinition(const std::string &def,GradientData &out) {
    out.kind=def.compare(0,15,"<linearGradient")==0?0:1;
    std::vector<std::string> keys=out.kind==0?std::vector<std::string>{"x1","y1","x2","y2"}:
        std::vector<std::string>{"cx","cy","r"};
    for(const auto &key:keys) {
        double v;
        if(!readNumber(def,key,-1,v)||!validAlpha(v)) return false;
        out.geometry.push_back(v);
    }
    if(out.kind==1) {
        std::string fx,fy;bool x=shapeAttribute(def,"fx",fx),y=shapeAttribute(def,"fy",fy);
        if(x!=y)return false;
        if(x) {
            double a,b;
            if(!readNumber(def,"fx",-1,a)||!readNumber(def,"fy",-1,b)||!validAlpha(a)||!validAlpha(b))return false;
            out.focus={a,b};
        }
    }
    size_t pos=0;
    while((pos=def.find("<stop ",pos))!=std::string::npos) {
        auto end=def.find("/>",pos);
        if(end==std::string::npos) return false;
        auto stop=def.substr(pos,end+2-pos); double offset,rgb,alpha;
        if(!readNumber(stop,"offset",-1,offset)||!validAlpha(offset)||
           !readPaint(stop,"stop-color",-1,rgb)||!validPaint(rgb)||rgb<0||
           !readNumber(stop,"stop-opacity",-1,alpha)||!validAlpha(alpha)) return false;
        out.stops.insert(out.stops.end(),{offset,rgb,alpha}); pos=end+2;
    }
    return out.stops.size()>=6;
}

bool readGradient(VectorImageState *p,t_CKINT index,t_CKINT target,GradientData &out,size_t &resource) {
    auto *s=shapeAt(p,index);
    if(!s||target<0||target>1||shapeTag(*s)=="g"||shapeTag(*s)=="use") return false;
    std::string value;
    if(!shapeAttribute(*s,target==0?"fill":"stroke",value)) return false;
    for(resource=0;resource<p->gradients.size();++resource)
        if(value=="url(#ckg"+std::to_string(resource)+")") break;
    if(resource==p->gradients.size()) return false;
    return readGradientDefinition(p->gradients[resource],out);
}

bool writeGradient(VectorImageState *p,t_CKINT index,t_CKINT target,size_t resource,const GradientData &d) {
    auto next=p->shapes; auto defs=p->gradients;
    std::string id="ckg"+std::to_string(resource),reference="url(#"+id+")";
    size_t uses=0;
    for(const auto *items:{&next,&p->compositions}) for(const auto &item:*items) {
        size_t pos=0;
        while((pos=item.find(reference,pos))!=std::string::npos) { ++uses; pos+=reference.size(); }
    }
    // Copy on write only when shared; repeated edits of a unique resource do not grow the table.
    if(uses>1) {
        if(defs.size()>=256) return false;
        resource=defs.size(); id="ckg"+std::to_string(resource); defs.emplace_back();
    }
    auto o=svgStream(); const auto &g=d.geometry;
    if(d.kind==0) o<<"<linearGradient id=\""<<id<<"\" x1=\""<<g[0]<<"\" y1=\""<<g[1]<<"\" x2=\""<<g[2]<<"\" y2=\""<<g[3]<<"\">";
    else {
        o<<"<radialGradient id=\""<<id<<"\" cx=\""<<g[0]<<"\" cy=\""<<g[1]<<"\" r=\""<<g[2]<<"\"";
        if(!d.focus.empty())o<<" fx=\""<<d.focus[0]<<"\" fy=\""<<d.focus[1]<<"\"";
        o<<">";
    }
    for(size_t k=0;k<d.stops.size();k+=3)
        o<<"<stop offset=\""<<d.stops[k]<<"\" stop-color=\""<<paintAttribute(static_cast<t_CKINT>(d.stops[k+1]))
         <<"\" stop-opacity=\""<<d.stops[k+2]<<"\"/>";
    o<<(d.kind==0?"</linearGradient>":"</radialGradient>");
    defs[resource]=o.str();
    if(!putAttribute(next[index],target==0?"fill":"stroke","url(#"+id+")")) return false;
    return p->replaceDocument(p->canvasW,p->canvasH,std::move(next),std::move(defs),p->masks);
}
}
CK_DLL_MFUN(vector_image_gradient_kind) {
    RETURN->v_int=-1;
    try { auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),t=GET_NEXT_INT(ARGS);
        GradientData d; size_t r; if(readGradient(p,i,t,d,r)) RETURN->v_int=d.kind;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_gradient_stop_count) {
    RETURN->v_int=-1;
    try { auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),t=GET_NEXT_INT(ARGS);
        GradientData d; size_t r; if(readGradient(p,i,t,d,r)) RETURN->v_int=static_cast<t_CKINT>(d.stops.size()/3);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_get_gradient_data) {
    RETURN->v_int=0;
    try { auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),t=GET_NEXT_INT(ARGS),part=GET_NEXT_INT(ARGS);
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        GradientData d; size_t r;
        if(!out||(part!=0&&part!=1)||!readGradient(p,i,t,d,r)) return;
        const auto &v=part==0?d.geometry:d.stops;
        if(API->object->array_float_size(out)!=static_cast<t_CKINT>(v.size())) return;
        for(size_t k=0;k<v.size();++k) API->object->array_float_set_idx(out,k,v[k]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_gradient_stop) {
    RETURN->v_int=0;
    try { auto *p=vectorState(SELF,API);
        if(p&&std::any_of(p->shapes.begin(),p->shapes.end(),hasLockedLayer)) return; auto i=GET_NEXT_INT(ARGS),t=GET_NEXT_INT(ARGS),stop=GET_NEXT_INT(ARGS);
        double offset=GET_NEXT_FLOAT(ARGS); auto rgb=GET_NEXT_INT(ARGS); double alpha=GET_NEXT_FLOAT(ARGS);
        GradientData d; size_t r;
        if(!validAlpha(offset)||rgb<0||!validPaint(rgb)||!validAlpha(alpha)||!readGradient(p,i,t,d,r)||
           stop<0||static_cast<size_t>(stop)>=d.stops.size()/3) return;
        size_t k=static_cast<size_t>(stop)*3;
        if((k&&offset<d.stops[k-3])||(k+3<d.stops.size()&&offset>d.stops[k+3])) return;
        d.stops[k]=offset; d.stops[k+1]=rgb; d.stops[k+2]=alpha;
        RETURN->v_int=writeGradient(p,i,t,r,d);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_get_gradient_focus) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS),target=GET_NEXT_INT(ARGS);
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        GradientData d;size_t resource;
        if(!out||API->object->array_float_size(out)!=2||!readGradient(p,i,target,d,resource)||d.kind!=1)return;
        for(size_t k=0;k<2;++k)API->object->array_float_set_idx(out,k,d.focus.empty()?d.geometry[k]:d.focus[k]);
        RETURN->v_int=1;
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_set_gradient_focus) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS),target=GET_NEXT_INT(ARGS);
        auto in=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        GradientData d;size_t resource;
        if(!p||std::any_of(p->shapes.begin(),p->shapes.end(),hasLockedLayer)||!in||
           !readGradient(p,i,target,d,resource)||d.kind!=1)return;
        auto n=API->object->array_float_size(in);
        if(n==0)d.focus.clear();
        else if(n==2) {
            double x=API->object->array_float_get_idx(in,0),y=API->object->array_float_get_idx(in,1);
            if(!validAlpha(x)||!validAlpha(y))return;
            d.focus={x,y};
        } else return;
        RETURN->v_int=writeGradient(p,i,target,resource,d);
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_set_gradient_geometry) {
    RETURN->v_int=0;
    try { auto *p=vectorState(SELF,API);
        if(p&&std::any_of(p->shapes.begin(),p->shapes.end(),hasLockedLayer)) return; auto i=GET_NEXT_INT(ARGS),t=GET_NEXT_INT(ARGS);
        auto in=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        GradientData d; size_t r;
        if(!in||!readGradient(p,i,t,d,r)||API->object->array_float_size(in)!=static_cast<t_CKINT>(d.geometry.size())) return;
        for(size_t k=0;k<d.geometry.size();++k) {
            double v=API->object->array_float_get_idx(in,k);
            if(!validAlpha(v)) return; d.geometry[k]=v;
        }
        const auto &g=d.geometry;
        if((d.kind==0&&g[0]==g[2]&&g[1]==g[3])||(d.kind==1&&g[2]<=0)) return;
        RETURN->v_int=writeGradient(p,i,t,r,d);
    } catch(...) {}
}

namespace {
// A solid shared paint is an SVG gradient with two identical stops.
// It travels through existing resource serialization without a parallel table.
std::string solidResource(size_t id,t_CKINT rgb,double alpha) {
    auto o=svgStream();
    o<<"<linearGradient id=\"ckg"<<id<<"\" x1=\"0\" y1=\"0\" x2=\"1\" y2=\"0\">";
    for(int i=0;i<2;++i)o<<"<stop offset=\""<<i<<"\" stop-color=\""<<paintAttribute(rgb)<<"\" stop-opacity=\""<<alpha<<"\"/>";
    o<<"</linearGradient>";return o.str();
}
bool sharedSolid(const std::string &def,t_CKINT &rgb,double &alpha) {
    if(def.compare(0,15,"<linearGradient")!=0)return false;
    size_t pos=0;double prevRGB=-1,prevAlpha=-1;int n=0;
    while((pos=def.find("<stop ",pos))!=std::string::npos) {
        auto end=def.find("/>",pos);if(end==std::string::npos)return false;
        double r,a;auto stop=def.substr(pos,end+2-pos);
        if(!readPaint(stop,"stop-color",-1,r)||r<0||!validPaint(r)||!readNumber(stop,"stop-opacity",-1,a)||!validAlpha(a))return false;
        if(n&&(r!=prevRGB||a!=prevAlpha))return false;
        prevRGB=r;prevAlpha=a;++n;pos=end+2;
    }
    if(n!=2)return false;
    rgb=static_cast<t_CKINT>(prevRGB);alpha=prevAlpha;return true;
}
bool resourceTarget(VectorImageState *p,t_CKINT index,t_CKINT target) {
    auto *s=shapeAt(p,index);
    if(!s||target<0||target>1||hasLockedLayer(*s))return false;
    auto tag=shapeTag(*s);
    return tag!="g"&&tag!="use"&&tag!="image"&&!(target==0&&tag=="line");
}
bool sharedUnlocked(const VectorImageState *p) {
    return p&&p->canvasW&&!std::any_of(p->shapes.begin(),p->shapes.end(),hasLockedLayer)&&
        !std::any_of(p->compositions.begin(),p->compositions.end(),hasLockedLayer);
}
}
CK_DLL_MFUN(vector_image_create_shared_color) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);auto rgb=GET_NEXT_INT(ARGS);double alpha=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->canvasW||!color(rgb,alpha)||p->gradients.size()>=256)return;
        auto defs=p->gradients;auto id=defs.size();defs.push_back(solidResource(id,rgb,alpha));
        if(p->replaceDocument(p->canvasW,p->canvasH,p->shapes,std::move(defs),p->masks))RETURN->v_int=static_cast<t_CKINT>(id);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_link_paint) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto index=GET_NEXT_INT(ARGS),target=GET_NEXT_INT(ARGS),id=GET_NEXT_INT(ARGS);
        if(!resourceTarget(p,index,target)||id<0||static_cast<size_t>(id)>=p->gradients.size())return;
        auto next=p->shapes;
        if(putAttribute(next[index],target==0?"fill":"stroke","url(#ckg"+std::to_string(id)+")"))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_paint_resource) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);auto index=GET_NEXT_INT(ARGS),target=GET_NEXT_INT(ARGS);
        GradientData d;size_t id;
        if(readGradient(p,index,target,d,id))RETURN->v_int=static_cast<t_CKINT>(id);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_get_shared_color) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto id=GET_NEXT_INT(ARGS);
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        t_CKINT rgb;double alpha;
        if(!p||!p->canvasW||id<0||static_cast<size_t>(id)>=p->gradients.size()||!out||
           API->object->array_float_size(out)!=2||!sharedSolid(p->gradients[id],rgb,alpha))return;
        API->object->array_float_set_idx(out,0,static_cast<double>(rgb));
        API->object->array_float_set_idx(out,1,alpha);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(vector_image_update_shared_color) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto id=GET_NEXT_INT(ARGS),rgb=GET_NEXT_INT(ARGS);double alpha=GET_NEXT_FLOAT(ARGS);
        t_CKINT old;double oldAlpha;
        if(!sharedUnlocked(p)||id<0||static_cast<size_t>(id)>=p->gradients.size()||!color(rgb,alpha)||
            !sharedSolid(p->gradients[id],old,oldAlpha))return;
        auto defs=p->gradients;defs[id]=solidResource(static_cast<size_t>(id),rgb,alpha);
        RETURN->v_int=p->replaceDocument(p->canvasW,p->canvasH,p->shapes,std::move(defs),p->masks);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_unlink_color) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto index=GET_NEXT_INT(ARGS),target=GET_NEXT_INT(ARGS);
        GradientData d;size_t id;t_CKINT rgb;double alpha,local;
        if(!resourceTarget(p,index,target)||!readGradient(p,index,target,d,id)||!sharedSolid(p->gradients[id],rgb,alpha))return;
        auto next=p->shapes;const char *key=target==0?"fill":"stroke",*opacity=target==0?"fill-opacity":"stroke-opacity";
        if(!readNumber(next[index],opacity,1,local)||!validAlpha(local)||
            !putAttribute(next[index],key,paintAttribute(rgb))||!putAttribute(next[index],opacity,numberAttribute(local*alpha)))return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
namespace {
bool collectPaletteNode(const std::string &node,std::vector<t_CKINT> &palette) {
    auto tag=shapeTag(node);
    if(tag=="g") {
        std::vector<std::string> children;
        if(!groupChildren(node,children))return false;
        for(const auto &child:children)if(!collectPaletteNode(child,palette))return false;
        return true;
    }
    if(tag=="image"||tag=="use")return true;
    ShapePaint paint;
    if(!readStyle(node,paint))return false;
    for(int k:{0,2})if(paint[k]>=0&&validPaint(paint[k]))palette.push_back(static_cast<t_CKINT>(paint[k]));
    return true;
}
bool documentPalette(const VectorImageState *p,std::vector<t_CKINT> &palette) {
    if(!p||!p->canvasW)return false;
    for(const auto *items:{&p->shapes,&p->compositions})
        for(const auto &node:*items)if(!collectPaletteNode(node,palette))return false;
    for(const auto &def:p->gradients) {
        size_t pos=0;
        while((pos=def.find("<stop ",pos))!=std::string::npos) {
            auto end=def.find("/>",pos);double rgb;
            if(end==std::string::npos||!readPaint(def.substr(pos,end+2-pos),"stop-color",-1,rgb)||rgb<0||!validPaint(rgb))return false;
            palette.push_back(static_cast<t_CKINT>(rgb));pos=end+2;
        }
    }
    std::sort(palette.begin(),palette.end());palette.erase(std::unique(palette.begin(),palette.end()),palette.end());
    return true;
}
}
CK_DLL_MFUN(vector_image_palette_size) {
    RETURN->v_int=-1;
    try {
        std::vector<t_CKINT> palette;
        if(documentPalette(vectorState(SELF,API),palette))RETURN->v_int=static_cast<t_CKINT>(palette.size());
    }catch(...){}
}
CK_DLL_MFUN(vector_image_get_palette) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> palette;
        if(!out||!documentPalette(p,palette)||API->object->array_int_size(out)!=static_cast<t_CKINT>(palette.size()))return;
        for(size_t i=0;i<palette.size();++i)API->object->array_int_set_idx(out,i,palette[i]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(vector_image_export_palette) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        std::vector<t_CKINT> palette;
        if(path.size()<4||path.substr(path.size()-4)!=".gpl"||!documentPalette(p,palette)||palette.empty())return;
        auto o=svgStream();o<<"GIMP Palette\nName: ChucK Vector\nColumns: 8\n#\n";
        for(auto rgb:palette)o<<((rgb>>16)&255)<<' '<<((rgb>>8)&255)<<' '<<(rgb&255)<<"\t"<<paintAttribute(rgb)<<'\n';
        auto data=o.str();
        RETURN->v_int=writeNew(path,reinterpret_cast<const unsigned char*>(data.data()),data.size());
    }catch(...){}
}
CK_DLL_MFUN(vector_image_import_palette) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!p||!p->canvasW||path.size()<4||path.substr(path.size()-4)!=".gpl")return;
        std::ifstream in(path,std::ios::binary);
        if(!in)return;
        in.seekg(0,std::ios::end);auto length=in.tellg();
        if(length<=0||length>1024*1024)return;
        in.seekg(0);std::string line;
        if(!std::getline(in,line))return;
        if(!line.empty()&&line.back()=='\r')line.pop_back();
        if(line!="GIMP Palette")return;
        auto defs=p->gradients;size_t added=0;
        while(std::getline(in,line)) {
            if(!line.empty()&&line.back()=='\r')line.pop_back();
            auto begin=line.find_first_not_of(" \t");
            if(begin==std::string::npos||line[begin]=='#'||line.compare(begin,5,"Name:")==0||line.compare(begin,8,"Columns:")==0)continue;
            std::istringstream fields(line);fields.imbue(std::locale::classic());
            int r,g,b;
            if(!(fields>>r>>g>>b)||r<0||r>255||g<0||g>255||b<0||b>255||defs.size()>=256)return;
            defs.push_back(solidResource(defs.size(),(r<<16)|(g<<8)|b,1));++added;
        }
        if(!in.eof()||in.bad()||!added)return;
        if(p->replaceDocument(p->canvasW,p->canvasH,p->shapes,std::move(defs),p->masks))
            RETURN->v_int=static_cast<t_CKINT>(added);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_update_shared_geometry) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto id=GET_NEXT_INT(ARGS);
        auto in=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        GradientData d;
        if(!sharedUnlocked(p)||id<0||static_cast<size_t>(id)>=p->gradients.size()||!in||
           !readGradientDefinition(p->gradients[id],d)||API->object->array_float_size(in)!=static_cast<t_CKINT>(d.geometry.size()))return;
        for(size_t k=0;k<d.geometry.size();++k) {
            double v=API->object->array_float_get_idx(in,k);
            if(!validAlpha(v))return;
            d.geometry[k]=v;
        }
        const auto &g=d.geometry;
        if((d.kind==0&&g[0]==g[2]&&g[1]==g[3])||(d.kind==1&&g[2]<=0))return;
        auto defs=p->gradients;
        const char *linear[]={"x1","y1","x2","y2"},*radial[]={"cx","cy","r"};
        for(size_t k=0;k<g.size();++k)
            if(!replaceAttribute(defs[id],d.kind==0?linear[k]:radial[k],numberAttribute(g[k])))return;
        RETURN->v_int=p->replaceDocument(p->canvasW,p->canvasH,p->shapes,std::move(defs),p->masks);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_update_shared_stop) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto id=GET_NEXT_INT(ARGS),stop=GET_NEXT_INT(ARGS);
        double offset=GET_NEXT_FLOAT(ARGS);auto rgb=GET_NEXT_INT(ARGS);double alpha=GET_NEXT_FLOAT(ARGS);
        if(!sharedUnlocked(p)||id<0||static_cast<size_t>(id)>=p->gradients.size()||stop<0||!validAlpha(offset)||!color(rgb,alpha))return;
        auto defs=p->gradients;auto &def=defs[id];
        std::vector<size_t> positions;std::vector<double> offsets;size_t pos=0;
        while((pos=def.find("<stop ",pos))!=std::string::npos) {
            auto end=def.find("/>",pos);double v;
            if(end==std::string::npos||!readNumber(def.substr(pos,end+2-pos),"offset",-1,v)||!validAlpha(v))return;
            positions.push_back(pos);offsets.push_back(v);pos=end+2;
        }
        size_t k=static_cast<size_t>(stop);
        if(k>=positions.size()||(k>0&&offset<offsets[k-1])||(k+1<offsets.size()&&offset>offsets[k+1]))return;
        auto end=def.find("/>",positions[k]);auto item=def.substr(positions[k],end+2-positions[k]);
        if(!replaceAttribute(item,"offset",numberAttribute(offset))||!replaceAttribute(item,"stop-color",paintAttribute(rgb))||
           !replaceAttribute(item,"stop-opacity",numberAttribute(alpha)))return;
        def.replace(positions[k],end+2-positions[k],item);
        RETURN->v_int=p->replaceDocument(p->canvasW,p->canvasH,p->shapes,std::move(defs),p->masks);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_gradient_count) {
    auto *p=vectorState(SELF,API);
    RETURN->v_int=p&&p->canvasW?static_cast<t_CKINT>(p->gradients.size()):-1;
}
CK_DLL_MFUN(vector_image_compact_gradients) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);
        if(p&&std::any_of(p->compositions.begin(),p->compositions.end(),hasLockedLayer)) return;
        if(p&&std::any_of(p->shapes.begin(),p->shapes.end(),hasLockedLayer)) return;
        if(!p||!p->canvasW) return;
        auto next=p->shapes; auto comps=p->compositions; std::vector<std::string> defs;
        for(size_t i=0;i<p->gradients.size();++i) {
            std::string old="ckg"+std::to_string(i),reference="url(#"+old+")";
            bool used=false;
            for(const auto &item:next) if(item.find(reference)!=std::string::npos) { used=true; break; }
            if(!used) for(const auto &item:comps) if(item.find(reference)!=std::string::npos) { used=true; break; }
            if(!used) continue;
            std::string id="ckg"+std::to_string(defs.size()),replacement="url(#"+id+")";
            std::string def=p->gradients[i];
            if(!replaceAttribute(def,"id",id)) return;
            defs.push_back(std::move(def));
            if(id!=old) for(auto *items:{&next,&comps}) for(auto &item:*items) {
                size_t pos=0;
                while((pos=item.find(reference,pos))!=std::string::npos) {
                    item.replace(pos,reference.size(),replacement); pos+=replacement.size();
                }
            }
        }
        auto removed=p->gradients.size()-defs.size();
        if(p->replaceDocument(p->canvasW,p->canvasH,std::move(next),std::move(defs),p->masks,&comps)) RETURN->v_int=static_cast<t_CKINT>(removed);
    } catch(...) {}
}

CK_DLL_MFUN(vector_image_get_advanced_paint) {
    RETURN->v_int=0;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::array<double,4> v;
        if(!s||!out||API->object->array_float_size(out)!=4||!readAdvancedPaint(*s,v)) return;
        for(size_t k=0;k<4;++k) API->object->array_float_set_idx(out,k,v[k]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_advanced_paint) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto rule=GET_NEXT_INT(ARGS),cap=GET_NEXT_INT(ARGS),join=GET_NEXT_INT(ARGS);
        double limit=GET_NEXT_FLOAT(ARGS);
        auto *s=shapeAt(p,i);
        if(!s||shapeTag(*s)=="g"||shapeTag(*s)=="use"||rule<0||rule>1||cap<0||cap>2||join<0||join>2||
           !std::isfinite(limit)||limit<1||limit>1000000) return;
        auto next=p->shapes; auto &item=next[i];
        if(!putAttribute(item,"fill-rule",fillRules[rule])||
           !putAttribute(item,"stroke-linecap",lineCaps[cap])||
           !putAttribute(item,"stroke-linejoin",lineJoins[join])||
           !putAttribute(item,"stroke-miterlimit",numberAttribute(limit))) return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}

CK_DLL_MFUN(vector_image_get_style) {
    RETURN->v_int=0;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        ShapePaint v;
        if(!s||!out||API->object->array_float_size(out)!=6||!readStyle(*s,v)) return;
        for(size_t k=0;k<6;++k) API->object->array_float_set_idx(out,k,v[k]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_style) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto in=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!in||API->object->array_float_size(in)!=6) return;
        ShapePaint v;
        for(size_t k=0;k<6;++k) v[k]=API->object->array_float_get_idx(in,k);
        RETURN->v_int=setStyle(p,i,v);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_fill) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),rgb=GET_NEXT_INT(ARGS);
        double alpha=GET_NEXT_FLOAT(ARGS); auto *s=shapeAt(p,i); ShapePaint v;
        if(!s||!readStyle(*s,v)||rgb< -1||rgb>0xffffff) return;
        v[0]=rgb; v[1]=alpha; RETURN->v_int=setStyle(p,i,v);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_stroke) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS),rgb=GET_NEXT_INT(ARGS);
        double alpha=GET_NEXT_FLOAT(ARGS),width=GET_NEXT_FLOAT(ARGS);
        auto *s=shapeAt(p,i); ShapePaint v;
        if(!s||!readStyle(*s,v)||rgb< -1||rgb>0xffffff) return;
        v[2]=rgb; v[3]=alpha; v[4]=width; RETURN->v_int=setStyle(p,i,v);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_shape_opacity) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        double alpha=GET_NEXT_FLOAT(ARGS); auto *s=shapeAt(p,i); ShapePaint v;
        if(!s||!readStyle(*s,v)) return;
        v[5]=alpha; RETURN->v_int=setStyle(p,i,v);
    } catch(...) {}
}
namespace {
// Only internally generated groups are editable: no arbitrary XML parsing.
bool groupChildren(const std::string &s,std::vector<std::string> &out) {
    if(s.size()<7||shapeTag(s)!="g"||s.compare(s.size()-4,4,"</g>")!=0) return false;
    auto opening=s.find('>');
    if(opening==std::string::npos) return false;
    size_t pos=opening+1,end=s.size()-4;
    while(pos<end) {
        if(s[pos]!='<') return false;
        size_t start=pos;
        if(s.compare(pos,3,"<g>")==0||s.compare(pos,3,"<g ")==0) {
            int depth=0;
            do {
                if(s.compare(pos,3,"<g>")==0||s.compare(pos,3,"<g ")==0) {
                    ++depth; auto close=s.find('>',pos);
                    if(close==std::string::npos||close>=end) return false;
                    pos=close+1;
                } else if(s.compare(pos,4,"</g>")==0) { --depth; pos+=4; }
                else ++pos;
            } while(pos<end&&depth>0);
            if(depth) return false;
        } else {
            auto close=s.find("/>",pos);
            if(close==std::string::npos||close+2>end) return false;
            pos=close+2;
        }
        out.push_back(s.substr(start,pos-start));
    }
    return pos==end&&(!out.empty()||s.find(" data-ck-layer=\"1\"")<opening);
}
}
namespace {
bool hierarchyPath(Chuck_DL_Api::ArrayInt a,CK_DL_API API,std::vector<t_CKINT> &path) {
    if(!a) return false;
    auto n=API->object->array_int_size(a);
    if(n<1||n>17) return false;
    for(t_CKINT i=0;i<n;++i) {
        auto v=API->object->array_int_get_idx(a,i);
        if(v<0||v>=4096) return false;
        path.push_back(v);
    }
    return true;
}
bool documentUnhex(const std::string &value,std::string &out,size_t limit);
bool setHeaderAttribute(std::string &node,const std::string &key,const std::string &value) {
    auto end=node.find('>');if(end==std::string::npos)return false;
    auto prefix=" "+key+"=\"";
    auto pos=node.find(prefix);
    if(pos<end) {
        auto close=node.find('"',pos+prefix.size());if(close>=end)return false;
        node.erase(pos,close+1-pos);end=node.find('>');
    }
    if(!value.empty()) {
        if(end>0&&node[end-1]=='/')--end;
        node.insert(end,prefix+value+"\"");
    }
    return true;
}
std::string packGroup(const std::vector<std::string> &children,const std::string &original) {
    std::string s=original.substr(0,original.find('>')+1); for(const auto &v:children) s+=v; return s+"</g>";
}
bool nodeAt(const std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t d,std::string &out) {
    auto i=static_cast<size_t>(path[d]);
    if(i>=items.size()) return false;
    if(d+1==path.size()) { out=items[i]; return true; }
    std::vector<std::string> children;
    return groupChildren(items[i],children)&&nodeAt(children,path,d+1,out);
}
bool localTransformAt(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t d,const ShapeMatrix &m) {
    auto i=static_cast<size_t>(path[d]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    if(d+1==path.size())return !hasLockedLayer(items[i])&&writeLocalTransform(items[i],m);
    std::vector<std::string> children;
    if(!groupChildren(items[i],children)||!localTransformAt(children,path,d+1,m))return false;
    items[i]=packGroup(children,items[i]);return true;
}
bool worldTransformAt(const std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t d,ShapeMatrix &world) {
    auto i=static_cast<size_t>(path[d]);
    if(i>=items.size())return false;
    ShapeMatrix local;
    if(!readLocalTransform(items[i],local)||!validTransform(local))return false;
    world=multiplyTransform(world,local);
    if(!validTransform(world))return false;
    if(d+1==path.size())return true;
    std::vector<std::string> children;
    return groupChildren(items[i],children)&&worldTransformAt(children,path,d+1,world);
}
bool renameHierarchy(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,const std::string &encoded) {
    auto i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    if(depth+1==path.size())return setHeaderAttribute(items[i],"data-ck-name",encoded);
    std::vector<std::string> children;
    if(!groupChildren(items[i],children)||!renameHierarchy(children,path,depth+1,encoded))return false;
    items[i]=packGroup(children,items[i]);return true;
}
// Edit a sibling list at the specified parent path; never mutate the live document before validation.
bool editHierarchy(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t d,int op,t_CKINT target) {
    auto i=static_cast<size_t>(path[d]);
    if(i>=items.size()||ownLockedLayer(items[i])) return false;
    if(d+1<path.size()) {
        std::vector<std::string> children;
        if(!groupChildren(items[i],children)||!editHierarchy(children,path,d+1,op,target)||(children.empty()&&items[i].find(" data-ck-layer=\"1\"")>=items[i].find('>'))) return false;
        items[i]=packGroup(children,items[i]); return true;
    }
    if(hasLockedLayer(items[i])) return false;
    if(op==0) items.erase(items.begin()+i);
    else if(op==1) { auto copy=items[i]; items.insert(items.begin()+i+1,std::move(copy)); }
    else if(op==2) {
        if(target<0||static_cast<size_t>(target)>=items.size()) return false;
        auto copy=std::move(items[i]); items.erase(items.begin()+i); items.insert(items.begin()+target,std::move(copy));
    } else return false;
    return true;
}
}
namespace {
bool transformAt(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t d,const ShapeMatrix &op) {
    auto i=static_cast<size_t>(path[d]);
    if(i>=items.size()||ownLockedLayer(items[i])) return false;
    if(d+1==path.size()) return transformSubtree(items[i],op);
    std::vector<std::string> children;
    if(!groupChildren(items[i],children)||!transformAt(children,path,d+1,op)) return false;
    items[i]=packGroup(children,items[i]); return true;
}
}
namespace {
// Bounds in document coordinates, using the same SVG renderer as export.
bool layoutBounds(const VectorImageState *p,const std::string &node,RsvgRectangle &bounds) {
    // librsvg may report empty ink geometry for embedded raster images.
    // Editable images have a known destination rectangle and affine transform.
    if(shapeTag(node)=="image") {
        std::vector<double> v;ShapeMatrix m;
        if(!parseGeometry(node,v)||v.size()!=4||v[2]<=0||v[3]<=0||!readTransform(node,m))return false;
        double loX=std::numeric_limits<double>::infinity(),loY=loX;
        double hiX=-loX,hiY=-loY;
        for(int j=0;j<4;++j){
            double x=v[0]+((j&1)?v[2]:0),y=v[1]+((j&2)?v[3]:0);
            double tx=m[0]*x+m[2]*y+m[4],ty=m[1]*x+m[3]*y+m[5];
            if(!coord(tx)||!coord(ty))return false;
            loX=std::min(loX,tx);hiX=std::max(hiX,tx);
            loY=std::min(loY,ty);hiY=std::max(hiY,ty);
        }
        bounds={loX,loY,hiX-loX,hiY-loY};
        return coord(bounds.width)&&coord(bounds.height)&&(bounds.width>0||bounds.height>0);
    }
    auto svg=VectorImageState::document(p->canvasW,p->canvasH,{node},p->gradients,p->masks,p->compositions);
    if(svg.empty())return false;
    Handle h(rsvg_handle_new_from_data(reinterpret_cast<const guint8 *>(svg.data()),svg.size(),nullptr),g_object_unref);
    if(!h)return false;
    RsvgRectangle viewport{0,0,double(p->canvasW),double(p->canvasH)},ink{},logical{};
    if(!rsvg_handle_get_geometry_for_layer(h.get(),nullptr,&viewport,&ink,&logical,nullptr))return false;
    bounds=ink;
    return coord(ink.x)&&coord(ink.y)&&coord(ink.width)&&coord(ink.height)&&ink.width>=0&&ink.height>=0&&(ink.width>0||ink.height>0);
}
bool layoutSelection(const VectorImageState *p,Chuck_DL_Api::ArrayInt a,CK_DL_API API,std::vector<size_t> &indices,std::vector<RsvgRectangle> &bounds) {
    if(!p||!p->canvasW||!a)return false;
    auto n=API->object->array_int_size(a);
    if(n<1||n>256)return false;
    for(t_CKINT j=0;j<n;++j) {
        auto i=API->object->array_int_get_idx(a,j);
        if(i<0||static_cast<size_t>(i)>=p->shapes.size()||hasLockedLayer(p->shapes[i])||
            std::find(indices.begin(),indices.end(),static_cast<size_t>(i))!=indices.end())return false;
        RsvgRectangle box;
        if(!layoutBounds(p,p->shapes[i],box))return false;
        indices.push_back(static_cast<size_t>(i));bounds.push_back(box);
    }
    return true;
}
double layoutStart(const RsvgRectangle &b,int axis) {return axis?b.y:b.x;}
double layoutSize(const RsvgRectangle &b,int axis) {return axis?b.height:b.width;}
bool layoutShift(std::string &node,int axis,double delta) {
    if(!coord(delta))return false;
    ShapeMatrix m{{1,0,0,1,axis?0:delta,axis?delta:0}};
    return transformSubtree(node,m);
}
}
CK_DLL_MFUN(vector_image_node_bounds) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path;std::string node;RsvgRectangle b;
        if(!p||!p->canvasW||!out||API->object->array_float_size(out)!=4||
            !hierarchyPath(a,API,path)||!nodeAt(p->shapes,path,0,node)||!layoutBounds(p,node,b))return;
        double v[]={b.x,b.y,b.width,b.height};
        for(int i=0;i<4;++i)API->object->array_float_set_idx(out,i,v[i]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(vector_image_shift_selection) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        double dx=GET_NEXT_FLOAT(ARGS),dy=GET_NEXT_FLOAT(ARGS);
        std::vector<size_t> ids;std::vector<RsvgRectangle> boxes;
        if(!coord(dx)||!coord(dy)||!layoutSelection(p,a,API,ids,boxes))return;
        auto next=p->shapes;
        ShapeMatrix m{{1,0,0,1,dx,dy}};
        for(auto i:ids)if(!transformSubtree(next[i],m))return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_align_nodes) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto axis=GET_NEXT_INT(ARGS),mode=GET_NEXT_INT(ARGS),reference=GET_NEXT_INT(ARGS);
        std::vector<size_t> ids;std::vector<RsvgRectangle> boxes;
        if(axis<0||axis>1||mode<0||mode>2||reference<0||reference>1||!layoutSelection(p,a,API,ids,boxes))return;
        double lo=0,hi=axis?p->canvasH:p->canvasW;
        if(reference==1) {
            lo=layoutStart(boxes[0],axis);hi=lo+layoutSize(boxes[0],axis);
            for(const auto &b:boxes){lo=std::min(lo,layoutStart(b,axis));hi=std::max(hi,layoutStart(b,axis)+layoutSize(b,axis));}
        }
        const double fraction=mode*0.5,target=lo+(hi-lo)*fraction;
        auto next=p->shapes;
        for(size_t j=0;j<ids.size();++j)
            if(!layoutShift(next[ids[j]],axis,target-layoutStart(boxes[j],axis)-fraction*layoutSize(boxes[j],axis)))return;
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_distribute_nodes) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto axis=GET_NEXT_INT(ARGS),reference=GET_NEXT_INT(ARGS);
        std::vector<size_t> ids;std::vector<RsvgRectangle> boxes;
        if(axis<0||axis>1||reference<0||reference>1||!layoutSelection(p,a,API,ids,boxes)||ids.size()<2)return;
        std::vector<size_t> order;
        for(size_t j=0;j<ids.size();++j)order.push_back(j);
        std::stable_sort(order.begin(),order.end(),[&](size_t a,size_t b){return layoutStart(boxes[a],axis)<layoutStart(boxes[b],axis);});
        double lo=0,hi=axis?p->canvasH:p->canvasW,total=0;
        if(reference==1) {
            lo=layoutStart(boxes[order.front()],axis);hi=lo;
            for(const auto &b:boxes)hi=std::max(hi,layoutStart(b,axis)+layoutSize(b,axis));
        }
        for(const auto &b:boxes)total+=layoutSize(b,axis);
        double gap=(hi-lo-total)/(ids.size()-1),pos=lo;
        if(!coord(gap)||gap<0)return;
        auto next=p->shapes;
        for(auto j:order) {
            if(!layoutShift(next[ids[j]],axis,pos-layoutStart(boxes[j],axis)))return;
            pos+=layoutSize(boxes[j],axis)+gap;
        }
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_transform_node) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto matrix=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||!matrix||API->object->array_float_size(matrix)!=6) return;
        ShapeMatrix op;
        for(size_t k=0;k<6;++k) op[k]=API->object->array_float_get_idx(matrix,k);
        if(!validTransform(op)) return;
        auto next=p->shapes;
        if(transformAt(next,path,0,op))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_local_transform) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto matrix=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path;ShapeMatrix m;
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||!matrix||API->object->array_float_size(matrix)!=6)return;
        for(size_t k=0;k<6;++k)m[k]=API->object->array_float_get_idx(matrix,k);
        if(!validTransform(m))return;
        auto next=p->shapes;
        if(localTransformAt(next,path,0,m))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_get_local_transform) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path;std::string node;ShapeMatrix m;
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||!out||API->object->array_float_size(out)!=6||
           !nodeAt(p->shapes,path,0,node)||!readLocalTransform(node,m)||!validTransform(m))return;
        for(size_t k=0;k<6;++k)API->object->array_float_set_idx(out,k,m[k]);
        RETURN->v_int=1;
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_get_world_transform) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path;ShapeMatrix m{{1,0,0,1,0,0}};
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||!out||API->object->array_float_size(out)!=6||
           !worldTransformAt(p->shapes,path,0,m))return;
        for(size_t k=0;k<6;++k)API->object->array_float_set_idx(out,k,m[k]);
        RETURN->v_int=1;
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_node_transform) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path; std::string node; ShapeMatrix m;
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||!out||API->object->array_float_size(out)!=6||
           !nodeAt(p->shapes,path,0,node)||!readTransform(node,m)) return;
        for(size_t k=0;k<6;++k) API->object->array_float_set_idx(out,k,m[k]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_node_name) {
    std::string result;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path;std::string node,encoded;
        if(p&&p->canvasW&&hierarchyPath(a,API,path)&&nodeAt(p->shapes,path,0,node)&&shapeAttribute(node,"data-ck-name",encoded))
            documentUnhex(encoded,result,1024);
    }catch(...) {}
    RETURN->v_string=API->object->create_string(VM,result.c_str(),FALSE);
}
CK_DLL_MFUN(vector_image_set_node_name) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto name=GET_NEXT_STRING_SAFE(ARGS);std::vector<t_CKINT> path;
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||name.size()>1024||
           !g_utf8_validate(name.c_str(),static_cast<gssize>(name.size()),nullptr))return;
        auto next=p->shapes;
        if(renameHierarchy(next,path,0,textHex(name)))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_node_type) {
    std::string result;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path; std::string node;
        if(p&&p->canvasW&&hierarchyPath(a,API,path)&&nodeAt(p->shapes,path,0,node)) result=shapeTag(node);
    } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,result.c_str(),FALSE);
}
CK_DLL_MFUN(vector_image_node_children) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path; std::string node;
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||!nodeAt(p->shapes,path,0,node)) return;
        std::vector<std::string> children;
        RETURN->v_int=groupChildren(node,children)?static_cast<t_CKINT>(children.size()):0;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_edit_node) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto op=GET_NEXT_INT(ARGS),target=GET_NEXT_INT(ARGS);
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||op<0||op>2||!hierarchyPath(a,API,path)) return;
        auto next=p->shapes;
        if(editHierarchy(next,path,0,static_cast<int>(op),target))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}

namespace {
bool insertHierarchy(std::vector<std::string> &items,const std::vector<t_CKINT> &parent,size_t d,t_CKINT position,const std::string &node) {
    if(d==parent.size()) {
        if(position<0||static_cast<size_t>(position)>items.size()) return false;
        items.insert(items.begin()+position,node); return true;
    }
    auto i=static_cast<size_t>(parent[d]);
    if(i>=items.size()||ownLockedLayer(items[i])) return false;
    std::vector<std::string> children;
    if(!groupChildren(items[i],children)||!insertHierarchy(children,parent,d+1,position,node)) return false;
    items[i]=packGroup(children,items[i]); return true;
}
}
CK_DLL_MFUN(vector_image_transfer_node) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto source=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto dest=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto position=GET_NEXT_INT(ARGS),copy=GET_NEXT_INT(ARGS);
        std::vector<t_CKINT> src,parent;
        if(!p||!p->canvasW||!dest||(copy!=0&&copy!=1)||position<0||
           !hierarchyPath(source,API,src)) return;
        if(API->object->array_int_size(dest)!=0&&!hierarchyPath(dest,API,parent)) return;
        if(src.size()<=parent.size()&&std::equal(src.begin(),src.end(),parent.begin())) return;
        std::string node;
        if(!nodeAt(p->shapes,src,0,node)) return;
        size_t count=p->shapes.size();
        if(!parent.empty()) {
            std::string target; std::vector<std::string> children;
            if(!nodeAt(p->shapes,parent,0,target)||!groupChildren(target,children)) return;
            count=children.size();
        }
        if(static_cast<size_t>(position)>count) return;
        auto next=p->shapes;
        if(!copy) {
            // Parent path refers to the original tree; adjust for the removed sibling.
            size_t depth=src.size()-1;
            bool shared=parent.size()>=depth&&std::equal(src.begin(),src.begin()+depth,parent.begin());
            if(shared&&parent.size()==depth&&position>src.back()) --position;
            if(shared&&parent.size()>depth&&parent[depth]>src.back()) --parent[depth];
            if(!editHierarchy(next,src,0,0,0)) return;
        }
        if(insertHierarchy(next,parent,0,position,node))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}

namespace {
bool layerNode(const std::string &s) {
    std::string v;
    return shapeTag(s)=="g"&&shapeAttribute(s,"data-ck-layer",v)&&v=="1";
}
bool changeLayer(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t d,int mode) {
    auto i=static_cast<size_t>(path[d]);
    if(i>=items.size()) return false;
    auto &node=items[i];
    std::vector<std::string> children;
    if(!groupChildren(node,children)) return false;
    if(d+1<path.size()) {
        if(ownLockedLayer(node)||!changeLayer(children,path,d+1,mode)) return false;
        node=packGroup(children,node); return true;
    }
    bool layer=layerNode(node);
    if(mode==0) {
        if(hasLockedLayer(node)||children.empty())return false;
        for(const auto *key:{"data-ck-layer","display","data-ck-locked","data-ck-start","data-ck-end"})
            if(!setHeaderAttribute(node,key,""))return false;
    } else if(mode==1) {
        if(layer)return true;
        if(!setHeaderAttribute(node,"data-ck-layer","1"))return false;
    } else {
        if(!layer)return false;
        if(mode==2||mode==3) {
            if(!setHeaderAttribute(node,"display",mode==2?"none":""))return false;
        } else if(!setHeaderAttribute(node,"data-ck-locked",mode==4?"1":""))return false;
    }
    return true;
}
}
CK_DLL_MFUN(vector_image_create_layer) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto position=GET_NEXT_INT(ARGS);
        std::vector<t_CKINT> parent;
        if(!p||!p->canvasW||!a||(API->object->array_int_size(a)!=0&&!hierarchyPath(a,API,parent))) return;
        auto next=p->shapes;
        if(insertHierarchy(next,parent,0,position,"<g data-ck-layer=\"1\"></g>"))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_layer_state) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path; std::string node,v;
        if(p&&p->canvasW&&hierarchyPath(a,API,path)&&nodeAt(p->shapes,path,0,node))
            RETURN->v_int=layerNode(node)?((shapeAttribute(node,"display",v)&&v=="none"?1:2)+(ownLockedLayer(node)?2:0)):0;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_change_layer) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto mode=GET_NEXT_INT(ARGS); std::vector<t_CKINT> path;
        if(!p||!p->canvasW||mode<0||mode>5||!hierarchyPath(a,API,path)) return;
        auto next=p->shapes;
        if(changeLayer(next,path,0,static_cast<int>(mode)))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}

namespace {
bool compositionContent(const VectorImageState *p,const std::vector<t_CKINT> &path,size_t limit,std::string &node) {
    if(!nodeAt(p->shapes,path,0,node)||hasLockedLayer(node)) return false;
    size_t pos=0;
    const std::string key=" xlink:href=\"#ckc";
    while((pos=node.find(key,pos))!=std::string::npos) {
        pos+=key.size(); auto end=node.find('"',pos);
        if(end==std::string::npos||end==pos||end-pos>3) return false;
        auto id=node.substr(pos,end-pos);
        if(id.find_first_not_of("0123456789")!=std::string::npos||std::stoul(id)>=limit) return false;
        pos=end+1;
    }
    return true;
}
std::string compositionDefinition(size_t id,const std::string &node) {
    return "<g id=\"ckc"+std::to_string(id)+"\">"+node+"</g>";
}
}
CK_DLL_MFUN(vector_image_create_composition) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path; std::string node;
        if(!p||!p->canvasW||p->compositions.size()>=16||!hierarchyPath(a,API,path)||
           !compositionContent(p,path,p->compositions.size(),node)) return;
        auto defs=p->compositions; auto id=defs.size();
        defs.push_back(compositionDefinition(id,node));
        if(p->replaceDocument(p->canvasW,p->canvasH,p->shapes,p->gradients,p->masks,&defs))
            RETURN->v_int=static_cast<t_CKINT>(id);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_update_composition) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto id=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path; std::string node;
        if(!p||!p->canvasW||id<0||static_cast<size_t>(id)>=p->compositions.size()||
           std::any_of(p->shapes.begin(),p->shapes.end(),hasLockedLayer)||
           !hierarchyPath(a,API,path)||!compositionContent(p,path,static_cast<size_t>(id),node)) return;
        auto defs=p->compositions; defs[id]=compositionDefinition(static_cast<size_t>(id),node);
        RETURN->v_int=p->replaceDocument(p->canvasW,p->canvasH,p->shapes,p->gradients,p->masks,&defs);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_composition_count) {
    auto *p=vectorState(SELF,API);
    RETURN->v_int=p&&p->canvasW?static_cast<t_CKINT>(p->compositions.size()):-1;
}
CK_DLL_MFUN(vector_image_add_instance) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto id=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto position=GET_NEXT_INT(ARGS);
        std::vector<t_CKINT> parent;
        if(!p||!p->canvasW||id<0||static_cast<size_t>(id)>=p->compositions.size()||!a||
           (API->object->array_int_size(a)!=0&&!hierarchyPath(a,API,parent))) return;
        auto next=p->shapes;
        auto node="<use xlink:href=\"#ckc"+std::to_string(id)+"\"/>";
        if(insertHierarchy(next,parent,0,position,node))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}

// Snapshot selected siblings in their parent coordinate space, in document order.
CK_DLL_MFUN(vector_image_precompose_nodes) {
    RETURN->v_int=-1;try{
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto selected=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> parent;
        if(!p||!p->canvasW||p->compositions.size()>=16||!a||!selected||
           (API->object->array_int_size(a)!=0&&!hierarchyPath(a,API,parent)))return;
        if(parent.size()>=17)return;
        std::vector<std::string> siblings=p->shapes;
        for(auto i:parent){
            if(static_cast<size_t>(i)>=siblings.size()||ownLockedLayer(siblings[i]))return;
            std::vector<std::string> children;
            if(!groupChildren(siblings[i],children))return;
            siblings.swap(children);
        }
        auto n=API->object->array_int_size(selected);
        if(n<1||n>4096||static_cast<size_t>(n)>siblings.size())return;
        std::vector<t_CKINT> indices;
        for(t_CKINT k=0;k<n;++k){
            auto i=API->object->array_int_get_idx(selected,k);
            if(i<0||static_cast<size_t>(i)>=siblings.size())return;
            indices.push_back(i);
        }
        std::sort(indices.begin(),indices.end());
        if(std::adjacent_find(indices.begin(),indices.end())!=indices.end())return;
        std::string content;
        for(auto i:indices){
            auto path=parent;path.push_back(i);std::string node;
            if(!compositionContent(p,path,p->compositions.size(),node)||node.size()>16*1024*1024-content.size())return;
            content+=node;
        }
        auto defs=p->compositions;auto id=defs.size();
        defs.push_back(compositionDefinition(id,content));
        if(p->replaceDocument(p->canvasW,p->canvasH,p->shapes,p->gradients,p->masks,&defs))RETURN->v_int=static_cast<t_CKINT>(id);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_precompose_layers) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);
        auto first=GET_NEXT_INT(ARGS),count=GET_NEXT_INT(ARGS);
        if(!p||!p->canvasW||p->compositions.size()>=16||first<0||count<1||
           static_cast<size_t>(first)>=p->shapes.size()||
           static_cast<size_t>(count)>p->shapes.size()-static_cast<size_t>(first)) return;
        std::string content;
        for(t_CKINT k=0;k<count;++k) {
            std::string node;
            std::vector<t_CKINT> path{first+k};
            if(!layerNode(p->shapes[first+k])||!compositionContent(p,path,p->compositions.size(),node)) return;
            content+=node;
        }
        auto defs=p->compositions; auto id=defs.size();
        defs.push_back(compositionDefinition(id,content));
        if(p->replaceDocument(p->canvasW,p->canvasH,p->shapes,p->gradients,p->masks,&defs))
            RETURN->v_int=static_cast<t_CKINT>(id);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_instance_composition) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path; std::string node,href;
        if(!p||!hierarchyPath(a,API,path)||!nodeAt(p->shapes,path,0,node)||
           shapeTag(node)!="use"||!shapeAttribute(node,"xlink:href",href)) return;
        for(size_t i=0;i<p->compositions.size();++i)
            if(href=="#ckc"+std::to_string(i)) { RETURN->v_int=static_cast<t_CKINT>(i); return; }
    } catch(...) {}
}

namespace {
bool temporalValues(const std::string &node,bool instance,std::array<double,3> &v) {
    v=instance?std::array<double,3>{{0,1,-1}}:std::array<double,3>{{0,-1,0}};
    const char *keys[3]={instance?"data-ck-offset":"data-ck-start",instance?"data-ck-speed":"data-ck-end","data-ck-duration"};
    for(int k=0;k<(instance?3:2);++k) {
        std::string raw;
        if(!shapeAttribute(node,keys[k],raw)) continue;
        std::istringstream in(raw); in.imbue(std::locale::classic());
        if(!(in>>v[k])||!std::isfinite(v[k])||std::abs(v[k])>1e9) return false;
        in>>std::ws; if(!in.eof()) return false;
    }
    if(instance) return v[1]>0&&v[1]<=1e6&&(v[2]==-1||v[2]>=0);
    return v[0]>=0&&(v[1]==-1||v[1]>=v[0]);
}
bool setTemporalHeader(std::string &node,bool instance,const std::array<double,3> &v) {
    for(int k=0;k<(instance?3:2);++k) if(!std::isfinite(v[k])||std::abs(v[k])>1e9) return false;
    const char *keys[3]={instance?"data-ck-offset":"data-ck-start",instance?"data-ck-speed":"data-ck-end","data-ck-duration"};
    for(int k=0;k<(instance?3:2);++k) {
        std::string old;
        if(shapeAttribute(node,keys[k],old)) {
            if(!replaceAttribute(node,keys[k],numberAttribute(v[k]))) return false;
        } else {
            auto end=node.find('>');
            if(end==std::string::npos) return false;
            if(end&&node[end-1]=='/') --end;
            node.insert(end," "+std::string(keys[k])+"=\""+numberAttribute(v[k])+"\"");
        }
    }
    std::array<double,3> check;
    return temporalValues(node,instance,check);
}
bool temporalEdit(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t d,bool instance,const std::array<double,3> &v) {
    size_t i=static_cast<size_t>(path[d]);
    if(i>=items.size()||ownLockedLayer(items[i])) return false;
    auto &node=items[i];
    if(d+1==path.size()) {
        if(instance?shapeTag(node)!="use":!layerNode(node)) return false;
        return setTemporalHeader(node,instance,v);
    }
    std::vector<std::string> children;
    if(!groupChildren(node,children)||!temporalEdit(children,path,d+1,instance,v)) return false;
    node=packGroup(children,node); return true;
}
// F04.24: curves travel with the editable SVG node and use shared scalar interpolation.
const char *curveNames[]={"data-ck-curve-x","data-ck-curve-y","data-ck-curve-rotation",
    "data-ck-curve-sx","data-ck-curve-sy","data-ck-curve-opacity",
    "data-ck-curve-fill-r","data-ck-curve-fill-g","data-ck-curve-fill-b","data-ck-curve-fill-alpha",
    "data-ck-curve-stroke-r","data-ck-curve-stroke-g","data-ck-curve-stroke-b","data-ck-curve-stroke-alpha","data-ck-curve-stroke-width"};
constexpr int curveCount=sizeof(curveNames)/sizeof(curveNames[0]);
bool curveValueValid(int property,double value) {
    if(!coord(value))return false;
    if(property==5||property==9||property==13)return validAlpha(value);
    if((property>=6&&property<=8)||(property>=10&&property<=12))return value>=0&&value<=255;
    if(property==14)return value>0;
    return true;
}
bool paintCurveAllowed(const std::string &tag,int property) {
    if(property<6)return true;
    if(tag=="g"||tag=="use"||tag=="image")return false;
    return tag!="line"||property>=10;
}
bool curveProperty(const std::string &name) {
    for(const auto *key:curveNames) if(name==key) return true;
    return false;
}
bool parseNodeCurve(const std::string &raw,keyframes::Curve &curve) {
    if(raw.empty()||raw.size()>1024*1024) return false;
    std::istringstream in(raw); in.imbue(std::locale::classic());
    keyframes::Curve candidate;
    while(true) {
        in>>std::ws; if(in.eof()) break;
        if(!keyframes::readNumericKey(in,candidate))return false;
    }
    if(candidate.keys.empty()) return false;
    curve=std::move(candidate); return true;
}
bool nodeHeaderAttribute(std::string &node,const std::string &name,const std::string &value) {
    std::string old;
    if(shapeAttribute(node,name,old)) return replaceAttribute(node,name,value);
    auto end=node.find('>');
    if(end==std::string::npos) return false;
    if(end&&node[end-1]=='/') --end;
    node.insert(end," "+name+"=\""+value+"\""); return true;
}
bool curveEdit(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t d,int property,const std::string &raw) {
    size_t i=static_cast<size_t>(path[d]);
    if(i>=items.size()||ownLockedLayer(items[i])) return false;
    auto &node=items[i];
    if(d+1==path.size()) {
        if(!paintCurveAllowed(shapeTag(node),property))return false;
        if(!raw.empty()) return nodeHeaderAttribute(node,curveNames[property],raw);
        std::string old;
        if(!shapeAttribute(node,curveNames[property],old)) return true;
        auto begin=node.find(" "+std::string(curveNames[property])+"=\"");
        node.erase(begin,std::string(curveNames[property]).size()+4+old.size());
        return true;
    }
    std::vector<std::string> children;
    if(!groupChildren(node,children)||!curveEdit(children,path,d+1,property,raw)) return false;
    node=packGroup(children,node); return true;
}
bool sampleCurves(const std::string &node,double time,std::string &sampled) {
    sampled=node;
    double v[6]={0,0,0,1,1,1};
    bool transform=false,opacity=false;
    for(int k=0;k<6;++k) {
        std::string raw;
        if(!shapeAttribute(node,curveNames[k],raw)) continue;
        keyframes::Curve curve;
        if(!parseNodeCurve(raw,curve)||!curve.sample(time,v[k])||!coord(v[k])) return false;
        if(k==5) opacity=true; else transform=true;
    }
    if(transform) {
        auto o=svgStream();
        o<<"translate("<<v[0]<<' '<<v[1]<<") rotate("<<v[2]<<") scale("<<v[3]<<' '<<v[4]<<")";
        std::string previous;
        if(shapeAttribute(node,"transform",previous)) o<<' '<<previous;
        if(!nodeHeaderAttribute(sampled,"transform",o.str())) return false;
    }
    if(opacity&&!nodeHeaderAttribute(sampled,"opacity",numberAttribute(std::max(0.0,std::min(1.0,v[5]))))) return false;
    for(int first:{6,10}) {
        bool active=false;std::string probe;
        for(int j=0;j<4;++j)if(shapeAttribute(node,curveNames[first+j],probe))active=true;
        if(!active)continue;
        const char *paint=first==6?"fill":"stroke";
        double rgb; if(!readPaint(node,paint,first==6?0:-1,rgb))return false;
        int packed=rgb>=0?static_cast<int>(rgb):0;
        int channels[3]={(packed>>16)&255,(packed>>8)&255,packed&255};
        bool changed=false;
        for(int j=0;j<3;++j) {
            std::string raw;
            if(!shapeAttribute(node,curveNames[first+j],raw))continue;
            keyframes::Curve c;double value;
            if(!parseNodeCurve(raw,c)||!c.sample(time,value)||!std::isfinite(value))return false;
            channels[j]=static_cast<int>(std::lround(std::max(0.0,std::min(255.0,value))));changed=true;
        }
        if(changed&&!nodeHeaderAttribute(sampled,paint,paintAttribute((channels[0]<<16)|(channels[1]<<8)|channels[2])))return false;
        std::string raw;
        if(shapeAttribute(node,curveNames[first+3],raw)) {
            keyframes::Curve c;double value;
            if(!parseNodeCurve(raw,c)||!c.sample(time,value)||!std::isfinite(value))return false;
            if(!nodeHeaderAttribute(sampled,first==6?"fill-opacity":"stroke-opacity",numberAttribute(std::max(0.0,std::min(1.0,value)))))return false;
        }
    }
    std::string width;
    if(shapeAttribute(node,curveNames[14],width)) {
        keyframes::Curve c;double value;
        if(!parseNodeCurve(width,c)||!c.sample(time,value)||!coord(value)||value<=0)return false;
        if(!nodeHeaderAttribute(sampled,"stroke-width",numberAttribute(value)))return false;
    }
    return true;
}
using GradientCurves=std::map<std::pair<int,int>,keyframes::Curve>;
const char *gradientCurveNames[]={"data-ck-gradient-fill","data-ck-gradient-stroke"};
bool gradientCurveProperty(const GradientData &d,int stop,int property) {
    return stop==-1?property>=0&&(static_cast<size_t>(property)<d.geometry.size()||(d.kind==1&&(property==3||property==4))):
        stop>=0&&static_cast<size_t>(stop)<d.stops.size()/3&&property>=0&&property<=4;
}
bool gradientCurveValue(int stop,int property,double value) {
    return std::isfinite(value)&&(stop>=0&&property>=1&&property<=3?value>=0&&value<=255:validAlpha(value));
}
bool parseGradientCurves(const std::string &raw,const GradientData &d,GradientCurves &curves) {
    if(raw.empty()||raw.size()>1024*1024)return false;
    std::istringstream in(raw);in.imbue(std::locale::classic());
    while(true) {
        in>>std::ws;if(in.eof())break;
        int stop,property,n;
        if(!(in>>stop>>property>>n)||n<1||n>4096||curves.size()>=128||
           !gradientCurveProperty(d,stop,property))return false;
        keyframes::Curve c;
        for(int i=0;i<n;++i) {
            if(!keyframes::readNumericKey(in,c)||!gradientCurveValue(stop,property,c.keys.back().value))return false;
        }
        if(!curves.emplace(std::make_pair(stop,property),std::move(c)).second)return false;
    }
    return !curves.empty();
}
std::string encodeGradientCurves(const GradientCurves &curves) {
    auto o=svgStream();
    for(const auto &entry:curves) {
        o<<entry.first.first<<' '<<entry.first.second<<' '<<entry.second.keys.size()<<' ';
        for(const auto &k:entry.second.keys)keyframes::writeNumericKey(o,k);
    }
    return o.str();
}
bool gradientForNode(const std::string &node,int target,const std::vector<std::string> &defs,GradientData &d) {
    std::string paint;
    if(!shapeAttribute(node,target?"stroke":"fill",paint))return false;
    for(size_t i=0;i<defs.size();++i)if(paint=="url(#ckg"+std::to_string(i)+")")return readGradientDefinition(defs[i],d);
    return false;
}
bool gradientCurvesValid(const std::string &node,const std::vector<std::string> &defs) {
    for(int target=0;target<2;++target) {
        std::string raw;if(!shapeAttribute(node,gradientCurveNames[target],raw))continue;
        GradientData d;GradientCurves curves;
        if(!paintCurveAllowed(shapeTag(node),target?10:6)||!gradientForNode(node,target,defs,d)||!parseGradientCurves(raw,d,curves))return false;
    }
    return true;
}
bool sampleGradientCurves(const std::string &original,double t,const std::vector<std::string> &source,std::vector<std::string> &defs,std::string &sampled) {
    for(int target=0;target<2;++target) {
        std::string raw;
        if(!shapeAttribute(original,gradientCurveNames[target],raw))continue;
        GradientData d;GradientCurves curves;
        if(!gradientForNode(original,target,source,d)||!parseGradientCurves(raw,d,curves))return false;
        // Explicit RGB paint animation takes precedence over gradient animation.
        std::string paint;
        if(!shapeAttribute(sampled,target?"stroke":"fill",paint)||paint.compare(0,8,"url(#ckg")!=0)continue;
        for(const auto &entry:curves) {
            int stop=entry.first.first,property=entry.first.second;
            double value;if(!entry.second.sample(t,value)||!std::isfinite(value))return false;
            if(stop==-1) {
                double v=std::max(0.0,std::min(1.0,value));
                if(d.kind==1&&property>=3){if(d.focus.empty())d.focus={d.geometry[0],d.geometry[1]};d.focus[property-3]=v;}
                else d.geometry[property]=v;
            }
            else {
                size_t k=static_cast<size_t>(stop)*3;
                if(property==0||property==4)d.stops[k+(property==4?2:0)]=std::max(0.0,std::min(1.0,value));
                else {
                    int shift=(3-property)*8,rgb=static_cast<int>(d.stops[k+1]);
                    int channel=static_cast<int>(std::lround(std::max(0.0,std::min(255.0,value))));
                    d.stops[k+1]=(rgb&~(255<<shift))|(channel<<shift);
                }
            }
        }
        const auto &g=d.geometry;
        if((d.kind==0&&g[0]==g[2]&&g[1]==g[3])||(d.kind==1&&g[2]<=0))return false;
        // SVG stop positions remain nondecreasing, even when independent curves cross.
        for(size_t k=3;k<d.stops.size();k+=3)d.stops[k]=std::max(d.stops[k],d.stops[k-3]);
        if(defs.size()>=4096)return false;
        std::string id="ckg"+std::to_string(defs.size());auto o=svgStream();
        if(d.kind==0)o<<"<linearGradient id=\""<<id<<"\" x1=\""<<g[0]<<"\" y1=\""<<g[1]<<"\" x2=\""<<g[2]<<"\" y2=\""<<g[3]<<"\">";
        else {
        o<<"<radialGradient id=\""<<id<<"\" cx=\""<<g[0]<<"\" cy=\""<<g[1]<<"\" r=\""<<g[2]<<"\"";
        if(!d.focus.empty())o<<" fx=\""<<d.focus[0]<<"\" fy=\""<<d.focus[1]<<"\"";
        o<<">";
    }
        for(size_t k=0;k<d.stops.size();k+=3)o<<"<stop offset=\""<<d.stops[k]<<"\" stop-color=\""<<paintAttribute(static_cast<t_CKINT>(d.stops[k+1]))<<"\" stop-opacity=\""<<d.stops[k+2]<<"\"/>";
        o<<(d.kind==0?"</linearGradient>":"</radialGradient>");defs.push_back(o.str());
        if(!nodeHeaderAttribute(sampled,target?"stroke":"fill","url(#"+id+")"))return false;
    }
    return true;
}
bool gradientCurveEdit(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,int target,int stop,int property,const std::string &file,const std::vector<std::string> &defs) {
    size_t i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    auto &node=items[i];
    if(depth+1<path.size()) {
        std::vector<std::string> children;
        if(!groupChildren(node,children)||!gradientCurveEdit(children,path,depth+1,target,stop,property,file,defs))return false;
        node=packGroup(children,node);return true;
    }
    GradientData d;GradientCurves curves;
    if(!paintCurveAllowed(shapeTag(node),target?10:6)||!gradientForNode(node,target,defs,d)||!gradientCurveProperty(d,stop,property))return false;
    std::string raw;
    if(shapeAttribute(node,gradientCurveNames[target],raw)&&!parseGradientCurves(raw,d,curves))return false;
    auto key=std::make_pair(stop,property);
    if(file.empty())curves.erase(key);
    else {
        keyframes::Curve c;if(!keyframes::load(file,c)||c.keys.empty()||c.keys.size()>4096)return false;
        for(const auto &k:c.keys)if(!gradientCurveValue(stop,property,k.value))return false;
        curves[key]=std::move(c);
    }
    raw=encodeGradientCurves(curves);
    return curves.size()<=128&&raw.size()<=1024*1024&&setHeaderAttribute(node,gradientCurveNames[target],raw);
}
const char *maskCurveKeys[]={"data-ck-mask-alpha","data-ck-mask-luminance"};
bool maskCurveSource(const std::string &node,const std::vector<std::string> &masks,std::string &def) {
    std::string ref;
    if(!shapeAttribute(node,"mask",ref))return false;
    for(size_t i=0;i<masks.size();++i)if(ref=="url(#ckm"+std::to_string(i)+")"){def=masks[i];return true;}
    return false;
}
const char *maskMorphPathKey="data-ck-mask-morph-path";
const char *maskMorphCurveKey="data-ck-mask-morph-curve";
bool maskGeometrySource(const std::string &node,const std::vector<std::string> &masks,std::string &def,bool &clip) {
    std::string ref;clip=shapeAttribute(node,"clip-path",ref);
    if(!clip&&!shapeAttribute(node,"mask",ref))return false;
    for(size_t i=0;i<masks.size();++i)if(ref=="url(#ckm"+std::to_string(i)+")"){def=masks[i];return true;}
    return false;
}
bool maskPathData(const std::string &def,std::string &path) {
    auto start=def.find("<path "),end=def.find("/>",start);
    return start!=std::string::npos&&end!=std::string::npos&&shapeAttribute(def.substr(start,end+2-start),"d",path);
}
bool maskMorphValid(const std::string &node,const std::vector<std::string> &masks) {
    std::string target,raw,def,original;
    bool a=shapeAttribute(node,maskMorphPathKey,target),b=shapeAttribute(node,maskMorphCurveKey,raw),clip;
    if(!a&&!b)return true;
    if(a!=b||target.size()>65536||!maskGeometrySource(node,masks,def,clip)||!maskPathData(def,original))return false;
    std::vector<PathSub> x,y;keyframes::Curve c;
    if(!readPathSubs(original,x)||!readPathSubs(target,y)||!compatiblePaths(x,y)||!parseNodeCurve(raw,c))return false;
    for(const auto &k:c.keys)if(!validAlpha(k.value))return false;
    return true;
}
bool interpolatePathData(const std::vector<PathSub> &x,const std::vector<PathSub> &y,double v,std::string &canonical){
    if(!compatiblePaths(x,y)||!std::isfinite(v))return false;
    v=std::max(0.0,std::min(1.0,v));
    auto mix=[v](double a,double b){return (1-v)*a+v*b;};
    auto o=svgStream();
    for(size_t i=0;i<x.size();++i){
        if(i)o<<' ';
        o<<"M "<<mix(x[i].x,y[i].x)<<' '<<mix(x[i].y,y[i].y);
        for(size_t j=0;j<x[i].segments.size();++j){
            const auto &a=x[i].segments[j];const auto &b=y[i].segments[j];o<<' '<<a.cmd;
            for(int k=0;k<segmentArity(a.cmd);++k)o<<' '<<mix(a.v[k],b.v[k]);
        }
        if(x[i].closed)o<<" Z";
    }
    return canonicalPath(o.str(),canonical);
}
const char *pathMorphTargetKey="data-ck-path-morph-target";
const char *pathMorphCurveKey="data-ck-path-morph-curve";
bool pathMorphValid(const std::string &node){
    std::string target,raw,source;
    bool a=shapeAttribute(node,pathMorphTargetKey,target),b=shapeAttribute(node,pathMorphCurveKey,raw);
    if(!a&&!b)return true;
    if(a!=b||shapeTag(node)!="path"||target.size()>65536||!shapeAttribute(node,"d",source))return false;
    std::vector<PathSub> x,y;keyframes::Curve c;
    if(!readPathSubs(source,x)||!readPathSubs(target,y)||!compatiblePaths(x,y)||!parseNodeCurve(raw,c))return false;
    for(const auto &k:c.keys)if(!validAlpha(k.value))return false;
    return true;
}
const char *motionPathKey="data-ck-motion-path";
const char *motionCurveKey="data-ck-motion-curve";
const char *motionOptionsKey="data-ck-motion-options";
bool motionData(const std::string &node,std::vector<PathPoint> &points,std::vector<double> &lengths,keyframes::Curve &curve,int &orient,bool &active){
    std::string path,raw,options;
    bool a=shapeAttribute(node,motionPathKey,path),b=shapeAttribute(node,motionCurveKey,raw),c=shapeAttribute(node,motionOptionsKey,options);
    active=a||b||c;if(!active)return true;
    if(!a||!b||!c||path.size()>65536||options.size()>32)return false;
    int samples;
    std::istringstream in(options);in.imbue(std::locale::classic());
    if(!(in>>orient>>samples)||(orient!=0&&orient!=1)||samples<2||samples>128)return false;
    in>>std::ws;if(!in.eof())return false;
    std::vector<PathSub> subs;
    if(!readPathSubs(path,subs)||subs.size()!=1||!sampledPath(subs[0],samples,points,lengths)||!parseNodeCurve(raw,curve))return false;
    for(const auto &k:curve.keys)if(!validAlpha(k.value))return false;
    return true;
}
bool motionValid(const std::string &node){
    std::vector<PathPoint> points;std::vector<double> lengths;keyframes::Curve c;int orient;bool active;
    return motionData(node,points,lengths,c,orient,active);
}
bool sampleMotion(const std::string &original,double time,std::string &node){
    std::vector<PathPoint> points;std::vector<double> lengths;keyframes::Curve c;int orient;bool active;
    if(!motionData(original,points,lengths,c,orient,active))return false;
    if(!active)return true;
    double v;if(!c.sample(time,v)||!std::isfinite(v))return false;
    double d=std::max(0.0,std::min(1.0,v))*lengths.back();
    auto p=pointAt(points,lengths,d);
    if(!coord(p[0])||!coord(p[1]))return false;
    auto o=svgStream();o<<"translate("<<p[0]<<' '<<p[1]<<")";
    if(orient){
        size_t k=static_cast<size_t>(std::upper_bound(lengths.begin(),lengths.end(),d)-lengths.begin());
        k=std::max(size_t(1),std::min(k,points.size()-1));
        double angle=std::atan2(points[k][1]-points[k-1][1],points[k][0]-points[k-1][0])*180.0/3.14159265358979323846;
        o<<" rotate("<<angle<<")";
    }
    std::string previous;if(shapeAttribute(node,"transform",previous))o<<' '<<previous;
    return nodeHeaderAttribute(node,"transform",o.str());
}
bool editMotion(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,const std::string &trajectory,const std::string &raw,const std::string &options){
    size_t i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    auto &node=items[i];
    if(depth+1<path.size()){
        std::vector<std::string> children;
        if(!groupChildren(node,children)||!editMotion(children,path,depth+1,trajectory,raw,options))return false;
        node=packGroup(children,node);return true;
    }
    if(hasLockedLayer(node))return false;
    return setHeaderAttribute(node,motionPathKey,trajectory)&&setHeaderAttribute(node,motionCurveKey,raw)&&setHeaderAttribute(node,motionOptionsKey,options)&&motionValid(node);
}
bool samplePathMorph(const std::string &original,double time,std::string &node){
    std::string target,raw,source,canonical;
    if(!pathMorphValid(original))return false;
    if(!shapeAttribute(original,pathMorphTargetKey,target))return true;
    if(!shapeAttribute(original,pathMorphCurveKey,raw)||!shapeAttribute(node,"d",source))return false;
    std::vector<PathSub> x,y;keyframes::Curve c;double v;
    if(!readPathSubs(source,x)||!readPathSubs(target,y)||!parseNodeCurve(raw,c)||!c.sample(time,v)||
       !interpolatePathData(x,y,v,canonical))return false;
    return erasePrimitive(node)&&eraseNodeModes(node)&&replaceAttribute(node,"d",canonical);
}
bool editPathMorph(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,const std::string &target,const std::string &raw){
    size_t i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    auto &node=items[i];
    if(depth+1<path.size()){
        std::vector<std::string> children;
        if(!groupChildren(node,children)||!editPathMorph(children,path,depth+1,target,raw))return false;
        node=packGroup(children,node);return true;
    }
    if(shapeTag(node)!="path")return false;
    return setHeaderAttribute(node,pathMorphTargetKey,target)&&setHeaderAttribute(node,pathMorphCurveKey,raw)&&pathMorphValid(node);
}
bool sampleMaskMorph(const std::string &original,double time,const std::vector<std::string> &source,std::vector<std::string> &masks,std::string &node) {
    std::string target,raw;
    bool a=shapeAttribute(original,maskMorphPathKey,target),b=shapeAttribute(original,maskMorphCurveKey,raw);
    if(!a&&!b)return true;
    if(a!=b)return false;
    // Read the already sampled mask, so paint curves and morphing compose.
    std::string def,from;bool clip;
    if(!maskGeometrySource(node,masks,def,clip)||!maskPathData(def,from))return false;
    std::vector<PathSub> x,y;keyframes::Curve c;double v;
    if(!readPathSubs(from,x)||!readPathSubs(target,y)||!compatiblePaths(x,y)||!parseNodeCurve(raw,c)||!c.sample(time,v)||!std::isfinite(v))return false;
    std::string canonical;
    if(!interpolatePathData(x,y,v,canonical)||masks.size()>=4096)return false;
    auto start=def.find("<path "),end=def.find("/>",start);
    auto path=def.substr(start,end+2-start);
    if(!replaceAttribute(path,"d",canonical))return false;
    def.replace(start,end+2-start,path);
    auto id="ckm"+std::to_string(masks.size());
    if(!replaceAttribute(def,"id",id)||!nodeHeaderAttribute(node,clip?"clip-path":"mask","url(#"+id+")"))return false;
    masks.push_back(std::move(def));return true;
}
bool editMaskMorph(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,const std::string &target,const std::string &raw,const std::vector<std::string> &masks) {
    auto i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    auto &node=items[i];
    if(depth+1<path.size()) {
        std::vector<std::string> children;
        if(!groupChildren(node,children)||!editMaskMorph(children,path,depth+1,target,raw,masks))return false;
        node=packGroup(children,node);return true;
    }
    if(!setHeaderAttribute(node,maskMorphPathKey,target)||!setHeaderAttribute(node,maskMorphCurveKey,raw))return false;
    return maskMorphValid(node,masks);
}
bool maskCurvesValid(const std::string &node,const std::vector<std::string> &masks) {
    for(int k=0;k<2;++k) {
        std::string raw,def;
        if(!shapeAttribute(node,maskCurveKeys[k],raw))continue;
        keyframes::Curve c;
        if(!maskCurveSource(node,masks,def)||!parseNodeCurve(raw,c)||
           (k==1&&def.find("<rect ")!=std::string::npos))return false;
        for(const auto &key:c.keys)if(!validAlpha(key.value))return false;
    }
    return true;
}
bool sampleMaskCurves(const std::string &original,double time,const std::vector<std::string> &source,std::vector<std::string> &masks,std::string &node) {
    std::string def;bool active=false;
    for(int k=0;k<2;++k) {
        std::string raw;
        if(!shapeAttribute(original,maskCurveKeys[k],raw))continue;
        if(!active&&!maskCurveSource(original,source,def))return false;
        active=true;
        keyframes::Curve c;double v;
        if(!parseNodeCurve(raw,c)||!c.sample(time,v)||!std::isfinite(v))return false;
        v=std::max(0.0,std::min(1.0,v));
        auto start=def.find("<path "),end=def.find("/>",start);
        if(start==std::string::npos||end==std::string::npos)return false;
        auto path=def.substr(start,end+2-start);
        if(k==1&&def.find("<rect ")!=std::string::npos)return false;
        auto rgb=static_cast<t_CKINT>(std::lround(v*255));
        if(!replaceAttribute(path,k==0?"fill-opacity":"fill",k==0?numberAttribute(v):paintAttribute(rgb*65793)))return false;
        def.replace(start,end+2-start,path);
    }
    if(!active)return true;
    if(masks.size()>=4096)return false;
    auto id="ckm"+std::to_string(masks.size());
    if(!replaceAttribute(def,"id",id)||!nodeHeaderAttribute(node,"mask","url(#"+id+")"))return false;
    masks.push_back(std::move(def));return true;
}
bool editMaskCurve(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,int property,const std::string &raw,const std::vector<std::string> &masks) {
    auto i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    auto &node=items[i];
    if(depth+1<path.size()) {
        std::vector<std::string> children;
        if(!groupChildren(node,children)||!editMaskCurve(children,path,depth+1,property,raw,masks))return false;
        node=packGroup(children,node);return true;
    }
    if(!setHeaderAttribute(node,maskCurveKeys[property],raw))return false;
    return maskCurvesValid(node,masks);
}
const char *modifierKey="data-ck-modifiers";
const char *modifierCurveKey="data-ck-modifier-curves";
using ModifierCurves=std::map<std::pair<int,int>,keyframes::Curve>;
bool parseModifierCurves(const std::string &raw,ModifierCurves &curves) {
    if(raw.size()>1024*1024)return false;
    std::istringstream in(raw);in.imbue(std::locale::classic());
    while(true){
        in>>std::ws;if(in.eof())return true;
        int index,property,count;
        if(!(in>>index>>property>>count)||index<0||index>=16||property<0||property>2||count<1||count>65536)return false;
        keyframes::Curve c;
        for(int i=0;i<count;++i){
            if(!keyframes::readNumericKey(in,c)||!coord(c.keys.back().value))return false;
        }
        if(!curves.emplace(std::make_pair(index,property),std::move(c)).second)return false;
    }
}
bool modifierValueValid(int kind,int property,double v){
    if(!std::isfinite(v)||!coord(v))return false;
    if(kind==0)return property==2||(v>=0&&v<=1);
    if(kind==1)return property==0?v>=0:property==1&&v>=1&&v<=1024;
    if(kind==2)return property==0||(property==1&&v>=1&&v<=1000000);
    return kind==3&&property==0;
}
bool resolveModifierCurves(const std::string &raw,const ModifierCurves &curves,double time,std::string &resolved){
    std::istringstream in(raw);in.imbue(std::locale::classic());
    auto o=svgStream();o<<std::setprecision(17);
    size_t used=0;int index=0;
    while(true){
        in>>std::ws;if(in.eof())break;
        int kind,samples;double v[3];
        if(index>=16||!(in>>kind>>v[0]>>v[1]>>v[2]>>samples))return false;
        for(int p=0;p<3;++p){
            auto it=curves.find({index,p});
            if(it==curves.end())continue;
            ++used;
            for(const auto &k:it->second.keys)if(!modifierValueValid(kind,p,k.value))return false;
            if(!it->second.sample(time,v[p])||!modifierValueValid(kind,p,v[p]))return false;
            if(kind==1&&p==1)v[p]=std::round(v[p]);
        }
        o<<kind<<' '<<v[0]<<' '<<v[1]<<' '<<v[2]<<' '<<samples<<' ';
        ++index;
    }
    resolved=o.str();return used==curves.size()&&index>0;
}
bool evaluateModifiers(const std::string &raw,const std::string &input,std::string &output) {
    if(raw.empty()||raw.size()>65536)return false;
    std::vector<PathSub> subs;
    if(!readPathSubs(input,subs))return false;
    std::istringstream in(raw);in.imbue(std::locale::classic());
    int count=0;
    while(true) {
        in>>std::ws;if(in.eof())break;
        int kind,samples;double a,b,c;
        if(++count>16||!(in>>kind>>a>>b>>c>>samples)||!std::isfinite(a)||!std::isfinite(b)||!std::isfinite(c)||samples<2||samples>128)return false;
        std::vector<PathSub> result;bool ok=false;
        if(kind==0)ok=applytrimModifier(subs,a,b,c,samples,result);
        else if(kind==1&&b>=1&&b<=1024&&std::floor(b)==b&&c==0)ok=applyzigzagModifier(subs,a,static_cast<int>(b),samples,result);
        else if(kind==2&&c==0)ok=applyoffsetModifier(subs,a,b,samples,result);
        else if(kind==3&&b==0&&c==0)ok=applyinflateModifier(subs,a,samples,result);
        if(!ok)return false;
        size_t segments=0;for(const auto &sub:result)segments+=sub.segments.size();
        if(segments>4096||result.size()>4096)return false;
        subs=std::move(result);
    }
    auto o=svgStream();
    for(const auto &sub:subs) {
        if(o.tellp()>0)o<<' ';
        o<<"M "<<sub.x<<' '<<sub.y;
        for(const auto &seg:sub.segments){o<<' '<<seg.cmd;for(int k=0;k<segmentArity(seg.cmd);++k)o<<' '<<seg.v[k];}
        if(sub.closed)o<<" Z";
    }
    return count>0&&canonicalPath(o.str(),output);
}
bool sampleModifiers(const std::string &original,double time,std::string &node) {
    std::string raw,input,output,animation;
    bool animated=shapeAttribute(original,modifierCurveKey,animation);
    if(!shapeAttribute(original,modifierKey,raw))return !animated;
    if(animated){
        ModifierCurves curves;std::string resolved;
        if(!parseModifierCurves(animation,curves)||!resolveModifierCurves(raw,curves,time,resolved))return false;
        raw=std::move(resolved);
    }
    return shapeTag(node)=="path"&&shapeAttribute(node,"d",input)&&evaluateModifiers(raw,input,output)&&
           erasePrimitive(node)&&eraseNodeModes(node)&&replaceAttribute(node,"d",output);
}
bool editModifiers(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,const std::string &raw) {
    size_t i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    auto &node=items[i];
    if(depth+1<path.size()){
        std::vector<std::string> children;
        if(!groupChildren(node,children)||!editModifiers(children,path,depth+1,raw))return false;
        node=packGroup(children,node);return true;
    }
    std::string input,output;
    if(shapeTag(node)!="path"||(!raw.empty()&&(!shapeAttribute(node,"d",input)||!evaluateModifiers(raw,input,output))))return false;
    return setHeaderAttribute(node,modifierKey,raw)&&setHeaderAttribute(node,modifierCurveKey,"");
}
bool editModifierCurve(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,int index,int property,const std::string &file){
    size_t i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    auto &node=items[i];
    if(depth+1<path.size()){
        std::vector<std::string> children;
        if(!groupChildren(node,children)||!editModifierCurve(children,path,depth+1,index,property,file))return false;
        node=packGroup(children,node);return true;
    }
    std::string raw,animation,resolved;
    if(shapeTag(node)!="path"||!shapeAttribute(node,modifierKey,raw))return false;
    ModifierCurves curves;
    if(shapeAttribute(node,modifierCurveKey,animation)&&!parseModifierCurves(animation,curves))return false;
    if(file.empty())curves.erase({index,property});
    else{
        keyframes::Curve c;
        if(!keyframes::load(file,c)||c.keys.empty()||c.keys.size()>65536)return false;
        curves[{index,property}]=std::move(c);
    }
    if(!resolveModifierCurves(raw,curves,0,resolved))return false;
    auto o=svgStream();o<<std::setprecision(17);
    for(const auto &entry:curves){
        o<<entry.first.first<<' '<<entry.first.second<<' '<<entry.second.keys.size()<<' ';
        for(const auto &k:entry.second.keys)keyframes::writeNumericKey(o,k);
    }
    if(o.str().size()>1024*1024||!setHeaderAttribute(node,modifierCurveKey,o.str()))return false;
    auto sampled=node;return sampleModifiers(node,0,sampled);
}
const char *repeaterKey="data-ck-repeater";
const char *repeaterCurveKeys[]={"data-ck-repeat-count","data-ck-repeat-x","data-ck-repeat-y","data-ck-repeat-angle","data-ck-repeat-sx","data-ck-repeat-sy","data-ck-repeat-ax","data-ck-repeat-ay"};
int repeaterCurveProperty(const std::string &key){
    for(int i=0;i<8;++i)if(key==repeaterCurveKeys[i])return i;
    return -1;
}
bool repeaterCurveValueValid(int property,double value){
    if(!coord(value))return false;
    if(property==0)return value>=0&&value<=255;
    if(property==4||property==5)return value!=0;
    return true;
}
bool validRepeaterCurve(int property,const keyframes::Curve &curve){
    for(const auto &k:curve.keys)if(!repeaterCurveValueValid(property,k.value))return false;
    return !curve.keys.empty();
}
bool repeaterMatrix(const double *v,int k,ShapeMatrix &m){
    double sx=std::pow(v[3],static_cast<double>(k)),sy=std::pow(v[4],static_cast<double>(k));
    double angle=std::remainder(v[2]*k,360.0)*3.14159265358979323846/180.0;
    double co=std::cos(angle),si=std::sin(angle);
    m={{co*sx,si*sx,-si*sy,co*sy,0,0}};
    m[4]=v[5]+k*v[0]-m[0]*v[5]-m[2]*v[6];
    m[5]=v[6]+k*v[1]-m[1]*v[5]-m[3]*v[6];
    return validTransform(m);
}
bool parseRepeater(const std::string &raw,int &copies,double *v){
    if(raw.size()>1024)return false;
    std::istringstream in(raw);in.imbue(std::locale::classic());
    if(!(in>>copies)||copies<1||copies>255)return false;
    for(int k=0;k<7;++k)if(!(in>>v[k])||!coord(v[k]))return false;
    in>>std::ws;if(!in.eof()||v[3]==0||v[4]==0)return false;
    for(int k=1;k<=copies;++k){ShapeMatrix m;if(!repeaterMatrix(v,k,m))return false;}
    return true;
}
bool sampleRepeater(const std::string &node,double t,int &copies,double *v){
    std::string raw;
    if(!shapeAttribute(node,repeaterKey,raw)||!parseRepeater(raw,copies,v))return false;
    for(int k=0;k<8;++k){
        if(!shapeAttribute(node,repeaterCurveKeys[k],raw))continue;
        keyframes::Curve c;double value;
        if(!parseNodeCurve(raw,c)||!validRepeaterCurve(k,c)||!c.sample(t,value)||!repeaterCurveValueValid(k,value))return false;
        if(k==0)copies=static_cast<int>(std::round(value));else v[k-1]=value;
    }
    for(int k=1;k<=copies;++k){ShapeMatrix m;if(!repeaterMatrix(v,k,m))return false;}
    return true;
}
bool repeaterCurvesValid(const std::string &node){
    std::string raw;
    bool active=shapeAttribute(node,repeaterKey,raw);
    for(int k=0;k<8;++k)if(shapeAttribute(node,repeaterCurveKeys[k],raw)){
        keyframes::Curve c;
        if(!active||!parseNodeCurve(raw,c)||!validRepeaterCurve(k,c))return false;
    }
    if(!active)return true;
    int copies;double v[7];return sampleRepeater(node,0,copies,v);
}
bool editRepeaterCurve(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,int property,const std::string &raw){
    size_t i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    auto &node=items[i];
    if(depth+1<path.size()){
        std::vector<std::string> children;
        if(!groupChildren(node,children)||!editRepeaterCurve(children,path,depth+1,property,raw))return false;
        node=packGroup(children,node);return true;
    }
    std::string base;
    if(hasLockedLayer(node)||!shapeAttribute(node,repeaterKey,base))return false;
    return setHeaderAttribute(node,repeaterCurveKeys[property],raw)&&repeaterCurvesValid(node);
}
bool editRepeater(std::vector<std::string> &items,const std::vector<t_CKINT> &path,size_t depth,const std::string &raw){
    size_t i=static_cast<size_t>(path[depth]);
    if(i>=items.size()||ownLockedLayer(items[i]))return false;
    auto &node=items[i];
    if(depth+1<path.size()){
        std::vector<std::string> children;
        if(!groupChildren(node,children)||!editRepeater(children,path,depth+1,raw))return false;
        node=packGroup(children,node);return true;
    }
    if(hasLockedLayer(node))return false;
    if(!setHeaderAttribute(node,repeaterKey,raw))return false;
    for(const auto *key:repeaterCurveKeys)if(!setHeaderAttribute(node,key,""))return false;
    return true;
}
bool sampleNode(const VectorImageState *p,const std::string &original,double t,size_t depth,size_t &budget,std::string &out,std::vector<std::string> &defs,std::vector<std::string> &masks) {
    if(depth>300||++budget>65536||!std::isfinite(t)||std::abs(t)>1e15) return false;
    std::string repeatRaw;
    if(shapeAttribute(original,repeaterKey,repeatRaw)){
        int copies;double v[7];
        if(!sampleRepeater(original,t,copies,v))return false;
        auto source=original;
        if(!setHeaderAttribute(source,repeaterKey,""))return false;
        for(const auto *key:repeaterCurveKeys)if(!setHeaderAttribute(source,key,""))return false;
        std::string fragment;size_t before=budget;
        if(!sampleNode(p,source,t,depth+1,budget,fragment,defs,masks))return false;
        if(fragment.empty())return true;
        if(copies==0){if(fragment.size()>16*1024*1024-out.size())return false;out+=fragment;return true;}
        size_t cost=budget-before;
        if(cost> (65536-budget)/static_cast<size_t>(copies))return false;
        budget+=cost*static_cast<size_t>(copies);
        if(fragment.size()>(16*1024*1024-out.size())/static_cast<size_t>(copies+1))return false;
        out+=fragment;
        for(int k=1;k<=copies;++k){
            ShapeMatrix m;if(!repeaterMatrix(v,k,m))return false;
            auto o=svgStream();o<<"<g transform=\"matrix(";
            for(size_t j=0;j<m.size();++j){if(j)o<<' ';o<<m[j];}
            o<<")\">";
            auto header=o.str();
            if(header.size()+fragment.size()+4>16*1024*1024-out.size())return false;
            out+=header;out+=fragment;out+="</g>";
        }
        return true;
    }
    std::string node;
    if(!sampleCurves(original,t,node)||!sampleGradientCurves(original,t,p->gradients,defs,node)||!sampleMaskCurves(original,t,p->masks,masks,node)||!sampleMaskMorph(original,t,p->masks,masks,node)||!samplePathMorph(original,t,node)||!sampleModifiers(original,t,node)||!sampleMotion(original,t,node)) return false;
    auto tag=shapeTag(node);
    if(tag=="g") {
        if(layerNode(node)) {
            std::array<double,3> v;
            if(!temporalValues(node,false,v)) return false;
            if(t<v[0]||(v[1]>=0&&t>=v[1])) return true;
        }
        std::vector<std::string> children;
        if(!groupChildren(node,children)) return false;
        out+=node.substr(0,node.find('>')+1);
        for(const auto &child:children) if(!sampleNode(p,child,t,depth+1,budget,out,defs,masks)) return false;
        out+="</g>";
    } else if(tag=="use") {
        std::array<double,3> v; std::string href,transform;
        if(!temporalValues(node,true,v)||!shapeAttribute(node,"xlink:href",href)) return false;
        double local=(t-v[0])*v[1];
        if(!std::isfinite(local)) return false;
        if(local<0||(v[2]>=0&&local>=v[2])) return true;
        size_t id=0;
        for(;id<p->compositions.size();++id) if(href=="#ckc"+std::to_string(id)) break;
        if(id==p->compositions.size()) return false;
        std::vector<std::string> children;
        if(!groupChildren(p->compositions[id],children)) return false;
        out+="<g";
        if(shapeAttribute(node,"transform",transform)) out+=" transform=\""+transform+"\"";
        std::string opacity;
        if(shapeAttribute(node,"opacity",opacity)) out+=" opacity=\""+opacity+"\"";
        out+=">";
        for(const auto &child:children) if(!sampleNode(p,child,local,depth+1,budget,out,defs,masks)) return false;
        out+="</g>";
    } else out+=node;
    return out.size()<=16*1024*1024;
}
Handle sampledHandle(const VectorImageState *p,double t) {
    if(!p||!p->canvasW||!std::isfinite(t)||t<0||t>1e9) return Handle(nullptr,g_object_unref);
    std::vector<std::string> items; auto defs=p->gradients;auto masks=p->masks;size_t budget=0,total=0;
    for(const auto &node:p->shapes) {
        std::string out;
        if(!sampleNode(p,node,t,0,budget,out,defs,masks)||out.size()>16*1024*1024-total) return Handle(nullptr,g_object_unref);
        total+=out.size(); if(!out.empty()) items.push_back(std::move(out));
    }
    auto svg=VectorImageState::document(p->canvasW,p->canvasH,items,defs,masks,{});
    if(svg.empty()) return Handle(nullptr,g_object_unref);
    return Handle(rsvg_handle_new_from_data(reinterpret_cast<const guint8 *>(svg.data()),svg.size(),nullptr),g_object_unref);
}
}
CK_DLL_MFUN(vector_image_set_path_modifiers) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||!params||!hierarchyPath(a,API,path))return;
        auto n=API->object->array_float_size(params);
        if(n%5||n>80)return;
        auto o=svgStream();o<<std::setprecision(17);
        for(size_t k=0;k<n;++k){
            double v=API->object->array_float_get_idx(params,k);
            if(!std::isfinite(v))return;
            if(k%5==0||k%5==4){if(v!=std::floor(v)||v<0||v>128)return;o<<static_cast<int>(v)<<' ';}
            else o<<v<<' ';
        }
        auto next=p->shapes;
        if(editModifiers(next,path,0,o.str()))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_set_modifier_curve) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto index=GET_NEXT_INT(ARGS),property=GET_NEXT_INT(ARGS);
        auto file=GET_NEXT_STRING_SAFE(ARGS);
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||index<0||index>=16||property<0||property>2||!hierarchyPath(a,API,path))return;
        auto next=p->shapes;
        if(editModifierCurve(next,path,0,static_cast<int>(index),static_cast<int>(property),file))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_set_motion_path) {
    RETURN->v_int=0;try{
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto trajectory=GET_NEXT_STRING_SAFE(ARGS),file=GET_NEXT_STRING_SAFE(ARGS);
        auto orient=GET_NEXT_INT(ARGS),samples=GET_NEXT_INT(ARGS);
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||trajectory.empty()!=file.empty()||orient<0||orient>1||samples<2||samples>128)return;
        std::string canonical,raw,options;
        if(!file.empty()){
            if(trajectory.size()>65536||!canonicalPath(trajectory,canonical)||canonical.size()>65536)return;
            keyframes::Curve c;if(!keyframes::load(file,c))return;
            auto o=svgStream();o<<std::setprecision(17);
            for(const auto &k:c.keys){if(!validAlpha(k.value))return;keyframes::writeNumericKey(o,k);}
            raw=o.str();if(raw.size()>1024*1024)return;
            options=std::to_string(orient)+" "+std::to_string(samples);
        }
        auto next=p->shapes;
        if(editMotion(next,path,0,canonical,raw,options))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_set_path_morph_curve) {
    RETURN->v_int=0;try{
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto target=GET_NEXT_STRING_SAFE(ARGS),file=GET_NEXT_STRING_SAFE(ARGS);
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||target.empty()!=file.empty())return;
        std::string canonical,raw;
        if(!file.empty()){
            if(target.size()>65536||!canonicalPath(target,canonical)||canonical.size()>65536)return;
            keyframes::Curve c;if(!keyframes::load(file,c)||c.keys.empty())return;
            auto o=svgStream();o<<std::setprecision(17);
            for(const auto &k:c.keys){if(!validAlpha(k.value))return;keyframes::writeNumericKey(o,k);}
            raw=o.str();if(raw.size()>1024*1024)return;
        }
        auto next=p->shapes;
        if(editPathMorph(next,path,0,canonical,raw))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_set_mask_morph) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto target=GET_NEXT_STRING_SAFE(ARGS),file=GET_NEXT_STRING_SAFE(ARGS);
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||!hierarchyPath(a,API,path)||target.empty()!=file.empty())return;
        std::string canonical,raw;
        if(!file.empty()) {
            if(target.size()>65536||!canonicalPath(target,canonical)||canonical.size()>65536)return;
            keyframes::Curve c;if(!keyframes::load(file,c)||c.keys.empty())return;
            auto o=svgStream();o<<std::setprecision(17);
            for(const auto &k:c.keys){if(!validAlpha(k.value))return;keyframes::writeNumericKey(o,k);}
            raw=o.str();if(raw.size()>1024*1024)return;
        }
        auto next=p->shapes;
        if(editMaskMorph(next,path,0,canonical,raw,p->masks))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_set_mask_curve) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto property=GET_NEXT_INT(ARGS);auto file=GET_NEXT_STRING_SAFE(ARGS);
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||property<0||property>1||!hierarchyPath(a,API,path))return;
        std::string raw;
        if(!file.empty()) {
            keyframes::Curve c;if(!keyframes::load(file,c))return;
            auto o=svgStream();o<<std::setprecision(17);
            for(const auto &k:c.keys){if(!validAlpha(k.value))return;keyframes::writeNumericKey(o,k);}
            raw=o.str();if(raw.size()>1024*1024)return;
        }
        auto next=p->shapes;
        if(editMaskCurve(next,path,0,static_cast<int>(property),raw,p->masks))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_set_gradient_curve) {
    RETURN->v_int=0;try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto target=GET_NEXT_INT(ARGS),stop=GET_NEXT_INT(ARGS),property=GET_NEXT_INT(ARGS);
        auto file=GET_NEXT_STRING_SAFE(ARGS);std::vector<t_CKINT> path;
        if(!p||!p->canvasW||target<0||target>1||stop< -1||stop>255||property<0||property>4||!hierarchyPath(a,API,path))return;
        auto next=p->shapes;
        if(gradientCurveEdit(next,path,0,static_cast<int>(target),static_cast<int>(stop),static_cast<int>(property),file,p->gradients))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...) {}
}
CK_DLL_MFUN(vector_image_set_node_curve) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto property=GET_NEXT_INT(ARGS);
        auto file=GET_NEXT_STRING_SAFE(ARGS);
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||property<0||property>=curveCount||!hierarchyPath(a,API,path)) return;
        std::string raw;
        if(!file.empty()) {
            keyframes::Curve curve;
            if(!keyframes::load(file,curve)) return;
            auto o=svgStream(); o<<std::setprecision(17);
            for(const auto &k:curve.keys) {
                if(!curveValueValid(static_cast<int>(property),k.value)) return;
                keyframes::writeNumericKey(o,k);
            }
            raw=o.str(); if(raw.size()>1024*1024) return;
        }
        auto next=p->shapes;
        if(curveEdit(next,path,0,static_cast<int>(property),raw))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_set_node_time) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS);
        std::array<double,3> v;
        for(auto &x:v) x=GET_NEXT_FLOAT(ARGS);
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||(kind!=0&&kind!=1)||!hierarchyPath(a,API,path)) return;
        auto next=p->shapes;
        if(temporalEdit(next,path,0,kind==1,v)) RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_get_node_time) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS);
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path; std::string node; std::array<double,3> v;
        if(!p||!p->canvasW||(kind!=0&&kind!=1)||!out||API->object->array_float_size(out)!=3||
           !hierarchyPath(a,API,path)||!nodeAt(p->shapes,path,0,node)||
           (kind==1?shapeTag(node)!="use":!layerNode(node))||!temporalValues(node,kind==1,v)) return;
        for(size_t i=0;i<3;++i) API->object->array_float_set_idx(out,i,v[i]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_repeat_timed_instance) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto count=GET_NEXT_INT(ARGS); double spacing=GET_NEXT_FLOAT(ARGS);
        std::vector<t_CKINT> path; std::string node; std::array<double,3> v;
        if(!p||!p->canvasW||count<1||count>4095||!std::isfinite(spacing)||
           !hierarchyPath(a,API,path)||!nodeAt(p->shapes,path,0,node)||shapeTag(node)!="use"||
           !temporalValues(node,true,v)) return;
        auto next=p->shapes;
        auto position=path.back()+1; path.pop_back();
        double start=v[0];
        for(t_CKINT k=0;k<count;++k) {
            auto copy=node; v[0]=start+spacing*(k+1);
            if(!setTemporalHeader(copy,true,v)||!insertHierarchy(next,path,0,position+k,copy)) return;
        }
        if(p->replaceShapes(p->canvasW,p->canvasH,std::move(next))) RETURN->v_int=count;
    } catch(...) {}
}

// GLX-13: materialize progressive copies in document coordinates.
CK_DLL_MFUN(vector_image_set_repeater) {
    RETURN->v_int=0;try{
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto copies=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||!params||copies<0||copies>255||!hierarchyPath(a,API,path))return;
        auto n=API->object->array_float_size(params);
        if((copies==0&&n!=0)||(copies>0&&n!=7))return;
        std::string raw;
        if(copies){
            auto o=svgStream();o<<std::setprecision(17)<<copies;
            for(int k=0;k<7;++k)o<<' '<<API->object->array_float_get_idx(params,k);
            raw=o.str();int count;double v[7];if(!parseRepeater(raw,count,v))return;
        }
        auto next=p->shapes;
        if(editRepeater(next,path,0,raw))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_set_repeater_curve) {
    RETURN->v_int=0;try{
        auto *p=vectorState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto property=GET_NEXT_INT(ARGS);auto file=GET_NEXT_STRING_SAFE(ARGS);
        std::vector<t_CKINT> path;
        if(!p||!p->canvasW||property<0||property>7||!hierarchyPath(a,API,path))return;
        std::string raw;
        if(!file.empty()){
            keyframes::Curve c;
            if(!keyframes::load(file,c)||!validRepeaterCurve(static_cast<int>(property),c))return;
            auto o=svgStream();o<<std::setprecision(17);
            for(const auto &k:c.keys)keyframes::writeNumericKey(o,k);
            raw=o.str();if(raw.size()>1024*1024)return;
        }
        auto next=p->shapes;
        if(editRepeaterCurve(next,path,0,static_cast<int>(property),raw))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_repeat_shape) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API); auto index=GET_NEXT_INT(ARGS),copies=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *s=shapeAt(p,index);
        if(!s||copies<1||copies>4095||!params||API->object->array_float_size(params)!=7||
           static_cast<size_t>(copies)>4096-p->shapes.size()) return;
        double v[7];
        for(int k=0;k<7;++k) {
            v[k]=API->object->array_float_get_idx(params,k);
            if(!coord(v[k])) return;
        }
        // dx,dy,rotation degrees,scale ratios x/y,anchor x/y.
        if(v[3]==0||v[4]==0) return;
        auto next=p->shapes;
        std::vector<std::string> generated;
        for(t_CKINT k=1;k<=copies;++k) {
            ShapeMatrix m;if(!repeaterMatrix(v,static_cast<int>(k),m))return;
            auto item=*s;
            if(!transformSubtree(item,m)) return;
            generated.push_back(std::move(item));
        }
        next.insert(next.begin()+index+1,generated.begin(),generated.end());
        if(p->replaceShapes(p->canvasW,p->canvasH,std::move(next))) RETURN->v_int=copies;
    } catch(...) {}
}

CK_DLL_MFUN(vector_image_duplicate_shape) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto *s=shapeAt(p,i);
        if(!s||hasLockedLayer(*s)||p->shapes.size()>=4096) return;
        auto next=p->shapes; auto copy=*s;
        next.insert(next.begin()+i+1,std::move(copy));
        if(p->replaceShapes(p->canvasW,p->canvasH,std::move(next))) RETURN->v_int=i+1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_move_shape) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto from=GET_NEXT_INT(ARGS),to=GET_NEXT_INT(ARGS);
        if(!shapeAt(p,from)||!shapeAt(p,to)||hasLockedLayer(p->shapes[from])) return;
        if(from==to) { RETURN->v_int=1; return; }
        auto next=p->shapes; auto item=std::move(next[from]);
        next.erase(next.begin()+from); next.insert(next.begin()+to,std::move(item));
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_group_shapes) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API); auto first=GET_NEXT_INT(ARGS),count=GET_NEXT_INT(ARGS);
        if(!shapeAt(p,first)||count<2||static_cast<uint64_t>(count)>p->shapes.size()-first) return;
        std::string group="<g>";
        for(t_CKINT k=0;k<count;++k) { if(hasLockedLayer(p->shapes[first+k])) return; group+=p->shapes[first+k]; }
        group+="</g>";
        auto next=p->shapes;
        next.erase(next.begin()+first,next.begin()+first+count);
        next.insert(next.begin()+first,std::move(group));
        if(p->replaceShapes(p->canvasW,p->canvasH,std::move(next))) RETURN->v_int=first;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_group_size) {
    RETURN->v_int=-1;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        std::vector<std::string> children;
        if(s&&groupChildren(*s,children)) RETURN->v_int=static_cast<t_CKINT>(children.size());
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_ungroup_shape) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto *s=shapeAt(p,i); std::vector<std::string> children;
        if(!s||hasLockedLayer(*s)||!groupChildren(*s,children)) return;
        std::string local;
        if(shapeAttribute(*s,"transform",local)) {
            ShapeMatrix parent;
            if(!readLocalTransform(*s,parent)||!validTransform(parent))return;
            // Animated child matrices cannot in general be baked without changing their order.
            for(const auto *key:curveNames)if(s->find(std::string(" ")+key+"=\"")!=std::string::npos)return;
            for(auto &child:children) {
                ShapeMatrix m;
                if(!readLocalTransform(child,m)||!writeLocalTransform(child,multiplyTransform(parent,m)))return;
            }
        }
        auto next=p->shapes;
        next.erase(next.begin()+i);
        next.insert(next.begin()+i,children.begin(),children.end());
        if(p->replaceShapes(p->canvasW,p->canvasH,std::move(next))) RETURN->v_int=static_cast<t_CKINT>(children.size());
    } catch(...) {}
}
namespace {
// Strict editable subset. Never adopt arbitrary XML into the generated-shape
// string representation; normalize only whitelisted elements and attributes.
// Bounded embedded PNG resources. No external URI resolution in editable SVG.
struct EmbeddedPngReader { const unsigned char *data; size_t size,pos=0; };
cairo_status_t embeddedPngRead(void *closure,unsigned char *data,unsigned int length) {
    auto *r=static_cast<EmbeddedPngReader*>(closure);
    if(length>r->size-r->pos) return CAIRO_STATUS_READ_ERROR;
    std::memcpy(data,r->data+r->pos,length);r->pos+=length;return CAIRO_STATUS_SUCCESS;
}
bool embeddedPngValid(const std::string &uri) {
    const std::string prefix="data:image/png;base64,";
    if(uri.compare(0,prefix.size(),prefix)!=0||uri.size()>12*1024*1024||uri.size()<=prefix.size()) return false;
    auto payload=uri.substr(prefix.size());
    if(payload.size()%4||payload.find_first_not_of("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=")!=std::string::npos) return false;
    gsize n=0;
    std::unique_ptr<guchar,decltype(&g_free)> data(g_base64_decode(payload.c_str(),&n),g_free);
    if(!data||n<33||std::memcmp(data.get(),"\x89PNG\r\n\x1a\n",8)!=0||std::memcmp(data.get()+12,"IHDR",4)!=0) return false;
    auto be=[&](size_t p)->uint32_t {return (uint32_t(data.get()[p])<<24)|(uint32_t(data.get()[p+1])<<16)|(uint32_t(data.get()[p+2])<<8)|data.get()[p+3];};
    auto w=be(16),h=be(20);
    if(!w||!h||w>4096||h>4096||uint64_t(w)*h>4194304) return false;
    EmbeddedPngReader reader{data.get(),n};
    std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)> surface(cairo_image_surface_create_from_png_stream(embeddedPngRead,&reader),cairo_surface_destroy);
    return surface&&cairo_surface_status(surface.get())==CAIRO_STATUS_SUCCESS;
}
cairo_status_t embeddedPngWrite(void *closure,const unsigned char *data,unsigned int length) {
    auto *bytes=static_cast<std::vector<unsigned char>*>(closure);
    if(length>9*1024*1024-bytes->size()) return CAIRO_STATUS_WRITE_ERROR;
    try {bytes->insert(bytes->end(),data,data+length);} catch(...) {return CAIRO_STATUS_WRITE_ERROR;}
    return CAIRO_STATUS_SUCCESS;
}
bool embeddedPngPixels(t_CKINT w,t_CKINT h,Chuck_DL_Api::ArrayInt a,CK_DL_API API,std::string &uri) {
    if(!a||w<1||h<1||w>4096||h>4096||w*h>4194304||API->object->array_int_size(a)!=w*h*4) return false;
    std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)> surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,static_cast<int>(w),static_cast<int>(h)),cairo_surface_destroy);
    if(!surface||cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return false;
    auto *data=cairo_image_surface_get_data(surface.get());auto stride=cairo_image_surface_get_stride(surface.get());
    for(t_CKINT y=0;y<h;++y) for(t_CKINT x=0;x<w;++x) {
        unsigned v[4];
        for(int c=0;c<4;++c) {auto z=API->object->array_int_get_idx(a,(y*w+x)*4+c);if(z<0||z>255)return false;v[c]=static_cast<unsigned>(z);}
        uint32_t pixel=(v[3]<<24)|(((v[0]*v[3]+127)/255)<<16)|(((v[1]*v[3]+127)/255)<<8)|((v[2]*v[3]+127)/255);
        std::memcpy(data+static_cast<size_t>(y)*stride+x*4,&pixel,4);
    }
    cairo_surface_mark_dirty(surface.get());
    std::vector<unsigned char> png;
    if(cairo_surface_write_to_png_stream(surface.get(),embeddedPngWrite,&png)!=CAIRO_STATUS_SUCCESS) return false;
    std::unique_ptr<gchar,decltype(&g_free)> base64(g_base64_encode(png.data(),png.size()),g_free);
    if(!base64) return false;
    uri="data:image/png;base64,"+std::string(base64.get());
    return uri.size()<=12*1024*1024;
}
// Document metadata uses bounded UTF-8 hex attributes, consistent with editable text.
bool documentUnhex(const std::string &value,std::string &out,size_t limit) {
    if(value.size()>limit*2||value.size()%2) return false;
    std::string decoded;
    for(size_t i=0;i<value.size();i+=2) {
        auto digit=[](char c)->int {return c>='0'&&c<='9'?c-'0':c>='a'&&c<='f'?c-'a'+10:-1;};
        int a=digit(value[i]),b=digit(value[i+1]);
        if(a<0||b<0||!(a||b)) return false;
        decoded+=static_cast<char>(a*16+b);
    }
    if(!g_utf8_validate(decoded.c_str(),static_cast<gssize>(decoded.size()),nullptr)) return false;
    out.swap(decoded); return true;
}
struct EditableParser {
    double fps=24.0,duration=0.0;
    std::string title,description;
    const std::string &source;
    explicit EditableParser(const std::string &svg):source(svg) {}
    size_t pos=0,nodes=0;
    std::vector<std::string> defs,maskDefs,compositionDefs;
    void space() { while(pos<source.size()&&(source[pos]==' '||source[pos]=='\n'||source[pos]=='\r'||source[pos]=='\t')) ++pos; }
    bool take(const std::string &s) {
        if(source.compare(pos,s.size(),s)!=0) return false;
        pos+=s.size(); return true;
    }
    bool name(std::string &s) {
        size_t start=pos;
        while(pos<source.size()&&((source[pos]>='a'&&source[pos]<='z')||
              (source[pos]>='A'&&source[pos]<='Z')||(source[pos]>='0'&&source[pos]<='9')||
              source[pos]=='-'||source[pos]==':')) ++pos;
        s=source.substr(start,pos-start); return !s.empty();
    }
    using Attrs=std::vector<std::pair<std::string,std::string>>;
    bool attrs(Attrs &a) {
        while(true) {
            size_t before=pos; space();
            if(pos>=source.size()) return false;
            if(source[pos]=='>'||source[pos]=='/') return true;
            if(before==pos||a.size()>=32) return false;
            std::string key,value;
            if(!name(key)) return false;
            for(const auto &p:a) if(p.first==key) return false;
            space(); if(!take("=")) return false; space();
            if(pos>=source.size()||(source[pos]!='"'&&source[pos]!='\'')) return false;
            char quote=source[pos++]; auto end=source.find(quote,pos);
            if(end==std::string::npos) return false;
            value=source.substr(pos,end-pos); pos=end+1;
            if(value.find_first_of("<>&\"'")!=std::string::npos) return false;
            a.emplace_back(std::move(key),std::move(value));
        }
    }
    static bool allowed(const std::string &tag,const std::string &key) {
        if(tag=="image") return key=="x"||key=="y"||key=="width"||key=="height"||key=="xlink:href"||key=="transform"||key=="opacity"||key=="preserveAspectRatio"||key=="data-ck-png-source"||key=="mask"||key=="clip-path";
        if(key=="fill"||key=="fill-opacity"||key=="stroke"||key=="stroke-opacity"||
           key=="stroke-width"||key=="opacity"||key=="transform"||key=="fill-rule"||
           key=="stroke-linecap"||key=="stroke-linejoin"||key=="stroke-miterlimit"||key=="clip-path"||key=="mask") return true;
        if(tag=="rect") return key=="x"||key=="y"||key=="width"||key=="height";
        if(tag=="circle") return key=="cx"||key=="cy"||key=="r";
        if(tag=="line") return key=="x1"||key=="y1"||key=="x2"||key=="y2";
        if(tag=="polygon") return key=="points"||key=="data-ck-primitive";
        if(tag=="path") return key=="d"||textAttributes(key)||key=="data-ck-primitive"||key=="data-ck-node-modes";
        return false;
    }
    bool gradientReference(const std::string &s,const char *key,double value) {
        if(value!=-2) return validPaint(value);
        std::string v;
        if(!shapeAttribute(s,key,v)) return false;
        for(size_t i=0;i<defs.size();++i)
            if(v=="url(#ckg"+std::to_string(i)+")") return true;
        return false;
    }
    bool maskDefinition(const std::string &tag,const Attrs &a) {
        if(maskDefs.size()>=256) return false;
        bool clip=tag=="clipPath";
        std::string id="ckm"+std::to_string(maskDefs.size());
        auto get=[](const Attrs &attrs,const std::string &key,const std::string &value) {
            for(const auto &p:attrs) if(p.first==key) return p.second==value;
            return false;
        };
        if(!get(a,"id",id)) return false;
        auto o=svgStream();
        if(clip) {
            if(a.size()!=2||!get(a,"clipPathUnits","userSpaceOnUse")) return false;
            o<<"<clipPath id=\""<<id<<"\" clipPathUnits=\"userSpaceOnUse\">";
        } else {
            if(a.size()!=7||!get(a,"maskUnits","objectBoundingBox")||!get(a,"maskContentUnits","userSpaceOnUse")||
               !get(a,"x","-0.1")||!get(a,"y","-0.1")||!get(a,"width","1.2")||!get(a,"height","1.2")) return false;
            o<<"<mask id=\""<<id<<"\" maskUnits=\"objectBoundingBox\" maskContentUnits=\"userSpaceOnUse\""
             <<" x=\"-0.1\" y=\"-0.1\" width=\"1.2\" height=\"1.2\">";
        }
        space(); bool inverse=false;
        if(!clip&&take("<rect")) {
            Attrs b;
            if(!attrs(b)||!take("/>")||b.size()!=5||!get(b,"x","-1000000")||!get(b,"y","-1000000")||
               !get(b,"width","2000000")||!get(b,"height","2000000")||!get(b,"fill","#ffffff")) return false;
            o<<"<rect x=\"-1000000\" y=\"-1000000\" width=\"2000000\" height=\"2000000\" fill=\"#ffffff\"/>";
            inverse=true; space();
        }
        if(!take("<path")) return false;
        Attrs b;
        if(!attrs(b)||!take("/>")||b.size()!=(clip?1u:3u)) return false;
        std::string path="<path";
        for(const auto &p:b) path+=" "+p.first+"=\""+p.second+"\"";
        path+="/>";
        std::string d,canonical;
        if(!shapeAttribute(path,"d",d)||!canonicalPath(d,canonical)) return false;
        o<<"<path d=\""<<canonical<<"\"";
        if(!clip) {
            double rgb,alpha;
            if(!readPaint(path,"fill",-1,rgb)||!validPaint(rgb)||rgb<0||(inverse&&rgb!=0)||
               !readNumber(path,"fill-opacity",-1,alpha)||!validAlpha(alpha)) return false;
            o<<" fill=\""<<paintAttribute(static_cast<t_CKINT>(rgb))<<"\" fill-opacity=\""<<alpha<<"\"";
        }
        o<<"/>";
        space(); if(!take("</"+tag+">")) return false;
        o<<"</"<<tag<<">"; maskDefs.push_back(o.str()); return true;
    }
    bool maskReferences(const std::string &s) {
        std::string clip,mask;
        bool c=shapeAttribute(s,"clip-path",clip),m=shapeAttribute(s,"mask",mask);
        if(c&&m) return false;
        if(!c&&!m) return true;
        const auto &ref=c?clip:mask;
        for(size_t i=0;i<maskDefs.size();++i)
            if(ref=="url(#ckm"+std::to_string(i)+")")
                return c?maskDefs[i].compare(0,9,"<clipPath")==0:maskDefs[i].compare(0,5,"<mask")==0;
        return false;
    }
    bool gradientDefinitions() {
        while(true) {
            space(); if(take("</defs>")) return true;
            if(!take("<")) return false;
            std::string tag; Attrs a;
            if(!name(tag)||!attrs(a)||!take(">")) return false;
            if(tag=="mask"||tag=="clipPath") { if(!maskDefinition(tag,a)) return false; continue; }
            if(tag=="g") {
                if(compositionDefs.size()>=16||a.size()!=1||a[0].first!="id"||
                   a[0].second!="ckc"+std::to_string(compositionDefs.size())) return false;
                std::string content; size_t count=0;
                while(true) {
                    space(); if(take("</g>")) break;
                    std::string child;
                    if(!item(child,0)||hasLockedLayer(child)) return false;
                    content+=child; ++count;
                }
                if(!count) return false;
                compositionDefs.push_back(compositionDefinition(compositionDefs.size(),content));
                continue;
            }
            if(defs.size()>=256) return false;
            bool linear=tag=="linearGradient";
            if(!linear&&tag!="radialGradient") return false;
            std::vector<std::string> keys=linear?std::vector<std::string>{"x1","y1","x2","y2"}:
                std::vector<std::string>{"cx","cy","r"};
            std::string id="ckg"+std::to_string(defs.size());
            std::string header="<"+tag;
            for(const auto &p:a) header+=" "+p.first+"=\""+p.second+"\"";
            header+=">";
            std::string actual;
            std::string fx,fy;bool hasX=shapeAttribute(header,"fx",fx),hasY=shapeAttribute(header,"fy",fy);
            if(hasX!=hasY||(linear&&hasX)||a.size()!=keys.size()+1+(hasX?2:0)||!shapeAttribute(header,"id",actual)||actual!=id)return false;
            double focusX=0,focusY=0;
            if(hasX&&(!readNumber(header,"fx",-1,focusX)||!readNumber(header,"fy",-1,focusY)||!validAlpha(focusX)||!validAlpha(focusY)))return false;
            double g[4]={};
            for(size_t i=0;i<keys.size();++i)
                if(!readNumber(header,keys[i],-1,g[i])||!validAlpha(g[i])) return false;
            if((linear&&g[0]==g[2]&&g[1]==g[3])||(!linear&&g[2]<=0)) return false;
            auto o=svgStream(); o<<"<"<<tag<<" id=\""<<id<<"\"";
            for(size_t i=0;i<keys.size();++i) o<<" "<<keys[i]<<"=\""<<g[i]<<"\"";
            if(hasX)o<<" fx=\""<<focusX<<"\" fy=\""<<focusY<<"\"";
            o<<">";
            double previous=-1; size_t count=0;
            while(true) {
                space(); if(take("</"+tag+">")) break;
                if(++count>256||!take("<stop")) return false;
                Attrs b;
                if(!attrs(b)||!take("/>")||b.size()!=3) return false;
                std::string stop="<stop";
                for(const auto &p:b) stop+=" "+p.first+"=\""+p.second+"\"";
                stop+="/>";
                double offset,alpha,rgb;
                if(!readNumber(stop,"offset",-1,offset)||!validAlpha(offset)||offset<previous||
                   !readNumber(stop,"stop-opacity",-1,alpha)||!validAlpha(alpha)||
                   !readPaint(stop,"stop-color",-1,rgb)||!validPaint(rgb)||rgb<0) return false;
                previous=offset;
                o<<"<stop offset=\""<<offset<<"\" stop-color=\""<<paintAttribute(static_cast<t_CKINT>(rgb))
                 <<"\" stop-opacity=\""<<alpha<<"\"/>";
            }
            if(count<2) return false;
            o<<"</"<<tag<<">"; defs.push_back(o.str());
        }
    }
    bool leafValid(std::string &s,const std::string &tag) {
        if(tag=="image") {
            std::string uri,aspect; ShapeMatrix m;double opacity;
            std::vector<double> geometry;
            std::string source,decoded;
            if(shapeAttribute(s,"data-ck-png-source",source)&&
               (!textUnhex(source,decoded)||decoded.find('\0')!=std::string::npos||
                !g_utf8_validate(decoded.c_str(),static_cast<gssize>(decoded.size()),nullptr)))return false;
            return shapeAttribute(s,"xlink:href",uri)&&embeddedPngValid(uri)&&
                shapeAttribute(s,"preserveAspectRatio",aspect)&&aspect=="none"&&
                readTransform(s,m)&&validTransform(m)&&readNumber(s,"opacity",1,opacity)&&validAlpha(opacity)&&
                maskReferences(s)&&parseGeometry(s,geometry)&&updateGeometry(s,geometry);
        }
        ShapeMatrix m; ShapePaint v; std::array<double,4> advanced;
        if(!maskReferences(s)||!readAdvancedPaint(s,advanced)||!readTransform(s,m)||!validTransform(m)||!readStyle(s,v)||
           !gradientReference(s,"fill",v[0])||!gradientReference(s,"stroke",v[2])||!validAlpha(v[1])||
           !validAlpha(v[3])||!validAlpha(v[5])||!coord(v[4])||v[4]<=0||
           (tag=="line"&&v[0]!=-1)) return false;
        if(tag=="path") {
            std::string d;
            if(!shapeAttribute(s,"d",d)||d.empty()||d.size()>1024*1024)return false;
            std::string normalized;
            if(canonicalPath(d,normalized))return replaceAttribute(s,"d",normalized);
            return d.find_first_not_of("0123456789.eE+- ,\t\r\nMHVZ")==std::string::npos;
        }
        // Lines without explicit stroke-width use the SVG default.
        if(tag=="line"&&!putAttribute(s,"stroke-width",numberAttribute(v[4]))) return false;
        std::vector<double> geometry;
        return parseGeometry(s,geometry)&&updateGeometry(s,geometry);
    }
    bool item(std::string &out,int depth) {
        if(++nodes>4096||!take("<")) return false;
        std::string tag; Attrs a;
        if(!name(tag)||!attrs(a)) return false;
        std::string animation,nodeName,gradientAnimation,maskAnimation,modifierMetadata,repeaterMetadata,motionMetadata;
        for(auto it=a.begin();it!=a.end();) {
            if(it->first==motionPathKey||it->first==motionCurveKey||it->first==motionOptionsKey){
                motionMetadata+=" "+it->first+"=\""+it->second+"\"";it=a.erase(it);continue;
            }
            if(it->first==repeaterKey){
                int count;double v[7];if(!parseRepeater(it->second,count,v))return false;
                repeaterMetadata+=" "+it->first+"=\""+it->second+"\"";it=a.erase(it);continue;
            }
            int repeatProperty=repeaterCurveProperty(it->first);
            if(repeatProperty>=0){
                keyframes::Curve c;
                if(!parseNodeCurve(it->second,c)||!validRepeaterCurve(repeatProperty,c))return false;
                repeaterMetadata+=" "+it->first+"=\""+it->second+"\"";it=a.erase(it);continue;
            }
            if(it->first==modifierKey||it->first==modifierCurveKey||it->first==pathMorphTargetKey||it->first==pathMorphCurveKey) {
                if(tag!="path")return false;
                modifierMetadata+=" "+it->first+"=\""+it->second+"\"";it=a.erase(it);continue;
            }
            if(it->first==maskCurveKeys[0]||it->first==maskCurveKeys[1]||it->first==maskMorphPathKey||it->first==maskMorphCurveKey) {
                if(tag=="g"||tag=="use")return false;
                maskAnimation+=" "+it->first+"=\""+it->second+"\"";it=a.erase(it);continue;
            }
            if(it->first==gradientCurveNames[0]||it->first==gradientCurveNames[1]) {
                if(!paintCurveAllowed(tag,it->first==gradientCurveNames[0]?6:10))return false;
                gradientAnimation+=" "+it->first+"=\""+it->second+"\"";it=a.erase(it);continue;
            }
            if(it->first=="data-ck-name") {
                std::string decoded;
                if(!documentUnhex(it->second,decoded,1024))return false;
                if(!decoded.empty())nodeName=" data-ck-name=\""+it->second+"\"";
                it=a.erase(it);continue;
            }
            if(!curveProperty(it->first)) { ++it; continue; }
            keyframes::Curve curve;
            if(!parseNodeCurve(it->second,curve)) return false;
            int property=0;while(property<curveCount&&it->first!=curveNames[property])++property;
            if(property==curveCount||!paintCurveAllowed(tag,property))return false;
            for(const auto &k:curve.keys)if(!curveValueValid(property,k.value))return false;
            animation+=" "+it->first+"=\""+it->second+"\"";
            it=a.erase(it);
        }
        if(tag=="g") {
            if(depth>=16||!take(">")) return false;
            bool layer=false,hidden=false,locked=false; std::string timing,localTransform;
            for(const auto &p:a) {
                if(p.first=="data-ck-layer"&&p.second=="1") layer=true;
                else if(p.first=="display"&&p.second=="none") hidden=true;
                else if(p.first=="data-ck-locked"&&p.second=="1") locked=true;
                else if(p.first=="data-ck-start"||p.first=="data-ck-end") timing+=" "+p.first+"=\""+p.second+"\"";
                else if(p.first=="transform")localTransform=" transform=\""+p.second+"\"";
                else return false;
            }
            if((hidden||locked||!timing.empty())&&!layer) return false;
            out=layer?"<g data-ck-layer=\"1\"":"<g";
            if(hidden) out+=" display=\"none\"";
            if(locked) out+=" data-ck-locked=\"1\"";
            out+=timing; out+=animation; out+=nodeName; out+=localTransform; out+=repeaterMetadata; out+=motionMetadata; out+=">";
            ShapeMatrix groupMatrix;
            if(!readLocalTransform(out,groupMatrix)||!validTransform(groupMatrix))return false;
            if(!timing.empty()) { std::array<double,3> v; if(!temporalValues(out,false,v)||!setTemporalHeader(out,false,v)) return false; }
            size_t count=0;
            while(true) {
                space(); if(take("</g>")) break;
                std::string child;
                if(!item(child,depth+1)) return false;
                out+=child; ++count;
            }
            out+="</g>"; return (layer||count>0)&&repeaterCurvesValid(out)&&motionValid(out);
        }
        if(tag=="use") {
            if(!take("/>")) return false;
            std::string href,transform,timing;
            for(const auto &p:a) {
                if(p.first=="xlink:href") href=p.second;
                else if(p.first=="transform") transform=p.second;
                else if(p.first=="data-ck-offset"||p.first=="data-ck-speed"||p.first=="data-ck-duration") timing+=" "+p.first+"=\""+p.second+"\"";
                else return false;
            }
            bool found=false;
            for(size_t i=0;i<compositionDefs.size();++i)
                if(href=="#ckc"+std::to_string(i)) { found=true; break; }
            if(!found) return false;
            out="<use xlink:href=\""+href+"\"";
            if(!transform.empty()) out+=" transform=\""+transform+"\"";
            out+=timing; out+=animation; out+=nodeName; out+=repeaterMetadata; out+=motionMetadata; out+="/>";
            ShapeMatrix m; std::array<double,3> v;
            return repeaterCurvesValid(out)&&motionValid(out)&&readTransform(out,m)&&validTransform(m)&&temporalValues(out,true,v)&&
                   (timing.empty()||setTemporalHeader(out,true,v));
        }
        if(tag!="rect"&&tag!="circle"&&tag!="line"&&tag!="polygon"&&tag!="path"&&tag!="image") return false;
        if(!take("/>")) return false;
        out="<"+tag;
        for(const auto &p:a) {
            if(!allowed(tag,p.first)) return false;
            out+=" "+p.first+"=\""+p.second+"\"";
        }
        out+="/>";
        if(!leafValid(out,tag)) return false;
        bool hasText=false;
        for(const auto &p:a) if(textAttributes(p.first)) hasText=true;
        if(hasText) {
            std::string t,f;double size,x,y;int weight;bool italic;
            if(!textMetadata(out,t,f,size,weight,italic,x,y)) return false;
        }
        std::string primitive;
        if(shapeAttribute(out,"data-ck-primitive",primitive)) {
            int kind;std::vector<double> v;
            if(hasText||!readPrimitive(out,kind,v))return false;
        }
        std::string modeData;
        if(shapeAttribute(out,"data-ck-node-modes",modeData)) {
            std::string path;std::vector<PathSub> subs;NodeModes modes;
            if(hasText||shapeAttribute(out,"data-ck-primitive",primitive)||!shapeAttribute(out,"d",path)||
               !readPathSubs(path,subs)||!readNodeModes(out,subs,modes))return false;
        }
        out.insert(out.size()-2,animation+nodeName+gradientAnimation+maskAnimation+modifierMetadata+repeaterMetadata+motionMetadata);
        auto sampled=out;if(!samplePathMorph(out,0,sampled)||!sampleModifiers(out,0,sampled)||!repeaterCurvesValid(out)||!motionValid(out))return false;
        return gradientCurvesValid(out,defs)&&maskCurvesValid(out,maskDefs)&&maskMorphValid(out,maskDefs);
    }
    static bool dimension(const std::string &s,int &n) {
        if(s.empty()||s.size()>4||s.find_first_not_of("0123456789")!=std::string::npos) return false;
        n=std::stoi(s); return n>=1&&n<=4096;
    }
    bool parse(int &w,int &h,std::vector<std::string> &items) {
        if(source.empty()||source.size()>16*1024*1024) return false;
        space(); if(!take("<svg")) return false;
        Attrs a;
        if(!attrs(a)||!take(">")) return false;
        std::string view; bool ns=false; w=h=0;
        for(const auto &p:a) {
            if(p.first=="xmlns") ns=p.second=="http://www.w3.org/2000/svg";
            else if(p.first=="xmlns:xlink") { if(p.second!="http://www.w3.org/1999/xlink") return false; }
            else if(p.first=="width") { if(!dimension(p.second,w)) return false; }
            else if(p.first=="height") { if(!dimension(p.second,h)) return false; }
            else if(p.first=="viewBox") view=p.second;
            else if(p.first=="data-ck-title") {if(!documentUnhex(p.second,title,4096)) return false;}
            else if(p.first=="data-ck-description") {if(!documentUnhex(p.second,description,65536)) return false;}
            else if(p.first=="data-ck-timing") {
                std::istringstream in(p.second); in.imbue(std::locale::classic());
                if(!(in>>fps>>duration)||!std::isfinite(fps)||!std::isfinite(duration)||
                   fps<0.001||fps>1000||duration<0||duration>86400) return false;
                in>>std::ws; if(!in.eof()) return false;
            }
            else return false;
        }
        if(!ns||!w||!h||view!="0 0 "+std::to_string(w)+" "+std::to_string(h)) return false;
        space(); if(take("<defs>")&&!gradientDefinitions()) return false;
        while(true) {
            space(); if(take("</svg>")) break;
            std::string shape;
            if(!item(shape,0)) return false;
            items.push_back(std::move(shape));
        }
        space(); return pos==source.size();
    }
};
bool adoptEditable(VectorImageState *p,const std::string &svg) {
    if(!p) return false;
    EditableParser parser{svg}; int w=0,h=0; std::vector<std::string> items;
    if(!parser.parse(w,h,items)) return false;
    if(!p->replaceDocument(w,h,std::move(items),std::move(parser.defs),std::move(parser.maskDefs),&parser.compositionDefs)) return false;
    p->fps=parser.fps; p->duration=parser.duration;
    p->title.swap(parser.title); p->description.swap(parser.description);
    p->reset(); return true;
}
}
CK_DLL_MFUN(vector_image_set_editable_svg) {
    RETURN->v_int=0;
    try { auto *p=vectorState(SELF,API); auto svg=GET_NEXT_STRING_SAFE(ARGS);
        RETURN->v_int=adoptEditable(p,svg);
    } catch(...) {}
}
// Import a local, self-contained vector icon/emoji without replacing the document.
CK_DLL_MFUN(vector_image_import_vector_emoji) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),w=GET_NEXT_FLOAT(ARGS),h=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->canvasW||!coord(x)||!coord(y)||!coord(w)||!coord(h)||w<=0||h<=0)return;
        std::ifstream in(path,std::ios::binary|std::ios::ate);
        if(!in)return;
        auto n=in.tellg();
        if(n<=0||n>16*1024*1024)return;
        std::string svg(static_cast<size_t>(n),'\0');
        in.seekg(0);
        if(!in.read(svg.data(),static_cast<std::streamsize>(n)))return;
        EditableParser parser{svg};int sw=0,sh=0;std::vector<std::string> items;
        if(!parser.parse(sw,sh,items)||sw<=0||sh<=0||items.empty()||
           !parser.defs.empty()||!parser.maskDefs.empty()||!parser.compositionDefs.empty())return;
        for(const auto &item:items)
            if(hasLockedLayer(item)||item.find("<image ")!=std::string::npos||item.find("<use ")!=std::string::npos)return;
        std::string group="<g>";
        for(const auto &item:items)group+=item;
        group+="</g>";
        ShapeMatrix m{{w/sw,0,0,h/sh,x,y}};
        if(!writeLocalTransform(group,m))return;
        RETURN->v_int=p->addShape(std::move(group));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_load_editable) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!p) return;
        std::ifstream in(path,std::ios::binary);
        if(!in) return;
        in.seekg(0,std::ios::end); auto n=in.tellg();
        if(n<=0||n>16*1024*1024) return;
        in.seekg(0,std::ios::beg); std::string svg(static_cast<size_t>(n),'\0');
        if(!in.read(svg.data(),static_cast<std::streamsize>(n))) return;
        RETURN->v_int=adoptEditable(p,svg);
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_save) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!p||!p->handle||path.size()<4||path.substr(path.size()-4)!=".svg") return;
        auto svg=p->markup;
        // Opaque SVG keeps its original bytes; only the editable model owns these attributes.
        if(p->canvasW&&(p->fps!=24.0||p->duration!=0.0||!p->title.empty()||!p->description.empty())) {
            auto end=svg.find('>');
            if(end==std::string::npos) return;
            std::ostringstream timing; timing.imbue(std::locale::classic());
            timing<<std::setprecision(std::numeric_limits<double>::max_digits10)<<p->fps<<' '<<p->duration;
            svg.insert(end," data-ck-timing=\""+timing.str()+"\" data-ck-title=\""+textHex(p->title)+
                "\" data-ck-description=\""+textHex(p->description)+"\"");
        }
        if(svg.size()>16*1024*1024) return;
        RETURN->v_int=writeNew(path,reinterpret_cast<const unsigned char *>(svg.data()),svg.size());
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_export) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p || !a || w<1 || w>4096 || h<1 || h>4096 || API->object->array_int_size(a)!=w*h*4) return;
        auto surface=p->rasterize(w,h);
        if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24;
            t_CKINT i=(static_cast<t_CKINT>(y)*w+x)*4;
            for(int c=0;c<3;++c) {
                unsigned q=(v>>(16-8*c))&255;
                API->object->array_int_set_idx(a,i+c,alpha?std::min(255u,(q*255+alpha/2)/alpha):0);
            }
            API->object->array_int_set_idx(a,i+3,alpha);
        }
        RETURN->v_int=1;
    } catch(...) {}
}

namespace {
bool temporalPng(cairo_surface_t *surface,const std::string &path) {
    if(!surface||path.size()<4||path.substr(path.size()-4)!=".png") return false;
    FILE *out=mediaio::openNew(path.c_str());
    if(!out) return false;
    bool ok=cairo_surface_write_to_png_stream(surface,writePng,out)==CAIRO_STATUS_SUCCESS;
    if(std::fclose(out)!=0) ok=false;
    if(!ok) std::remove(path.c_str());
    return ok;
}
bool temporalRange(t_CKINT w,t_CKINT h,double start,double step,t_CKINT count) {
    return w>=1&&w<=4096&&h>=1&&h<=4096&&count>=1&&count<=4096&&
        std::isfinite(start)&&std::isfinite(step)&&start>=0&&step>0&&
        start+step*(count-1)<=1e9&&static_cast<uint64_t>(w)*h*count<=268435456;
}
}
namespace {
void lottieScalar(std::ostringstream &o,double v) { o<<"{\"a\":0,\"k\":"<<v<<"}"; }
void lottiePair(std::ostringstream &o,double x,double y) {o<<"{\"a\":0,\"k\":["<<x<<','<<y<<"]}";}
void lottieColor(std::ostringstream &o,int rgb) {
    o<<"{\"a\":0,\"k\":["<<((rgb>>16)&255)/255.0<<','<<((rgb>>8)&255)/255.0<<','<<(rgb&255)/255.0<<",1]}";
}
bool lottieCurve(std::ostringstream &o,const keyframes::Curve &c,double fps,double factor,double duration) {
    if(c.keys.empty()||c.keys.size()>4096)return false;
    if(c.keys.size()==1){lottieScalar(o,c.keys.front().value*factor);return true;}
    o<<"{\"a\":1,\"k\":[";
    for(size_t i=0;i<c.keys.size();++i) {
        const auto &k=c.keys[i]; if(k.time>duration||!coord(k.value))return false;
        if(i)o<<',';
        o<<"{\"t\":"<<k.time*fps<<",\"s\":["<<k.value*factor<<']';
        if(i+1<c.keys.size()) {
            if(k.exit.active||c.keys[i+1].enter.active){
                auto h=k.exit.active?k.exit:keyframes::Handle{1.0/3,1.0/3,true};
                auto e=c.keys[i+1].enter.active?c.keys[i+1].enter:keyframes::Handle{2.0/3,2.0/3,true};
                o<<",\"e\":["<<c.keys[i+1].value*factor<<"],\"o\":{\"x\":"<<h.x<<",\"y\":"<<h.y
                 <<"},\"i\":{\"x\":"<<e.x<<",\"y\":"<<e.y<<'}';
            }
            else if(k.outgoing==keyframes::Mode::Step)o<<",\"h\":1";
            else {
                double y1=1.0/3,y2=2.0/3;
                if(k.outgoing==keyframes::Mode::Smooth){y1=0;y2=1;}
                else if(k.outgoing==keyframes::Mode::EaseIn){y1=0;y2=1.0/3;}
                else if(k.outgoing==keyframes::Mode::EaseOut){y1=2.0/3;y2=1;}
                o<<",\"e\":["<<c.keys[i+1].value*factor<<"],\"o\":{\"x\":0.3333333333333333,\"y\":"<<y1
                 <<"},\"i\":{\"x\":0.6666666666666667,\"y\":"<<y2<<'}';
            }
        }
        o<<'}';
    }
    o<<"]}";return true;
}
// SVG absolute line/quadratic/cubic segments to Lottie relative Bezier handles.
bool lottiePathShapes(std::ostringstream &o,const std::string &node) {
    std::string raw;std::vector<PathSub> subs;
    if(!shapeAttribute(node,"d",raw)||!readPathSubs(raw,subs))return false;
    using Point=std::array<double,2>;
    bool first=true;
    for(const auto &sub:subs) {
        if(sub.segments.empty())continue;
        std::vector<Point> vertices{{sub.x,sub.y}},incoming{{0,0}},outgoing{{0,0}};
        for(const auto &seg:sub.segments) {
            auto n=segmentArity(seg.cmd);
            double x=seg.v[n-2],y=seg.v[n-1];
            Point a{{0,0}},b{{0,0}};
            if(seg.cmd=='Q') {
                a={{(seg.v[0]-seg.startX)*2/3,(seg.v[1]-seg.startY)*2/3}};
                b={{(seg.v[0]-x)*2/3,(seg.v[1]-y)*2/3}};
            } else if(seg.cmd=='C') {
                a={{seg.v[0]-seg.startX,seg.v[1]-seg.startY}};
                b={{seg.v[2]-x,seg.v[3]-y}};
            }
            outgoing.back()=a;
            vertices.push_back({{x,y}});incoming.push_back(b);outgoing.push_back({{0,0}});
        }
        if(sub.closed&&vertices.size()>2&&vertices.front()==vertices.back()) {
            incoming.front()=incoming.back();
            vertices.pop_back();incoming.pop_back();outgoing.pop_back();
        }
        if(!first)o<<',';first=false;
        auto points=[&](const std::vector<Point> &values) {
            o<<'[';
            for(size_t j=0;j<values.size();++j){if(j)o<<',';o<<'['<<values[j][0]<<','<<values[j][1]<<']';}
            o<<']';
        };
        o<<"{\"ty\":\"sh\",\"ks\":{\"a\":0,\"k\":{\"i\":";points(incoming);
        o<<",\"o\":";points(outgoing);o<<",\"v\":";points(vertices);
        o<<",\"c\":"<<(sub.closed?"true":"false")<<"}}}";
    }
    return !first;
}
// Exact native paired scale keys for linear curves, including independent key times.
bool lottieScale(std::ostringstream &o,const keyframes::Curve *x,const keyframes::Curve *y,double fps,double duration) {
    std::vector<double> times{0,duration};
    for(const auto *c:{x,y})if(c) {
        if(c->keys.empty())return false;
        for(size_t j=0;j<c->keys.size();++j) {
            const auto &k=c->keys[j];
            if(k.time>duration||!coord(k.value)||k.value<=0)return false;
            if(j+1<c->keys.size()&&(k.outgoing!=keyframes::Mode::Linear||k.exit.active||c->keys[j+1].enter.active))return false;
            times.push_back(k.time);
        }
    }
    std::sort(times.begin(),times.end());
    times.erase(std::unique(times.begin(),times.end()),times.end());
    if(times.size()>4096)return false;
    auto pair=[&](double t) {
        double a=1,b=1;
        if((x&&!x->sample(t,a))||(y&&!y->sample(t,b))||!coord(a)||!coord(b)||a<=0||b<=0)return false;
        o<<'['<<a*100<<','<<b*100<<']';return true;
    };
    o<<"{\"a\":1,\"k\":[";
    for(size_t j=0;j<times.size();++j) {
        if(j)o<<',';
        o<<"{\"t\":"<<times[j]*fps<<",\"s\":";
        if(!pair(times[j]))return false;
        if(j+1<times.size()) {
            o<<",\"e\":";
            if(!pair(times[j+1]))return false;
            o<<",\"o\":{\"x\":[0.3333333333333333,0.3333333333333333],\"y\":[0.3333333333333333,0.3333333333333333]},\"i\":{\"x\":[0.6666666666666667,0.6666666666666667],\"y\":[0.6666666666666667,0.6666666666666667]}";
        }
        o<<'}';
    }
    o<<"]}";return true;
}
// Native exporters must not silently discard sampled-only geometry or animation.
bool nativeUnsupportedBinding(const std::string &node) {
    std::string value;
    for(const auto *key:{gradientCurveNames[0],gradientCurveNames[1],maskCurveKeys[0],maskCurveKeys[1],
        maskMorphPathKey,maskMorphCurveKey,pathMorphTargetKey,pathMorphCurveKey,
        motionPathKey,motionCurveKey,motionOptionsKey,modifierKey,modifierCurveKey,repeaterKey})
        if(shapeAttribute(node,key,value))return true;
    for(const auto *key:repeaterCurveKeys)if(shapeAttribute(node,key,value))return true;
    return false;
}
bool lottieLayer(const std::string &node,size_t index,double fps,double duration,std::string &out) {
    if(nativeUnsupportedBinding(node))return false;
    auto tag=shapeTag(node);std::vector<double> v;ShapePaint paint;ShapeMatrix m;
    std::string tmp;
    if(tag!="rect"&&tag!="circle"&&tag!="polygon"&&tag!="line"&&tag!="path")return false;
    if(shapeAttribute(node,"mask",tmp)||shapeAttribute(node,"clip-path",tmp)||
       (tag!="path"&&!parseGeometry(node,v))||!readStyle(node,paint)||!readTransform(node,m)||!validTransform(m)||
       !validPaint(paint[0])||!validPaint(paint[2])||!validAlpha(paint[1])||!validAlpha(paint[3])||!validAlpha(paint[5]))return false;
    // Decompose only orthogonal affine transforms; reject shear/reflection.
    const double sx=std::hypot(m[0],m[1]),sy=std::hypot(m[2],m[3]);
    if(sx<=0||sy<=0||m[0]*m[3]-m[1]*m[2]<=0||
       std::abs(m[0]*m[2]+m[1]*m[3])>1e-8*sx*sy)return false;
    const double rot=std::atan2(m[1],m[0])*180/3.14159265358979323846;
    for(int k=6;k<curveCount;++k)if(shapeAttribute(node,curveNames[k],tmp))return false;
    keyframes::Curve curves[6];bool animated[6]={};
    for(int k=0;k<6;++k)if(shapeAttribute(node,curveNames[k],tmp)) {
        if(!parseNodeCurve(tmp,curves[k]))return false;
        animated[k]=true;
    }
    // Separate dimensions permit native independently timed X/Y curves.
    // Scale uses paired keys with the union of the two linear timelines.
    if((animated[0]||animated[1]||animated[2]||animated[3]||animated[4])&&(m[0]!=1||m[1]!=0||m[2]!=0||m[3]!=1||m[4]!=0||m[5]!=0))return false;
    auto o=svgStream();
    o<<"{\"ddd\":0,\"ind\":"<<index<<",\"ty\":4,\"nm\":\"Shape "<<index<<"\",\"sr\":1,\"ks\":{\"a\":";
    lottiePair(o,0,0);o<<",\"p\":";
    if(animated[0]||animated[1]) {
        o<<"{\"s\":true,\"x\":";
        if(animated[0]){if(!lottieCurve(o,curves[0],fps,1,duration))return false;}else lottieScalar(o,0);
        o<<",\"y\":";
        if(animated[1]){if(!lottieCurve(o,curves[1],fps,1,duration))return false;}else lottieScalar(o,0);
        o<<'}';
    }else lottiePair(o,m[4],m[5]);
    o<<",\"s\":";
    if(animated[3]||animated[4]){
        if(!lottieScale(o,animated[3]?&curves[3]:nullptr,animated[4]?&curves[4]:nullptr,fps,duration))return false;
    }else lottiePair(o,sx*100,sy*100);
    o<<",\"r\":";if(animated[2]){if(!lottieCurve(o,curves[2],fps,1,duration))return false;}else lottieScalar(o,rot);
    o<<",\"o\":";if(animated[5]){if(!lottieCurve(o,curves[5],fps,100,duration))return false;}else lottieScalar(o,paint[5]*100);
    o<<"},\"shapes\":[";
    if(tag=="path"){
        if(!lottiePathShapes(o,node))return false;
    }else if(tag=="rect"){
        if(v[2]<=0||v[3]<=0)return false;
        o<<"{\"ty\":\"rc\",\"d\":1,\"p\":";lottiePair(o,v[0]+v[2]/2,v[1]+v[3]/2);
        o<<",\"s\":";lottiePair(o,v[2],v[3]);o<<",\"r\":";lottieScalar(o,0);o<<'}';
    }else if(tag=="circle"){
        if(v[2]<=0)return false;
        o<<"{\"ty\":\"el\",\"d\":1,\"p\":";lottiePair(o,v[0],v[1]);
        o<<",\"s\":";lottiePair(o,v[2]*2,v[2]*2);o<<'}';
    }else{
        size_t n=tag=="line"?2:v.size()/2;
        o<<"{\"ty\":\"sh\",\"ks\":{\"a\":0,\"k\":{\"i\":[";
        for(size_t j=0;j<n;++j){if(j)o<<',';o<<"[0,0]";}
        o<<"],\"o\":[";for(size_t j=0;j<n;++j){if(j)o<<',';o<<"[0,0]";}
        o<<"],\"v\":[";for(size_t j=0;j<n;++j){if(j)o<<',';o<<'['<<v[2*j]<<','<<v[2*j+1]<<']';}
        o<<"],\"c\":"<<(tag=="line"?"false":"true")<<"}}}";
    }
    if(paint[0]>=0){
        o<<",{\"ty\":\"fl\",\"c\":";lottieColor(o,static_cast<int>(paint[0]));
        o<<",\"o\":";lottieScalar(o,paint[1]*100);
        std::string rule;shapeAttribute(node,"fill-rule",rule);o<<",\"r\":"<<(rule=="evenodd"?2:1)<<'}';
    }
    if(paint[2]>=0){
        std::array<double,4> advanced;
        if(!readAdvancedPaint(node,advanced)||!coord(paint[4])||paint[4]<=0)return false;
        o<<",{\"ty\":\"st\",\"c\":";lottieColor(o,static_cast<int>(paint[2]));
        o<<",\"o\":";lottieScalar(o,paint[3]*100);o<<",\"w\":";lottieScalar(o,paint[4]);
        o<<",\"lc\":"<<int(advanced[1])+1<<",\"lj\":"<<int(advanced[2])+1<<",\"ml\":"<<advanced[3]<<'}';
    }
    o<<"],\"ip\":0,\"op\":"<<duration*fps<<",\"st\":0,\"bm\":0}";
    out=o.str();return true;
}
bool lottieDocument(const VectorImageState *p,double fps,double duration,std::string &json) {
    if(!p||!p->canvasW||!std::isfinite(fps)||fps<1||fps>240||!std::isfinite(duration)||duration<=0||duration>3600||
       p->shapes.empty()||p->shapes.size()>4096||p->controls!=std::array<double,6>{{0,0,1,1,0,1}})return false;
    auto o=svgStream();
    o<<"{\"v\":\"5.7.4\",\"fr\":"<<fps<<",\"ip\":0,\"op\":"<<fps*duration
     <<",\"w\":"<<p->canvasW<<",\"h\":"<<p->canvasH<<",\"ddd\":0,\"assets\":[],\"layers\":[";
    size_t total=0;
    // Lottie layer order is front-to-back, opposite SVG painter order.
    for(size_t i=0;i<p->shapes.size();++i) {
        std::string layer;
        if(!lottieLayer(p->shapes[p->shapes.size()-1-i],i+1,fps,duration,layer)||layer.size()>16*1024*1024-total)return false;
        total+=layer.size();if(i)o<<',';o<<layer;
    }
    o<<"]}";json=o.str();return json.size()<=16*1024*1024;
}
bool lottieGzip(const std::string &json,std::vector<unsigned char> &bytes) {
    z_stream z{};
    if(deflateInit2(&z,Z_BEST_COMPRESSION,Z_DEFLATED,15+16,8,Z_DEFAULT_STRATEGY)!=Z_OK)return false;
    struct End {z_stream *p;~End(){deflateEnd(p);}} end{&z};
    bytes.resize(deflateBound(&z,static_cast<uLong>(json.size())));
    z.next_in=reinterpret_cast<Bytef*>(const_cast<char*>(json.data()));z.avail_in=static_cast<uInt>(json.size());
    z.next_out=bytes.data();z.avail_out=static_cast<uInt>(bytes.size());
    if(deflate(&z,Z_FINISH)!=Z_STREAM_END)return false;
    bytes.resize(z.total_out);return true;
}
}
namespace {
bool androidPath(const std::string &node,std::string &data) {
    auto tag=shapeTag(node);std::vector<double> v;auto o=svgStream();
    if(tag=="path") {
        if(!shapeAttribute(node,"d",data)||data.empty()||data.find_first_not_of("0123456789eE+-. ,\t\r\nMmLlHhVvCcSsQqTtAaZz")!=std::string::npos)return false;
        return true;
    }
    if(!parseGeometry(node,v))return false;
    if(tag=="rect") {
        if(v[2]<=0||v[3]<=0)return false;
        o<<"M "<<v[0]<<' '<<v[1]<<" H "<<v[0]+v[2]<<" V "<<v[1]+v[3]<<" H "<<v[0]<<" Z";
    }else if(tag=="circle"){
        if(v[2]<=0)return false;
        o<<"M "<<v[0]-v[2]<<' '<<v[1]<<" A "<<v[2]<<' '<<v[2]<<" 0 1 0 "<<v[0]+v[2]<<' '<<v[1]
         <<" A "<<v[2]<<' '<<v[2]<<" 0 1 0 "<<v[0]-v[2]<<' '<<v[1]<<" Z";
    }else if(tag=="line"||tag=="polygon"){
        size_t n=tag=="line"?2:v.size()/2;
        for(size_t j=0;j<n;++j)o<<(j?" L ":"M ")<<v[j*2]<<' '<<v[j*2+1];
        if(tag=="polygon")o<<" Z";
    }else return false;
    data=o.str();return true;
}
bool androidNode(const std::string &node,size_t index,double duration,bool animated,std::string &xml,std::string &targets) {
    ShapePaint paint;ShapeMatrix m;std::array<double,4> advanced;std::string data,tmp;
    if(nativeUnsupportedBinding(node))return false;
    auto tag=shapeTag(node);
    if(tag=="g"||tag=="use"||tag=="image"||shapeAttribute(node,"mask",tmp)||shapeAttribute(node,"clip-path",tmp)||
       !androidPath(node,data)||!readStyle(node,paint)||!readTransform(node,m)||!validTransform(m)||
       !readAdvancedPaint(node,advanced)||!validPaint(paint[0])||!validPaint(paint[2])||
       !validAlpha(paint[1])||!validAlpha(paint[3])||!validAlpha(paint[5]))return false;
    // Flatten object opacity only when at most one paint contributes.
    if(paint[5]!=1&&paint[0]>=0&&paint[2]>=0&&paint[1]>0&&paint[3]>0)return false;
    double sx=std::hypot(m[0],m[1]),sy=std::hypot(m[2],m[3]);
    if(sx<=0||sy<=0||m[0]*m[3]-m[1]*m[2]<=0||
       std::abs(m[0]*m[2]+m[1]*m[3])>1e-8*sx*sy)return false;
    double rotation=std::atan2(m[1],m[0])*180/3.14159265358979323846;
    double base[5]={m[4],m[5],rotation,sx,sy};
    const char *names[]={"translateX","translateY","rotation","scaleX","scaleY"};
    for(int k=6;k<curveCount;++k)if(shapeAttribute(node,curveNames[k],tmp))return false;
    auto o=svgStream(),a=svgStream();bool hasAnimation=false;
    for(int k=0;k<6;++k)if(shapeAttribute(node,curveNames[k],tmp)){
        if(!animated||k==5||m[0]!=1||m[1]!=0||m[2]!=0||m[3]!=1||m[4]!=0||m[5]!=0)return false;
        keyframes::Curve c;
        if(!parseNodeCurve(tmp,c)||c.keys.size()>4096||c.keys.back().time>duration)return false;
        base[k]=c.keys.front().value;
        if(c.keys.size()==1)continue;
        // Android's default interpolation is accelerate-decelerate; specify linear explicitly.
        for(size_t j=0;j+1<c.keys.size();++j)if(c.keys[j].outgoing!=keyframes::Mode::Linear||c.keys[j].exit.active||c.keys[j+1].enter.active)return false;
        hasAnimation=true;
        a<<"<objectAnimator android:propertyName=\""<<names[k]<<"\" android:duration=\""<<std::llround(duration*1000)
         <<"\" android:interpolator=\"@android:interpolator/linear\" android:valueType=\"floatType\">"
         <<"<propertyValuesHolder android:propertyName=\""<<names[k]<<"\" android:valueType=\"floatType\">";
        if(c.keys.front().time>0)a<<"<keyframe android:fraction=\"0\" android:value=\""<<base[k]<<"\"/>";
        for(const auto &key:c.keys)a<<"<keyframe android:fraction=\""<<key.time/duration<<"\" android:value=\""<<key.value<<"\"/>";
        if(c.keys.back().time<duration)a<<"<keyframe android:fraction=\"1\" android:value=\""<<c.keys.back().value<<"\"/>";
        a<<"</propertyValuesHolder></objectAnimator>";
    }
    o<<"<group android:name=\"group"<<index<<"\" android:translateX=\""<<base[0]<<"\" android:translateY=\""<<base[1]
     <<"\" android:rotation=\""<<base[2]<<"\" android:scaleX=\""<<base[3]<<"\" android:scaleY=\""<<base[4]<<"\">";
    o<<"<path android:pathData=\""<<data<<"\" android:fillType=\""<<(advanced[0]==1?"evenOdd":"nonZero")<<"\"";
    if(paint[0]>=0)o<<" android:fillColor=\""<<paintAttribute(static_cast<t_CKINT>(paint[0]))<<"\" android:fillAlpha=\""<<(paint[1]*paint[5])<<"\"";
    else o<<" android:fillColor=\"#00000000\"";
    if(paint[2]>=0){
        if(!coord(paint[4])||paint[4]<=0)return false;
        o<<" android:strokeColor=\""<<paintAttribute(static_cast<t_CKINT>(paint[2]))<<"\" android:strokeAlpha=\""<<(paint[3]*paint[5])
         <<"\" android:strokeWidth=\""<<paint[4]<<"\" android:strokeLineCap=\""<<lineCaps[int(advanced[1])]
         <<"\" android:strokeLineJoin=\""<<lineJoins[int(advanced[2])]<<"\" android:strokeMiterLimit=\""<<advanced[3]<<"\"";
    }
    o<<"/></group>";xml=o.str();
    if(hasAnimation)targets+="<target android:name=\"group"+std::to_string(index)+"\"><aapt:attr name=\"android:animation\"><set android:ordering=\"together\">"+a.str()+"</set></aapt:attr></target>";
    return true;
}
bool androidDocument(const VectorImageState *p,bool animated,double duration,std::string &xml) {
    if(!p||!p->canvasW||p->shapes.empty()||p->controls!=std::array<double,6>{{0,0,1,1,0,1}}||
       (animated&&(!std::isfinite(duration)||duration<0.001||duration>3600)))return false;
    auto o=svgStream();std::string targets;
    if(animated)o<<"<animated-vector xmlns:android=\"http://schemas.android.com/apk/res/android\" xmlns:aapt=\"http://schemas.android.com/aapt\"><aapt:attr name=\"android:drawable\">";
    o<<"<vector xmlns:android=\"http://schemas.android.com/apk/res/android\" android:width=\""<<p->canvasW
     <<"dp\" android:height=\""<<p->canvasH<<"dp\" android:viewportWidth=\""<<p->canvasW<<"\" android:viewportHeight=\""<<p->canvasH<<"\">";
    size_t total=0;
    for(size_t i=0;i<p->shapes.size();++i){
        std::string part;
        if(!androidNode(p->shapes[i],i,duration,animated,part,targets)||part.size()>16*1024*1024-total)return false;
        total+=part.size();if(targets.size()>16*1024*1024-total)return false;o<<part;
    }
    o<<"</vector>";
    if(animated)o<<"</aapt:attr>"<<targets<<"</animated-vector>";
    xml=o.str();return xml.size()<=16*1024*1024;
}
}
// Dry-run the existing exporters without creating a destination file.
namespace {
const char *exportDiagnostic(const VectorImageState *p,const std::string &format,double fps,double duration) {
    std::string data;
    if(!p||!p->canvasW)return "invalid-document";
    if(format=="android")return androidDocument(p,false,0,data)?"ok":"unsupported-content";
    if(format=="android-animated")return androidDocument(p,true,duration,data)?"ok":"unsupported-content-or-timing";
    if(format=="lottie")return lottieDocument(p,fps,duration,data)?"ok":"unsupported-content-or-timing";
    if(format=="tgs"){
        if(p->canvasW!=512||p->canvasH!=512)return "invalid-canvas";
        if(!std::isfinite(duration)||duration<=0||duration>3)return "invalid-duration";
        if(!lottieDocument(p,60,duration,data))return "unsupported-content-or-timing";
        std::vector<unsigned char> bytes;
        if(!lottieGzip(data,bytes))return "compression-failed";
        return bytes.size()<=65536?"ok":"size-limit";
    }
    if(format=="svg")return p->markup.empty()?"invalid-document":"ok";
    if(format=="png")return sampledHandle(p,0)?"ok":"unsupported-content";
    if(format=="smil"||format=="gif"||format=="webp"||format=="sequence"||format=="spritesheet"||format=="video") {
        if(!std::isfinite(fps)||fps<=0||!std::isfinite(duration)||duration<=0)
            return "invalid-timing";
        double frames=std::ceil(fps*duration);
        if(!std::isfinite(frames)||frames<1||frames>((format=="sequence"||format=="spritesheet"||format=="video")?4096:512))
            return "frame-limit";
        if(format=="smil"&&duration>86400)return "invalid-duration";
        if(format=="gif"||format=="webp") {
            if(frames<2)return "frame-limit";
            double step=1.0/fps;
            if(step<(format=="gif"?0.01:0.001)||step>60)return "invalid-timing";
            if(static_cast<double>(p->canvasW)*p->canvasH*frames>16777216)return "pixel-limit";
        }
        if(format=="sequence"&&!temporalRange(p->canvasW,p->canvasH,0,1.0/fps,static_cast<t_CKINT>(frames)))
            return "pixel-or-timing-limit";
        if(format=="spritesheet") {
            // A sheet is feasible if some integer column count fits the 4096x4096 limit.
            auto columns=4096/p->canvasW,rows=4096/p->canvasH;
            if(frames>static_cast<double>(columns)*rows||
               !temporalRange(p->canvasW,p->canvasH,0,1.0/fps,static_cast<t_CKINT>(frames)))return "pixel-or-timing-limit";
        }
        if(format=="video") {
            if(fps<1||fps>120||std::floor(fps)!=fps)return "invalid-timing";
            if(static_cast<uint64_t>(p->canvasW)*p->canvasH>4194304)return "pixel-limit";
        }
        // Parameter preflight only: validate endpoints, not every sampled frame or encoder.
        if(!sampledHandle(p,0)||!sampledHandle(p,(frames-1)/fps))return "unsupported-content-or-timing";
        return "ok";
    }
    return "unknown-format";
}
}
CK_DLL_MFUN(vector_image_check_export) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto format=GET_NEXT_STRING_SAFE(ARGS);
        double fps=GET_NEXT_FLOAT(ARGS),duration=GET_NEXT_FLOAT(ARGS);
        RETURN->v_int=std::strcmp(exportDiagnostic(p,format,fps,duration),"ok")==0;
    }catch(...){}
}
CK_DLL_MFUN(vector_image_export_diagnostic) {
    const char *result="internal-error";
    try {
        auto *p=vectorState(SELF,API);auto format=GET_NEXT_STRING_SAFE(ARGS);
        double fps=GET_NEXT_FLOAT(ARGS),duration=GET_NEXT_FLOAT(ARGS);
        result=exportDiagnostic(p,format,fps,duration);
    }catch(...){}
    RETURN->v_string=API->object->create_string(VM,result,FALSE);
}
CK_DLL_MFUN(vector_image_export_android) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);std::string xml;
        if(path.size()<4||path.substr(path.size()-4)!=".xml"||!androidDocument(p,false,0,xml))return;
        RETURN->v_int=writeNew(path,reinterpret_cast<const unsigned char*>(xml.data()),xml.size());
    }catch(...){}
}
CK_DLL_MFUN(vector_image_export_android_animated) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);double duration=GET_NEXT_FLOAT(ARGS);std::string xml;
        if(path.size()<4||path.substr(path.size()-4)!=".xml"||!androidDocument(p,true,duration,xml))return;
        RETURN->v_int=writeNew(path,reinterpret_cast<const unsigned char*>(xml.data()),xml.size());
    }catch(...){}
}
CK_DLL_MFUN(vector_image_export_lottie) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        double fps=GET_NEXT_FLOAT(ARGS),duration=GET_NEXT_FLOAT(ARGS);
        std::string json;
        if(path.size()<5||path.substr(path.size()-5)!=".json"||!lottieDocument(p,fps,duration,json))return;
        RETURN->v_int=writeNew(path,reinterpret_cast<const unsigned char*>(json.data()),json.size());
    }catch(...){}
}
CK_DLL_MFUN(vector_image_export_tgs) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        double duration=GET_NEXT_FLOAT(ARGS);
        std::string json;std::vector<unsigned char> bytes;
        if(!p||p->canvasW!=512||p->canvasH!=512||duration>3||path.size()<4||path.substr(path.size()-4)!=".tgs"||
           !lottieDocument(p,60,duration,json)||!lottieGzip(json,bytes)||bytes.size()>65536)return;
        RETURN->v_int=writeNew(path,bytes.data(),bytes.size());
    }catch(...){}
}
CK_DLL_MFUN(vector_image_export_smil) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        double start=GET_NEXT_FLOAT(ARGS),step=GET_NEXT_FLOAT(ARGS);
        auto count=GET_NEXT_INT(ARGS),repeat=GET_NEXT_INT(ARGS);
        if(!p||!p->canvasW||path.size()<4||path.substr(path.size()-4)!=".svg"||
            !std::isfinite(start)||!std::isfinite(step)||start<0||step<=0||count<1||count>512||
            !std::isfinite(step*count)||step*count>86400||start+step*(count-1)>1e9||
            (repeat!=0&&repeat!=1))return;
        std::vector<std::string> frames;auto defs=p->gradients;auto masks=p->masks;size_t total=0;
        const double duration=step*count;
        for(t_CKINT i=0;i<count;++i) {
            auto o=svgStream();
            o<<"<g visibility=\""<<(i==0?"visible":"hidden")<<"\">";
            std::string values=i==0?"visible":"hidden",times="0";
            if(i>0) {
                values+=";visible";times+=";"+numberAttribute(double(i)/count);
            }
            if(i+1<count) {
                values+=";hidden";times+=";"+numberAttribute(double(i+1)/count);
            }
            values+=";"+std::string(i+1==count?"visible":"hidden");times+=";1";
            o<<"<animate attributeName=\"visibility\" calcMode=\"discrete\" values=\""<<values
             <<"\" keyTimes=\""<<times<<"\" dur=\""<<duration<<"s\" repeatCount=\""
             <<(repeat?"indefinite":"1")<<"\" fill=\"freeze\"/>";
            std::string frame=o.str();size_t budget=0;
            for(const auto &node:p->shapes) {
                std::string out;
                if(!sampleNode(p,node,start+i*step,0,budget,out,defs,masks)||out.size()>16*1024*1024-frame.size())return;
                frame+=out;
            }
            frame+="</g>";
            if(frame.size()>16*1024*1024-total)return;
            total+=frame.size();frames.push_back(std::move(frame));
        }
        auto svg=VectorImageState::document(p->canvasW,p->canvasH,frames,defs,masks,{});
        if(svg.empty())return;
        RETURN->v_int=writeNew(path,reinterpret_cast<const unsigned char *>(svg.data()),svg.size());
    }catch(...){}
}
namespace {
using AnimationWand=std::unique_ptr<MagickWand,decltype(&DestroyMagickWand)>;
AnimationWand animationWand() {
    static std::once_flag init;
    std::call_once(init,[]{MagickWandGenesis();});
    return AnimationWand(NewMagickWand(),DestroyMagickWand);
}
bool exportRasterAnimation(VectorImageState *p,const std::string &path,t_CKINT w,t_CKINT h,double start,double step,t_CKINT count,t_CKINT loops,t_CKINT quality) {
    const bool gif=path.size()>=4&&path.substr(path.size()-4)==".gif";
    const bool webp=path.size()>=5&&path.substr(path.size()-5)==".webp";
    if(!p||(!gif&&!webp)||!temporalRange(w,h,start,step,count)||count<2||count>512||
       static_cast<uint64_t>(w)*h*count>16777216||loops<0||loops>65535||quality<0||quality>100||
       step<(gif?0.01:0.001)||step>60)return false;
    const char *format=gif?"GIF":"WEBP";
    const size_t ticks=gif?100:1000;
    auto list=animationWand();if(!list)return false;
    if(MagickSetFormat(list.get(),format)==MagickFalse)return false;
    std::vector<unsigned char> rgba(static_cast<size_t>(w)*h*4);
    for(t_CKINT i=0;i<count;++i) {
        auto handle=sampledHandle(p,start+step*i);if(!handle)return false;
        auto surface=p->rasterize(static_cast<int>(w),static_cast<int>(h),handle.get());
        if(!surface)return false;
        cairo_surface_flush(surface.get());
        const auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data||stride<w*4)return false;
        for(t_CKINT y=0;y<h;++y)for(t_CKINT x=0;x<w;++x){
            uint32_t pixel;
            std::memcpy(&pixel,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned a=pixel>>24;
            size_t j=(static_cast<size_t>(y)*w+x)*4;
            for(int c=0;c<3;++c){
                unsigned premul=(pixel>>(16-8*c))&255;
                rgba[j+c]=a?static_cast<unsigned char>(std::min(255u,(premul*255+a/2)/a)):0;
            }
            rgba[j+3]=gif?(a>=128?255:0):static_cast<unsigned char>(a);
        }
        auto frame=animationWand();if(!frame)return false;
        auto delay=std::llround((i+1)*step*ticks)-std::llround(i*step*ticks);
        if(delay<1||MagickConstituteImage(frame.get(),w,h,"RGBA",CharPixel,rgba.data())==MagickFalse||
           MagickSetImageDepth(frame.get(),8)==MagickFalse||
           MagickSetImageFormat(frame.get(),format)==MagickFalse||
           MagickSetImagePage(frame.get(),w,h,0,0)==MagickFalse||
           MagickSetImageTicksPerSecond(frame.get(),ticks)==MagickFalse||
           MagickSetImageDelay(frame.get(),static_cast<size_t>(delay))==MagickFalse||
           MagickSetImageIterations(frame.get(),static_cast<size_t>(loops))==MagickFalse||
           MagickSetImageDispose(frame.get(),BackgroundDispose)==MagickFalse||
           MagickSetImageCompressionQuality(frame.get(),static_cast<size_t>(quality))==MagickFalse||
           MagickAddImage(list.get(),frame.get())==MagickFalse)return false;
    }
    MagickSetFirstIterator(list.get());
    size_t size=0;
    std::unique_ptr<unsigned char,decltype(&MagickRelinquishMemory)> blob(MagickGetImagesBlob(list.get(),&size),MagickRelinquishMemory);
    if(!blob||size<12||size>128*1024*1024)return false;
    if(gif&&std::memcmp(blob.get(),"GIF",3)!=0)return false;
    if(webp&&(std::memcmp(blob.get(),"RIFF",4)!=0||std::memcmp(blob.get()+8,"WEBP",4)!=0))return false;
    return writeNew(path,blob.get(),size);
}
}
CK_DLL_MFUN(vector_image_export_raster_animation) {
    RETURN->v_int=0;
    try{
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        double start=GET_NEXT_FLOAT(ARGS),step=GET_NEXT_FLOAT(ARGS);
        auto count=GET_NEXT_INT(ARGS),loops=GET_NEXT_INT(ARGS),quality=GET_NEXT_INT(ARGS);
        RETURN->v_int=exportRasterAnimation(p,path,w,h,start,step,count,loops,quality);
    }catch(...){}
}
namespace {
Handle sampledSelectionHandle(const VectorImageState *p,double t,Chuck_DL_Api::ArrayInt a,CK_DL_API API) {
    if(!p||!p->canvasW||!a||!std::isfinite(t)||t<0||t>1e9)return Handle(nullptr,g_object_unref);
        auto n=API->object->array_int_size(a);if(n<1||n>256)return Handle(nullptr,g_object_unref);
        std::vector<size_t> ids;
        for(t_CKINT j=0;j<n;++j){
            auto i=API->object->array_int_get_idx(a,j);
            if(i<0||static_cast<size_t>(i)>=p->shapes.size()||std::find(ids.begin(),ids.end(),static_cast<size_t>(i))!=ids.end())return Handle(nullptr,g_object_unref);
            ids.push_back(static_cast<size_t>(i));
        }
        std::sort(ids.begin(),ids.end());
        std::vector<std::string> items;auto defs=p->gradients;auto masks=p->masks;size_t budget=0,total=0;
        for(auto i:ids){
            std::string out;
            if(!sampleNode(p,p->shapes[i],t,0,budget,out,defs,masks)||out.size()>16*1024*1024-total)return Handle(nullptr,g_object_unref);
            total+=out.size();if(!out.empty())items.push_back(std::move(out));
        }
        auto svg=VectorImageState::document(p->canvasW,p->canvasH,items,defs,masks,{});
        if(svg.empty())return Handle(nullptr,g_object_unref);
        Handle handle(rsvg_handle_new_from_data(reinterpret_cast<const guint8 *>(svg.data()),svg.size(),nullptr),g_object_unref);
        return handle;

}
}
CK_DLL_MFUN(vector_image_render_selection_at) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);double t=GET_NEXT_FLOAT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->canvasW||!a||w<1||w>4096||h<1||h>4096||!std::isfinite(t)||t<0||t>1e9)return;
        auto handle=sampledSelectionHandle(p,t,a,API);if(!handle)return;
        auto surface=p->rasterize(static_cast<int>(w),static_cast<int>(h),handle.get());
        RETURN->v_int=temporalPng(surface.get(),path);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_export_selection_pixels) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);double t=GET_NEXT_FLOAT(ARGS);
        auto ids=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!a||w<1||w>4096||h<1||h>4096||API->object->array_int_size(a)!=w*h*4)return;
        auto handle=sampledSelectionHandle(p,t,ids,API);if(!handle)return;
        auto surface=p->rasterize(w,h,handle.get());if(!surface)return;
        auto *data=cairo_image_surface_get_data(surface.get());if(!data)return;
        int stride=cairo_image_surface_get_stride(surface.get());
        for(int y=0;y<h;++y)for(int x=0;x<w;++x){
            uint32_t v;std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24;t_CKINT k=(static_cast<t_CKINT>(y)*w+x)*4;
            for(int c=0;c<3;++c){unsigned q=(v>>(16-8*c))&255;API->object->array_int_set_idx(a,k+c,alpha?std::min(255u,(q*255+alpha/2)/alpha):0);}
            API->object->array_int_set_idx(a,k+3,alpha);
        }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(vector_image_render_at) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);double time=GET_NEXT_FLOAT(ARGS);
        if(!p||w<1||w>4096||h<1||h>4096)return;
        auto handle=sampledHandle(p,time);if(!handle)return;
        auto surface=p->rasterize(static_cast<int>(w),static_cast<int>(h),handle.get());
        RETURN->v_int=temporalPng(surface.get(),path);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_render_sequence) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto prefix=GET_NEXT_STRING_SAFE(ARGS);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);double start=GET_NEXT_FLOAT(ARGS),step=GET_NEXT_FLOAT(ARGS);
        auto count=GET_NEXT_INT(ARGS);
        if(!p||prefix.empty()||!temporalRange(w,h,start,step,count))return;
        // Report the number actually written; existing files are never overwritten.
        for(t_CKINT i=0;i<count;++i) {
            auto name=svgStream();name<<prefix<<std::setw(6)<<std::setfill('0')<<i<<".png";
            auto handle=sampledHandle(p,start+step*i);if(!handle)return;
            auto surface=p->rasterize(static_cast<int>(w),static_cast<int>(h),handle.get());
            if(!temporalPng(surface.get(),name.str()))return;
            ++RETURN->v_int;
        }
    }catch(...){}
}
CK_DLL_MFUN(vector_image_render_spritesheet) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);double start=GET_NEXT_FLOAT(ARGS),step=GET_NEXT_FLOAT(ARGS);
        auto count=GET_NEXT_INT(ARGS),columns=GET_NEXT_INT(ARGS);
        if(!p||!temporalRange(w,h,start,step,count)||columns<1||columns>count)return;
        auto rows=(count+columns-1)/columns;
        if(w*columns>4096||h*rows>4096)return;
        std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)> sheet(
            cairo_image_surface_create(CAIRO_FORMAT_ARGB32,static_cast<int>(w*columns),static_cast<int>(h*rows)),cairo_surface_destroy);
        if(cairo_surface_status(sheet.get())!=CAIRO_STATUS_SUCCESS)return;
        std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(sheet.get()),cairo_destroy);
        for(t_CKINT i=0;i<count;++i) {
            auto handle=sampledHandle(p,start+step*i);if(!handle)return;
            auto surface=p->rasterize(static_cast<int>(w),static_cast<int>(h),handle.get());
            if(!surface)return;
            double x=static_cast<double>((i%columns)*w),y=static_cast<double>((i/columns)*h);
            cairo_save(cr.get());cairo_rectangle(cr.get(),x,y,w,h);cairo_clip(cr.get());
            cairo_set_source_surface(cr.get(),surface.get(),x,y);cairo_paint(cr.get());cairo_restore(cr.get());
            if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS)return;
        }
        RETURN->v_int=temporalPng(sheet.get(),path);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_export_at) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API); auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS); double t=GET_NEXT_FLOAT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p || !a || w<1 || w>4096 || h<1 || h>4096 || API->object->array_int_size(a)!=w*h*4) return;
        auto sampled=sampledHandle(p,t);
        if(!sampled) return;
        auto surface=p->rasterize(w,h,sampled.get());
        if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24;
            t_CKINT i=(static_cast<t_CKINT>(y)*w+x)*4;
            for(int c=0;c<3;++c) {
                unsigned q=(v>>(16-8*c))&255;
                API->object->array_int_set_idx(a,i+c,alpha?std::min(255u,(q*255+alpha/2)/alpha):0);
            }
            API->object->array_int_set_idx(a,i+3,alpha);
        }
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(vector_image_waveform) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto rgb=GET_NEXT_INT(ARGS); auto alpha=GET_NEXT_FLOAT(ARGS);
        if(!p||w<1||w>4096||h<1||h>4096||!a||!color(rgb,alpha)) return;
        auto n=API->object->array_float_size(a);
        if(n<2||n>8192||n%2) return;
        auto o=svgStream(); o<<"<path d=\"";
        double step=2.0*w/n;
        for(t_CKINT i=0;i<n;i+=2) {
            double lo=API->object->array_float_get_idx(a,i);
            double hi=API->object->array_float_get_idx(a,i+1);
            if(!std::isfinite(lo)||!std::isfinite(hi)||lo< -1||hi>1||lo>hi) return;
            double x=(i/2)*step;
            double top=(1-hi)*0.5*(h-1);
            double bottom=(1-lo)*0.5*(h-1)+1;
            o<<"M "<<x<<' '<<top<<" H "<<x+step<<" V "<<bottom<<" H "<<x<<" Z ";
        }
        o<<"\""<<style(rgb,alpha,false)<<"/>";
        if(p->replaceDocument(w,h,{o.str()},{})) { p->resetDocumentProperties(); p->reset(); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_alpha) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a||w<1||w>4096||h<1||h>4096||
           API->object->array_int_size(a)!=w*h) return;
        auto surface=p->rasterize(w,h);
        if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            API->object->array_int_set_idx(a,static_cast<size_t>(y)*w+x,v>>24);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
// Convert a thresholded raster selection into a compound path of horizontal
// runs. Exact at native pixel resolution; no contour simplification.
CK_DLL_MFUN(vector_image_import_selection) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto threshold=GET_NEXT_INT(ARGS),rgb=GET_NEXT_INT(ARGS);
        auto alpha=GET_NEXT_FLOAT(ARGS);
        if(!p||!a||w<1||w>4096||h<1||h>4096||w*h>4194304||
           threshold<1||threshold>255||!color(rgb,alpha)||
           API->object->array_int_size(a)!=w*h)return;
        std::vector<unsigned char> selected(static_cast<size_t>(w)*h);
        for(size_t i=0;i<selected.size();i++){
            auto v=API->object->array_int_get_idx(a,i);
            if(v<0||v>255)return;
            selected[i]=v>=threshold;
        }
        auto o=svgStream();size_t runs=0;
        for(int y=0;y<h;y++)for(int x=0;x<w;){
            if(!selected[static_cast<size_t>(y)*w+x]){x++;continue;}
            int end=x+1;
            while(end<w&&selected[static_cast<size_t>(y)*w+end])end++;
            if(++runs>819)return; // five explicit commands per run, <=4096.
            if(runs>1)o<<' ';
            o<<"M "<<x<<' '<<y<<" L "<<end<<' '<<y<<" L "<<end<<' '<<y+1
             <<" L "<<x<<' '<<y+1<<" Z";
            x=end;
        }
        std::vector<std::string> shapes;
        if(runs)shapes.push_back("<path d=\""+o.str()+"\""+style(rgb,alpha,false)+"/>");
        if(p->replaceDocument(w,h,std::move(shapes),{})){p->resetDocumentProperties(); p->reset(); RETURN->v_int=1;}
    }catch(...){}
}

CK_DLL_MFUN(vector_image_add_embedded_image) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),dw=GET_NEXT_FLOAT(ARGS),dh=GET_NEXT_FLOAT(ARGS);
        std::string uri;
        if(!p||!p->canvasW||!coord(x)||!coord(y)||!coord(dw)||!coord(dh)||dw<=0||dh<=0||!embeddedPngPixels(w,h,a,API,uri))return;
        auto o=svgStream();o<<"<image x=\""<<x<<"\" y=\""<<y<<"\" width=\""<<dw<<"\" height=\""<<dh<<"\" preserveAspectRatio=\"none\" xlink:href=\""<<uri<<"\"/>";
        RETURN->v_int=p->addShape(o.str());
    }catch(...) {}
}
namespace {
bool embeddedPngFile(const std::string &path,std::string &uri) {
    std::ifstream in(path,std::ios::binary|std::ios::ate);
    if(!in)return false;
    auto n=in.tellg();
    if(n<33||n>9*1024*1024)return false;
    std::vector<unsigned char> bytes(static_cast<size_t>(n));
    in.seekg(0);
    if(!in.read(reinterpret_cast<char*>(bytes.data()),static_cast<std::streamsize>(bytes.size())))return false;
    std::unique_ptr<gchar,decltype(&g_free)> b64(g_base64_encode(bytes.data(),bytes.size()),g_free);
    if(!b64)return false;
    uri="data:image/png;base64,"+std::string(b64.get());
    return embeddedPngValid(uri);
}
}
// Shared PNG resources reuse the existing acyclic composition table.
namespace {
// Change a shared font family in every editable text outline, including nested definitions.
bool replaceTextFamily(std::string &node,const std::string &oldFamily,const std::string &newFamily,size_t &changed) {
    if(shapeTag(node)=="g") {
        std::vector<std::string> children;
        if(!groupChildren(node,children))return false;
        for(auto &child:children)if(!replaceTextFamily(child,oldFamily,newFamily,changed))return false;
        node=packGroup(children,node);
        return true;
    }
    std::string marker;
    if(!shapeAttribute(node,"data-ck-font",marker))return true;
    std::string text,family,d;double size,x,y;int weight;bool italic;
    if(!textMetadata(node,text,family,size,weight,italic,x,y))return false;
    if(family!=oldFamily)return true;
    if(!textOutline(text,newFamily,size,weight,italic,x,y,d)||
       !replaceAttribute(node,"d",d)||!replaceAttribute(node,"data-ck-font",textHex(newFamily)))return false;
    ++changed;return true;
}
}
CK_DLL_MFUN(vector_image_replace_shared_font) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);auto oldFamily=GET_NEXT_STRING_SAFE(ARGS);auto newFamily=GET_NEXT_STRING_SAFE(ARGS);
        if(!sharedUnlocked(p)||oldFamily.empty()||newFamily.empty()||oldFamily.size()>256||newFamily.size()>256||
           !g_utf8_validate(oldFamily.c_str(),static_cast<gssize>(oldFamily.size()),nullptr)||
           !g_utf8_validate(newFamily.c_str(),static_cast<gssize>(newFamily.size()),nullptr))return;
        auto next=p->shapes,defs=p->compositions;size_t changed=0;
        for(auto *items:{&next,&defs})for(auto &node:*items)
            if(!replaceTextFamily(node,oldFamily,newFamily,changed))return;
        if(!changed){RETURN->v_int=0;return;}
        if(p->replaceDocument(p->canvasW,p->canvasH,std::move(next),p->gradients,p->masks,&defs))
            RETURN->v_int=static_cast<t_CKINT>(changed);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_create_shared_png) {
    RETURN->v_int=-1;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        double w=GET_NEXT_FLOAT(ARGS),h=GET_NEXT_FLOAT(ARGS);std::string uri;
        if(!p||!p->canvasW||p->compositions.size()>=16||!coord(w)||!coord(h)||w<=0||h<=0||!embeddedPngFile(path,uri))return;
        auto o=svgStream();o<<"<image x=\"0\" y=\"0\" width=\""<<w<<"\" height=\""<<h<<"\" preserveAspectRatio=\"none\" xlink:href=\""<<uri<<"\"/>";
        auto defs=p->compositions;auto id=defs.size();
        defs.push_back(compositionDefinition(id,o.str()));
        if(p->replaceDocument(p->canvasW,p->canvasH,p->shapes,p->gradients,p->masks,&defs))
            RETURN->v_int=static_cast<t_CKINT>(id);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_replace_shared_png) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto id=GET_NEXT_INT(ARGS);auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!sharedUnlocked(p)||id<0||static_cast<size_t>(id)>=p->compositions.size())return;
        std::vector<std::string> children;
        if(!groupChildren(p->compositions[id],children)||children.size()!=1||shapeTag(children[0])!="image")return;
        std::string oldUri,uri;
        if(!shapeAttribute(children[0],"xlink:href",oldUri)||!embeddedPngValid(oldUri)||!embeddedPngFile(path,uri))return;
        if(!replaceAttribute(children[0],"xlink:href",uri))return;
        auto defs=p->compositions;
        defs[id]=packGroup(children,defs[id]);
        RETURN->v_int=p->replaceDocument(p->canvasW,p->canvasH,p->shapes,p->gradients,p->masks,&defs);
    }catch(...){}
}
// Explicit local file association with an embedded rendering snapshot.
// Never authorize external resource loading in librsvg.
CK_DLL_MFUN(vector_image_import_linked_png) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),w=GET_NEXT_FLOAT(ARGS),h=GET_NEXT_FLOAT(ARGS);
        std::string uri;
        if(!p||!p->canvasW||path.empty()||path.size()>4096||
           !g_utf8_validate(path.c_str(),static_cast<gssize>(path.size()),nullptr)||
           !coord(x)||!coord(y)||!coord(w)||!coord(h)||w<=0||h<=0||
           !embeddedPngFile(path,uri))return;
        auto o=svgStream();
        o<<"<image x=\""<<x<<"\" y=\""<<y<<"\" width=\""<<w<<"\" height=\""<<h
         <<"\" preserveAspectRatio=\"none\" xlink:href=\""<<uri<<"\" data-ck-png-source=\""<<textHex(path)<<"\"/>";
        RETURN->v_int=p->addShape(o.str());
    }catch(...){}
}
CK_DLL_MFUN(vector_image_refresh_linked_png) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);
        auto *node=shapeAt(p,i);
        std::string source,path,uri;
        if(!node||shapeTag(*node)!="image"||hasLockedLayer(*node)||
           !shapeAttribute(*node,"data-ck-png-source",source)||!textUnhex(source,path)||
           !embeddedPngFile(path,uri))return;
        auto next=p->shapes;
        if(replaceAttribute(next[i],"xlink:href",uri))
            RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_linked_png_source) {
    std::string source,path;
    try {
        auto *node=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        if(!node||shapeTag(*node)!="image"||!shapeAttribute(*node,"data-ck-png-source",source)||!textUnhex(source,path))path.clear();
    }catch(...){path.clear();}
    RETURN->v_string=API->object->create_string(VM,path.c_str(),FALSE);
}
CK_DLL_MFUN(vector_image_relink_png) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto *node=shapeAt(p,i);
        if(!node||shapeTag(*node)!="image"||hasLockedLayer(*node)||path.size()>4096||
           !g_utf8_validate(path.c_str(),static_cast<gssize>(path.size()),nullptr))return;
        auto next=p->shapes;auto &item=next[i];
        if(path.empty()) {
            // Detach only the header attribute, preserving the embedded snapshot.
            std::string old;
            if(!shapeAttribute(item,"data-ck-png-source",old)||
               !setHeaderAttribute(item,"data-ck-png-source",""))return;
        } else {
            std::string uri;
            if(!embeddedPngFile(path,uri)||!replaceAttribute(item,"xlink:href",uri)||
               !putAttribute(item,"data-ck-png-source",textHex(path)))return;
        }
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_import_png) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto path=GET_NEXT_STRING_SAFE(ARGS);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),w=GET_NEXT_FLOAT(ARGS),h=GET_NEXT_FLOAT(ARGS);
        std::string uri;
        if(!p||!p->canvasW||!coord(x)||!coord(y)||!coord(w)||!coord(h)||w<=0||h<=0||!embeddedPngFile(path,uri))return;
        auto o=svgStream();o<<"<image x=\""<<x<<"\" y=\""<<y<<"\" width=\""<<w<<"\" height=\""<<h<<"\" preserveAspectRatio=\"none\" xlink:href=\""<<uri<<"\"/>";
        RETURN->v_int=p->addShape(o.str());
    }catch(...){}
}
CK_DLL_MFUN(vector_image_replace_png) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto *s=shapeAt(p,i);std::string uri;
        if(!s||shapeTag(*s)!="image"||hasLockedLayer(*s)||!embeddedPngFile(path,uri))return;
        auto next=p->shapes;
        if(replaceAttribute(next[i],"xlink:href",uri))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_get_embedded_image_size) {
    RETURN->v_int=0;
    try {
        auto *node=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!node||shapeTag(*node)!="image"||!out||API->object->array_int_size(out)!=2)return;
        std::string uri;
        if(!shapeAttribute(*node,"xlink:href",uri)||!embeddedPngValid(uri))return;
        const std::string prefix="data:image/png;base64,";
        gsize bytes=0;
        std::unique_ptr<guchar,decltype(&g_free)> raw(g_base64_decode(uri.c_str()+prefix.size(),&bytes),g_free);
        if(!raw||bytes<33)return;
        auto be=[&](size_t p)->uint32_t {
            return (uint32_t(raw.get()[p])<<24)|(uint32_t(raw.get()[p+1])<<16)|
                   (uint32_t(raw.get()[p+2])<<8)|uint32_t(raw.get()[p+3]);
        };
        auto width=be(16),height=be(20);
        API->object->array_int_set_idx(out,0,static_cast<t_CKINT>(width));
        API->object->array_int_set_idx(out,1,static_cast<t_CKINT>(height));
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(vector_image_get_image_rect) {
    RETURN->v_int=0;
    try {
        auto *s=shapeAt(vectorState(SELF,API),GET_NEXT_INT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        std::vector<double> v;
        if(!s||shapeTag(*s)!="image"||!out||API->object->array_float_size(out)!=4||!parseGeometry(*s,v)||v.size()!=4)return;
        for(int j=0;j<4;++j)API->object->array_float_set_idx(out,j,v[j]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(vector_image_set_image_rect) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),w=GET_NEXT_FLOAT(ARGS),h=GET_NEXT_FLOAT(ARGS);
        auto *s=shapeAt(p,i);
        if(!s||shapeTag(*s)!="image"||!coord(x)||!coord(y)||!coord(w)||!coord(h)||w<=0||h<=0)return;
        auto next=p->shapes;
        const char *keys[]={"x","y","width","height"};double values[]={x,y,w,h};
        for(int j=0;j<4;++j){auto o=svgStream();o<<values[j];if(!replaceAttribute(next[i],keys[j],o.str()))return;}
        RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...){}
}
CK_DLL_MFUN(vector_image_replace_embedded_image) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto i=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));auto *s=shapeAt(p,i);std::string uri;
        if(!s||shapeTag(*s)!="image"||hasLockedLayer(*s)||!embeddedPngPixels(w,h,a,API,uri))return;
        auto next=p->shapes;
        if(replaceAttribute(next[i],"xlink:href",uri))RETURN->v_int=p->replaceShapes(p->canvasW,p->canvasH,std::move(next));
    }catch(...) {}
}
namespace {
// Four-connected regions, oriented pixel edges, deterministic right-turn contour traversal.
// Retain holes with even-odd fill; collapse collinear edge runs.
bool traceRegion(const std::vector<int> &region,const std::vector<int> &labels,int label,int w,int h,std::string &d,double smoothing) {
    struct Edge {int x,y,dir;bool used=false;};
    std::vector<Edge> edges;
    std::map<std::pair<int,int>,std::vector<size_t>> outgoing;
    auto add=[&](int x,int y,int dir) {
        outgoing[{x,y}].push_back(edges.size());edges.push_back({x,y,dir,false});
    };
    auto same=[&](int x,int y) {return x>=0&&y>=0&&x<w&&y<h&&labels[y*w+x]==label;};
    for(int i:region) {
        int x=i%w,y=i/w;
        if(!same(x,y-1))add(x,y,0);
        if(!same(x+1,y))add(x+1,y,1);
        if(!same(x,y+1))add(x+1,y+1,2);
        if(!same(x-1,y))add(x,y+1,3);
        if(edges.size()>262144)return false;
    }
    const int dx[]={1,0,-1,0},dy[]={0,1,0,-1};
    auto o=svgStream();size_t commands=0;
    for(size_t first=0;first<edges.size();++first) {
        if(edges[first].used)continue;
        size_t cur=first;std::vector<std::pair<int,int>> points;
        do {
            auto &e=edges[cur];if(e.used)return false;
            e.used=true;points.push_back({e.x,e.y});
            int x=e.x+dx[e.dir],y=e.y+dy[e.dir];
            if(x==edges[first].x&&y==edges[first].y)break;
            auto it=outgoing.find({x,y});if(it==outgoing.end())return false;
            size_t next=edges.size();int best=5;
            for(size_t candidate:it->second) {
                if(edges[candidate].used)continue;
                int turn=(edges[candidate].dir-e.dir+4)%4;
                int rank=turn==1?0:turn==0?1:turn==3?2:3;
                if(rank<best){best=rank;next=candidate;}
            }
            if(next==edges.size())return false;cur=next;
        }while(true);
        std::vector<std::pair<int,int>> corners;
        for(size_t j=0;j<points.size();++j) {
            const auto &a=points[(j+points.size()-1)%points.size()],&b=points[j],&c=points[(j+1)%points.size()];
            if((a.first==b.first&&b.first==c.first)||(a.second==b.second&&b.second==c.second))continue;
            corners.push_back(b);
        }
        size_t needed=smoothing>0?2*corners.size()+2:corners.size()+1;
        if(corners.size()<3||commands+needed>4096)return false;
        commands+=needed;
        if(smoothing==0) {
            for(size_t j=0;j<corners.size();++j)o<<(j?" L ":" M ")<<corners[j].first<<' '<<corners[j].second;
        } else {
            auto point=[&](size_t j,size_t neighbor) {
                const auto &a=corners[j],&b=corners[neighbor];
                o<<a.first+(b.first-a.first)*smoothing<<' '<<a.second+(b.second-a.second)*smoothing;
            };
            size_t n=corners.size();
            o<<" M ";point(0,n-1);
            for(size_t j=0;j<n;++j) {
                if(j){o<<" L ";point(j,j-1);}
                o<<" Q "<<corners[j].first<<' '<<corners[j].second<<' ';point(j,(j+1)%n);
            }
        }
        o<<" Z";
    }
    return canonicalPath(o.str(),d);
}
}
// Inspect exact visible RGB frequencies before passing a palette to tracePixels.
CK_DLL_MFUN(vector_image_trace_color_frequency) {
    RETURN->v_int=-1;
    try {
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto rgb=GET_NEXT_INT(ARGS),threshold=GET_NEXT_INT(ARGS);
        if(!a||rgb<0||rgb>0xffffff||threshold<0||threshold>255)return;
        auto n=API->object->array_int_size(a);
        if(n<4||n%4||n>4194304)return;
        t_CKINT count=0;
        for(t_CKINT i=0;i<n;i+=4){
            int v[4];
            for(int c=0;c<4;++c){auto z=API->object->array_int_get_idx(a,i+c);if(z<0||z>255)return;v[c]=static_cast<int>(z);}
            if(v[3]&&v[3]>=threshold&&((v[0]<<16)|(v[1]<<8)|v[2])==rgb)++count;
        }
        RETURN->v_int=count;
    }catch(...){}
}
CK_DLL_MFUN(vector_image_detect_palette) {
    RETURN->v_int=-1;
    try {
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto threshold=GET_NEXT_INT(ARGS);
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!a||!out||threshold<0||threshold>255)return;
        auto n=API->object->array_int_size(a),capacity=API->object->array_int_size(out);
        if(n<4||n%4||n>4194304||capacity<1||capacity>256)return;
        std::map<int,int> frequencies;
        for(t_CKINT i=0;i<n;i+=4) {
            int v[4];
            for(int c=0;c<4;++c){auto z=API->object->array_int_get_idx(a,i+c);if(z<0||z>255)return;v[c]=static_cast<int>(z);}
            if(v[3]&&v[3]>=threshold)++frequencies[(v[0]<<16)|(v[1]<<8)|v[2]];
        }
        std::vector<std::pair<int,int>> colors(frequencies.begin(),frequencies.end());
        std::sort(colors.begin(),colors.end(),[](const auto &x,const auto &y){return x.second!=y.second?x.second>y.second:x.first<y.first;});
        auto count=std::min(static_cast<size_t>(capacity),colors.size());
        for(size_t j=0;j<static_cast<size_t>(capacity);++j)API->object->array_int_set_idx(out,j,j<count?colors[j].first:-1);
        RETURN->v_int=static_cast<t_CKINT>(count);
    }catch(...){}
}
namespace {
void tracePixelsImpl(VectorImageState *p,t_CKINT w,t_CKINT h,Chuck_DL_Api::ArrayInt a,Chuck_DL_Api::ArrayInt palette,t_CKINT mode,t_CKINT threshold,t_CKINT invert,t_CKINT tolerance,t_CKINT minArea,t_CKINT output,t_CKINT expand,double smoothing,CK_DL_API API,Chuck_DL_Return *RETURN) {
        if(expand<0||expand>16||!std::isfinite(smoothing)||smoothing<0||smoothing>0.5||!p||!a||!palette||w<1||h<1||w>4096||h>4096||w*h>1048576||
           API->object->array_int_size(a)!=w*h*4||mode<0||mode>1||threshold<0||threshold>255||
           (invert!=0&&invert!=1)||tolerance<0||tolerance>442||minArea<1||minArea>w*h||output<0||output>0xffffff)return;
        auto n=API->object->array_int_size(palette);if(n<0||n>256)return;
        std::vector<int> colors;
        for(t_CKINT i=0;i<n;++i){auto v=API->object->array_int_get_idx(palette,i);if(v<0||v>0xffffff)return;colors.push_back(static_cast<int>(v));}
        std::vector<int> pixels(w*h,-1),labels(w*h,-1);
        for(size_t i=0;i<pixels.size();++i) {
            int v[4];for(int c=0;c<4;++c){auto z=API->object->array_int_get_idx(a,i*4+c);if(z<0||z>255)return;v[c]=static_cast<int>(z);}
            int alpha=invert?255-v[3]:v[3];if(alpha==0||alpha<threshold)continue;
            if(mode==1){pixels[i]=static_cast<int>(output);continue;}
            int rgb=(v[0]<<16)|(v[1]<<8)|v[2],best=442*442+1,chosen=rgb;
            for(int color:colors) {
                int r=v[0]-((color>>16)&255),g=v[1]-((color>>8)&255),b=v[2]-(color&255);
                int dist=r*r+g*g+b*b;if(dist<best){best=dist;chosen=color;}
            }
            if(!colors.empty()&&best>tolerance*tolerance)continue;
            pixels[i]=chosen;
        }
        // Multi-source Manhattan dilation; existing colors are never overwritten.
        if(expand) {
            std::vector<int> frontier;frontier.reserve(pixels.size());
            for(size_t i=0;i<pixels.size();++i)if(pixels[i]>=0)frontier.push_back(static_cast<int>(i));
            size_t begin=0,end=frontier.size();
            for(t_CKINT pass=0;pass<expand&&begin<end;++pass) {
                for(size_t j=begin;j<end;++j) {
                    int k=frontier[j],x=k%w,y=k/w;
                    int ns[]={x?k-1:-1,x+1<w?k+1:-1,y?k-static_cast<int>(w):-1,y+1<h?k+static_cast<int>(w):-1};
                    for(int q:ns)if(q>=0&&pixels[q]<0){pixels[q]=pixels[k];frontier.push_back(q);}
                }
                begin=end;end=frontier.size();
            }
        }
        std::vector<std::string> shapes;int label=0;
        for(int i=0;i<w*h;++i) {
            if(pixels[i]<0||labels[i]>=0)continue;
            std::vector<int> region{ i };labels[i]=label;
            for(size_t j=0;j<region.size();++j) {
                int k=region[j],x=k%w,y=k/w;
                int neighbors[]={x? k-1:-1,x+1<w?k+1:-1,y?k-static_cast<int>(w):-1,y+1<h?k+static_cast<int>(w):-1};
                for(int q:neighbors)if(q>=0&&labels[q]<0&&pixels[q]==pixels[i]){labels[q]=label;region.push_back(q);}
            }
            if(region.size()>=static_cast<size_t>(minArea)) {
                if(shapes.size()>=4096)return;
                std::string d;if(!traceRegion(region,labels,label,static_cast<int>(w),static_cast<int>(h),d,smoothing))return;
                shapes.push_back("<path d=\""+d+"\""+style(pixels[i],1,false)+" fill-rule=\"evenodd\"/>");
            }
            ++label;
        }
        if(p->replaceDocument(w,h,std::move(shapes),{})){p->resetDocumentProperties();p->reset();RETURN->v_int=1;}
}
}
CK_DLL_MFUN(vector_image_trace_pixels) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto palette=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto mode=GET_NEXT_INT(ARGS),threshold=GET_NEXT_INT(ARGS),invert=GET_NEXT_INT(ARGS),tolerance=GET_NEXT_INT(ARGS),minArea=GET_NEXT_INT(ARGS),output=GET_NEXT_INT(ARGS);
        tracePixelsImpl(p,w,h,a,palette,mode,threshold,invert,tolerance,minArea,output,0,0,API,RETURN);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_trace_contours) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto palette=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto mode=GET_NEXT_INT(ARGS),threshold=GET_NEXT_INT(ARGS),invert=GET_NEXT_INT(ARGS),tolerance=GET_NEXT_INT(ARGS),minArea=GET_NEXT_INT(ARGS),output=GET_NEXT_INT(ARGS);
        auto expand=GET_NEXT_INT(ARGS);double smoothing=GET_NEXT_FLOAT(ARGS);
        tracePixelsImpl(p,w,h,a,palette,mode,threshold,invert,tolerance,minArea,output,expand,smoothing,API,RETURN);
    }catch(...){}
}
CK_DLL_MFUN(vector_image_import_pixels) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a||w<1||w>4096||h<1||h>4096||w*h>4194304||
           API->object->array_int_size(a)!=w*h*4) return;
        std::vector<uint32_t> pixels(w*h);
        for(size_t i=0;i<pixels.size();++i) {
            uint32_t packed=0;
            for(int c=0;c<4;++c) {
                auto v=API->object->array_int_get_idx(a,4*i+c);
                if(v<0||v>255) return;
                packed=(packed<<8)|static_cast<uint32_t>(v);
            }
            pixels[i]=packed;
        }
        std::vector<std::string> shapes;
        for(int y=0;y<h;++y) for(int x=0;x<w;) {
            uint32_t v=pixels[y*w+x];
            int end=x+1;
            while(end<w&&pixels[y*w+end]==v) ++end;
            if(v&255u) {
                if(shapes.size()>=4096) return;
                auto o=svgStream();
                o<<"<rect x=\""<<x<<"\" y=\""<<y<<"\" width=\""<<end-x
                 <<"\" height=\"1\""<<style(v>>8,(v&255u)/255.0,false)<<"/>";
                shapes.push_back(o.str());
            }
            x=end;
        }
        if(p->replaceDocument(w,h,std::move(shapes),{})) { p->resetDocumentProperties(); p->reset(); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_import_triangles) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a||w<1||h<1||w>4096||h>4096) return;
        auto n=API->object->array_float_size(a);
        if(n<7||n>4096*7||n%7) return;
        std::vector<std::string> shapes;
        for(t_CKINT i=0;i<n;i+=7) {
            double v[6];
            for(int k=0;k<6;++k) {
                v[k]=API->object->array_float_get_idx(a,i+k);
                if(!coord(v[k])) return;
            }
            double rgb=API->object->array_float_get_idx(a,i+6);
            if(!std::isfinite(rgb)||rgb<0||rgb>0xffffff||std::floor(rgb)!=rgb) return;
            double area=(v[2]-v[0])*(v[5]-v[1])-(v[3]-v[1])*(v[4]-v[0]);
            if(area==0) continue;
            auto o=svgStream(); o<<"<polygon points=\"";
            for(int k=0;k<6;k+=2) o<<v[k]<<','<<v[k+1]<<' ';
            o<<"\""<<style(static_cast<t_CKINT>(rgb),1.0,false)<<"/>";
            shapes.push_back(o.str());
        }
        if(p->replaceDocument(w,h,std::move(shapes),{})) { p->resetDocumentProperties(); p->reset(); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_export_pitches) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto low=GET_NEXT_INT(ARGS),high=GET_NEXT_INT(ARGS),threshold=GET_NEXT_INT(ARGS),scan=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a||w<1||h<1||w>4096||h>4096||w*h>100000||
           low<0||high>127||low>high||threshold<1||threshold>255||scan<0||scan>2||
           API->object->array_int_size(a)!=w*h) return;
        auto surface=p->rasterize(w,h);
        if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(t_CKINT i=0;i<w*h;++i) {
            auto x=scan==1?i/h:i%w,y=scan==1?i%h:i/w;
            if(scan==2&&y%2) x=w-1-x;
            uint32_t v;
            std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24;
            t_CKINT pitch=-1;
            if(alpha>=static_cast<unsigned>(threshold)) {
                auto component=[&](int c) {
                    unsigned q=(v>>(16-8*c))&255;
                    return std::min(255u,(q*255+alpha/2)/alpha);
                };
                double lum=(0.2126*component(0)+0.7152*component(1)+0.0722*component(2))/255.0;
                pitch=low+std::lround(std::clamp(lum,0.0,1.0)*(high-low));
            }
            API->object->array_int_set_idx(a,i,pitch);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_export_frame) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),rgb=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a||w<1||h<1||w>4096||h>4096||w*h>4194304||
           rgb<0||rgb>0xffffff||API->object->array_int_size(a)!=w*h*4) return;
        auto surface=p->rasterize(w,h);
        if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24;
            size_t i=(static_cast<size_t>(y)*w+x)*4;
            for(int c=0;c<3;++c) {
                unsigned q=(v>>(16-8*c))&255;
                unsigned bg=(rgb>>(16-8*c))&255;
                // Cairo channels are already premultiplied by alpha.
                API->object->array_int_set_idx(a,i+c,std::min(255u,q+(bg*(255-alpha)+127)/255));
            }
            API->object->array_int_set_idx(a,i+3,255);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_export_frame_at) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),rgb=GET_NEXT_INT(ARGS);
        double t=GET_NEXT_FLOAT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a||w<1||h<1||w>4096||h>4096||w*h>4194304||
           rgb<0||rgb>0xffffff||API->object->array_int_size(a)!=w*h*4) return;
        auto sampled=sampledHandle(p,t);
        if(!sampled)return;
        auto surface=p->rasterize(w,h,sampled.get());
        if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24;
            size_t i=(static_cast<size_t>(y)*w+x)*4;
            for(int c=0;c<3;++c) {
                unsigned q=(v>>(16-8*c))&255;
                unsigned bg=(rgb>>(16-8*c))&255;
                // Cairo channels are already premultiplied by alpha.
                API->object->array_int_set_idx(a,i+c,std::min(255u,q+(bg*(255-alpha)+127)/255));
            }
            API->object->array_int_set_idx(a,i+3,255);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_import_rects) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a||w<1||w>4096||h<1||h>4096) return;
        auto n=API->object->array_float_size(a);
        if(n<0||n>4096*6||n%6) return;
        std::vector<std::string> shapes;
        for(t_CKINT i=0;i<n;i+=6) {
            double v[6];
            for(int k=0;k<6;++k) v[k]=API->object->array_float_get_idx(a,i+k);
            for(int k=0;k<4;++k) if(!coord(v[k])) return;
            if(v[2]<=0||v[3]<=0||!std::isfinite(v[4])||v[4]<0||v[4]>0xffffff||
               std::floor(v[4])!=v[4]||!std::isfinite(v[5])||v[5]<0||v[5]>1) return;
            auto o=svgStream();
            o<<"<rect x=\""<<v[0]<<"\" y=\""<<v[1]<<"\" width=\""<<v[2]
             <<"\" height=\""<<v[3]<<"\""<<style(static_cast<t_CKINT>(v[4]),v[5],false)<<"/>";
            shapes.push_back(o.str());
        }
        if(p->replaceDocument(w,h,std::move(shapes),{})) { p->resetDocumentProperties(); p->reset(); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(vector_image_audio_samples) {
    RETURN->v_int=0;
    try {
        auto *p=vectorState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),channels=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a||w<1||h<1||w>4096||h>4096||w*h>4194304||
           (channels!=1&&channels!=2)||API->object->array_float_size(a)!=w*h*channels) return;
        auto surface=p->rasterize(w,h);
        if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24;
            auto component=[&](int c) {
                unsigned q=(v>>(16-8*c))&255;
                return alpha?std::min(255u,(q*255+alpha/2)/alpha)/255.0:0.0;
            };
            double r=component(0),g=component(1),b=component(2),aNorm=alpha/255.0;
            size_t i=static_cast<size_t>(y)*w+x;
            if(channels==1) {
                double lum=0.2126*r+0.7152*g+0.0722*b;
                API->object->array_float_set_idx(a,i,std::clamp(2*lum-1,-1.0,1.0)*aNorm);
            } else {
                API->object->array_float_set_idx(a,2*i,(r+g-1)*aNorm);
                API->object->array_float_set_idx(a,2*i+1,(b+g-1)*aNorm);
            }
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_QUERY(VectorIO) {
    QUERY->setname(QUERY, "VectorIO");
    QUERY->begin_class(QUERY, "VectorIO", "Object");
    QUERY->add_sfun(QUERY, vector_valid, "int", "valid");
    QUERY->add_arg(QUERY, "string", "path");
    QUERY->add_sfun(QUERY, vector_save, "int", "save");
    QUERY->add_arg(QUERY, "string", "svg");
    QUERY->add_arg(QUERY, "string", "path");
    QUERY->add_sfun(QUERY, vector_render, "int", "render");
    QUERY->add_arg(QUERY, "string", "source");
    QUERY->add_arg(QUERY, "string", "destination");
    QUERY->add_arg(QUERY, "int", "width");
    QUERY->add_arg(QUERY, "int", "height");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"VectorImage","Object");
    vectorImageOffset=QUERY->add_mvar(QUERY,"int","@vectorImageNative",FALSE);
    if(vectorImageOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,vector_image_ctor);
    QUERY->add_dtor(QUERY,vector_image_dtor);
    QUERY->add_mfun(QUERY,vector_image_load,"int","load");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,vector_image_set_svg,"int","setSvg");
    QUERY->add_arg(QUERY,"string","svg");
    QUERY->add_mfun(QUERY,vector_image_loaded,"int","loaded");
    QUERY->add_mfun(QUERY,vector_image_render,"int","render");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,vector_image_reset,"void","reset");
    QUERY->add_mfun(QUERY,vector_image_clear,"void","clear");
    QUERY->add_mfun(QUERY,vector_image_get_x,"float","x");
    QUERY->add_mfun(QUERY,vector_image_set_x,"float","x");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,vector_image_get_y,"float","y");
    QUERY->add_mfun(QUERY,vector_image_set_y,"float","y");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,vector_image_get_scaleX,"float","scaleX");
    QUERY->add_mfun(QUERY,vector_image_set_scaleX,"float","scaleX");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,vector_image_get_scaleY,"float","scaleY");
    QUERY->add_mfun(QUERY,vector_image_set_scaleY,"float","scaleY");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,vector_image_get_rotation,"float","rotation");
    QUERY->add_mfun(QUERY,vector_image_set_rotation,"float","rotation");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,vector_image_get_opacity,"float","opacity");
    QUERY->add_mfun(QUERY,vector_image_set_opacity,"float","opacity");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,vector_image_waveform,"int","importWaveform");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","bounds");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_fps,"float","fps");
    QUERY->add_mfun(QUERY,vector_image_duration,"float","durationSeconds");
    QUERY->add_mfun(QUERY,vector_image_set_timing,"int","setTiming");
    QUERY->add_arg(QUERY,"float","fps");
    QUERY->add_arg(QUERY,"float","seconds");
    QUERY->add_mfun(QUERY,vector_image_title,"string","title");
    QUERY->add_mfun(QUERY,vector_image_description,"string","description");
    QUERY->add_mfun(QUERY,vector_image_set_metadata,"int","setMetadata");
    QUERY->add_arg(QUERY,"string","title");
    QUERY->add_arg(QUERY,"string","description");
    QUERY->add_mfun(QUERY,vector_image_width,"int","width");
    QUERY->add_mfun(QUERY,vector_image_height,"int","height");
    QUERY->add_mfun(QUERY,vector_image_resize_canvas,"int","resizeCanvas");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,vector_image_resize_content,"int","resizeContent");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,vector_image_copy_from,"int","copyFrom");
    QUERY->add_arg(QUERY,"VectorImage","source");
    QUERY->add_mfun(QUERY,vector_image_create,"int","create");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,vector_image_rect,"int","addRect");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_circle,"int","addCircle");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_line,"int","addLine");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","x2");
    QUERY->add_arg(QUERY,"float","y2");
    QUERY->add_arg(QUERY,"float","strokeWidth");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_polygon,"int","addPolygon");
    QUERY->add_arg(QUERY,"float[]","points");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_add_text,"int","addText");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"string","family");
    QUERY->add_arg(QUERY,"float","size");
    QUERY->add_arg(QUERY,"int","weight");
    QUERY->add_arg(QUERY,"int","italic");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_get_text,"string","getText");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_text_font,"string","textFont");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_text_typography,"int","getTextTypography");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_set_text_position,"int","setTextPosition");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_mfun(QUERY,vector_image_edit_text,"int","editText");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"string","family");
    QUERY->add_arg(QUERY,"float","size");
    QUERY->add_arg(QUERY,"int","weight");
    QUERY->add_arg(QUERY,"int","italic");
    QUERY->add_mfun(QUERY,vector_image_text_to_path,"int","textToPath");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_add_path,"int","addPath");
    QUERY->add_arg(QUERY,"string","commands");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_sample_closed_subpath,"int","sampleClosedSubpath");
    QUERY->add_arg(QUERY,"int","shape");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_arg(QUERY,"int","samplesPerCurve");
    QUERY->add_arg(QUERY,"float[]","xy");
    QUERY->add_mfun(QUERY,vector_image_get_path,"string","getPath");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_set_path,"int","setPath");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"string","commands");
    QUERY->add_mfun(QUERY,vector_image_subpath_count,"int","pathSubpaths");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_segment_count,"int","pathSegments");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_mfun(QUERY,vector_image_move_path_node,"int","movePathNode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_mfun(QUERY,vector_image_split_path_segment,"int","splitPathSegment");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_arg(QUERY,"int","segment");
    QUERY->add_arg(QUERY,"float","t");
    QUERY->add_mfun(QUERY,vector_image_remove_path_node,"int","removePathNode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_mfun(QUERY,vector_image_set_path_tangent,"int","setPathTangent");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_arg(QUERY,"int","side");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_mfun(QUERY,vector_image_get_node_mode,"int","pathNodeMode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_mfun(QUERY,vector_image_set_node_mode,"int","setPathNodeMode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_mfun(QUERY,vector_image_path_node_mode,"int","applyPathNodeMode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_mfun(QUERY,vector_image_remove_path_tangent,"int","removePathTangent");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","subpath");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_arg(QUERY,"int","side");
    QUERY->add_mfun(QUERY,vector_image_ellipse,"int","addEllipse");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","rx");
    QUERY->add_arg(QUERY,"float","ry");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_rounded_rect,"int","addRoundedRect");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_arg(QUERY,"float","rx");
    QUERY->add_arg(QUERY,"float","ry");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_radial_polygon,"int","addRadialPolygon");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","outer");
    QUERY->add_arg(QUERY,"float","inner");
    QUERY->add_arg(QUERY,"int","vertices");
    QUERY->add_arg(QUERY,"float","degrees");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_primitive_kind,"int","primitiveKind");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_get_primitive,"int","getPrimitive");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_set_primitive,"int","setPrimitive");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_primitive_to_path,"int","primitiveToPath");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_trim_path,"int","trimPath");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","start");
    QUERY->add_arg(QUERY,"float","end");
    QUERY->add_arg(QUERY,"float","offset");
    QUERY->add_arg(QUERY,"int","samples");
    QUERY->add_mfun(QUERY,vector_image_zigzag_path,"int","zigzagPath");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","amplitude");
    QUERY->add_arg(QUERY,"int","teeth");
    QUERY->add_arg(QUERY,"int","samples");
    QUERY->add_mfun(QUERY,vector_image_offset_path,"int","offsetPath");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","distance");
    QUERY->add_arg(QUERY,"float","miterLimit");
    QUERY->add_arg(QUERY,"int","samples");
    QUERY->add_mfun(QUERY,vector_image_inflate_path,"int","inflatePath");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_arg(QUERY,"int","samples");
    QUERY->add_mfun(QUERY,vector_image_paths_compatible,"int","pathsCompatible");
    QUERY->add_arg(QUERY,"int","a");
    QUERY->add_arg(QUERY,"int","b");
    QUERY->add_mfun(QUERY,vector_image_morph_path,"int","morphPath");
    QUERY->add_arg(QUERY,"int","destination");
    QUERY->add_arg(QUERY,"int","a");
    QUERY->add_arg(QUERY,"int","b");
    QUERY->add_arg(QUERY,"float","t");
    QUERY->add_mfun(QUERY,vector_image_set_path_mask,"int","setPathMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_clear_path_mask,"int","clearPathMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_has_path_mask,"int","hasPathMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_invert_path_mask,"int","invertPathMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_mask_count,"int","maskCount");
    QUERY->add_mfun(QUERY,vector_image_compact_masks,"int","compactMasks");
    QUERY->add_mfun(QUERY,vector_image_reverse_path,"int","reversePath");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_join_paths,"int","joinPaths");
    QUERY->add_arg(QUERY,"int","first");
    QUERY->add_arg(QUERY,"int","other");
    QUERY->add_mfun(QUERY,vector_image_count,"int","shapes");
    QUERY->add_mfun(QUERY,vector_image_remove,"int","removeShape");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_shape_type,"string","shapeType");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_geometry_size,"int","shapeGeometrySize");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_get_geometry,"int","getShapeGeometry");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_set_geometry,"int","setShapeGeometry");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_get_transform,"int","getShapeTransform");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,vector_image_set_transform,"int","setShapeTransform");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,vector_image_reset_transform,"int","resetShapeTransform");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_translate_shape,"int","translateShape");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_mfun(QUERY,vector_image_rotate_shape,"int","rotateShape");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","degrees");
    QUERY->add_arg(QUERY,"float","pivotX");
    QUERY->add_arg(QUERY,"float","pivotY");
    QUERY->add_mfun(QUERY,vector_image_scale_shape,"int","scaleShape");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","scaleX");
    QUERY->add_arg(QUERY,"float","scaleY");
    QUERY->add_arg(QUERY,"float","pivotX");
    QUERY->add_arg(QUERY,"float","pivotY");
    QUERY->add_mfun(QUERY,vector_image_gradient_kind,"int","gradientKind");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_mfun(QUERY,vector_image_gradient_stop_count,"int","gradientStopCount");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_mfun(QUERY,vector_image_get_gradient_data,"int","getGradientData");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"int","part");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_set_gradient_stop,"int","setGradientStop");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"int","stop");
    QUERY->add_arg(QUERY,"float","offset");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_set_path_modifiers,"int","setPathModifiers");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"float[]","modifiers");
    QUERY->add_mfun(QUERY,vector_image_set_modifier_curve,"int","setModifierCurve");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","modifier");
    QUERY->add_arg(QUERY,"int","property");
    QUERY->add_arg(QUERY,"string","file");
    QUERY->add_mfun(QUERY,vector_image_set_motion_path,"int","setMotionPath");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"string","trajectory");
    QUERY->add_arg(QUERY,"string","file");
    QUERY->add_arg(QUERY,"int","orient");
    QUERY->add_arg(QUERY,"int","samples");
    QUERY->add_mfun(QUERY,vector_image_set_path_morph_curve,"int","setPathMorphCurve");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"string","target");
    QUERY->add_arg(QUERY,"string","file");
    QUERY->add_mfun(QUERY,vector_image_set_mask_morph,"int","setMaskMorph");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"string","target");
    QUERY->add_arg(QUERY,"string","file");
    QUERY->add_mfun(QUERY,vector_image_set_mask_curve,"int","setMaskCurve");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","property");
    QUERY->add_arg(QUERY,"string","file");
    QUERY->add_mfun(QUERY,vector_image_set_gradient_curve,"int","setGradientCurve");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"int","stop");
    QUERY->add_arg(QUERY,"int","property");
    QUERY->add_arg(QUERY,"string","file");
    QUERY->add_mfun(QUERY,vector_image_get_gradient_focus,"int","getGradientFocus");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"float[]","focus");
    QUERY->add_mfun(QUERY,vector_image_set_gradient_focus,"int","setGradientFocus");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"float[]","focus");
    QUERY->add_mfun(QUERY,vector_image_set_gradient_geometry,"int","setGradientGeometry");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"float[]","geometry");
    QUERY->add_mfun(QUERY,vector_image_create_shared_color,"int","createSharedColor");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_link_paint,"int","linkPaint");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"int","resource");
    QUERY->add_mfun(QUERY,vector_image_paint_resource,"int","paintResource");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_mfun(QUERY,vector_image_get_shared_color,"int","getSharedColor");
    QUERY->add_arg(QUERY,"int","id");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_update_shared_color,"int","updateSharedColor");
    QUERY->add_arg(QUERY,"int","resource");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_unlink_color,"int","unlinkColor");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_mfun(QUERY,vector_image_palette_size,"int","paletteSize");
    QUERY->add_mfun(QUERY,vector_image_get_palette,"int","getPalette");
    QUERY->add_arg(QUERY,"int[]","colors");
    QUERY->add_mfun(QUERY,vector_image_export_palette,"int","exportPalette");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,vector_image_import_palette,"int","importPalette");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,vector_image_update_shared_geometry,"int","updateSharedGradientGeometry");
    QUERY->add_arg(QUERY,"int","resource");
    QUERY->add_arg(QUERY,"float[]","geometry");
    QUERY->add_mfun(QUERY,vector_image_update_shared_stop,"int","updateSharedGradientStop");
    QUERY->add_arg(QUERY,"int","resource");
    QUERY->add_arg(QUERY,"int","stop");
    QUERY->add_arg(QUERY,"float","offset");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_gradient_count,"int","gradientCount");
    QUERY->add_mfun(QUERY,vector_image_compact_gradients,"int","compactGradients");
    QUERY->add_mfun(QUERY,vector_image_gradient,"int","setGradient");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"float[]","geometry");
    QUERY->add_arg(QUERY,"float[]","stops");
    QUERY->add_mfun(QUERY,vector_image_get_advanced_paint,"int","getAdvancedPaint");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_set_advanced_paint,"int","setAdvancedPaint");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","fillRule");
    QUERY->add_arg(QUERY,"int","lineCap");
    QUERY->add_arg(QUERY,"int","lineJoin");
    QUERY->add_arg(QUERY,"float","miterLimit");
    QUERY->add_mfun(QUERY,vector_image_get_style,"int","getShapeStyle");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_set_style,"int","setShapeStyle");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_set_fill,"int","setShapeFill");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_set_stroke,"int","setShapeStroke");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_mfun(QUERY,vector_image_set_shape_opacity,"int","setShapeOpacity");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_set_repeater,"int","setRepeater");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","copies");
    QUERY->add_arg(QUERY,"float[]","params");
    QUERY->add_mfun(QUERY,vector_image_set_repeater_curve,"int","setRepeaterCurve");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","property");
    QUERY->add_arg(QUERY,"string","file");
    QUERY->add_mfun(QUERY,vector_image_repeat_shape,"int","repeatShape");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","copies");
    QUERY->add_arg(QUERY,"float[]","params");
    QUERY->add_mfun(QUERY,vector_image_duplicate_shape,"int","duplicateShape");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_move_shape,"int","moveShape");
    QUERY->add_arg(QUERY,"int","from");
    QUERY->add_arg(QUERY,"int","to");
    QUERY->add_mfun(QUERY,vector_image_precompose_nodes,"int","precomposeNodes");
    QUERY->add_arg(QUERY,"int[]","parent");
    QUERY->add_arg(QUERY,"int[]","selected");
    QUERY->add_mfun(QUERY,vector_image_precompose_layers,"int","precomposeLayers");
    QUERY->add_arg(QUERY,"int","first");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_mfun(QUERY,vector_image_instance_composition,"int","instanceComposition");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_mfun(QUERY,vector_image_set_node_curve,"int","setNodeCurve");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","property");
    QUERY->add_arg(QUERY,"string","file");
    QUERY->add_mfun(QUERY,vector_image_set_node_time,"int","setNodeTime");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"float","first");
    QUERY->add_arg(QUERY,"float","timeValue2");
    QUERY->add_arg(QUERY,"float","third");
    QUERY->add_mfun(QUERY,vector_image_get_node_time,"int","getNodeTime");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_repeat_timed_instance,"int","repeatTimedInstance");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_arg(QUERY,"float","spacing");
    QUERY->add_mfun(QUERY,vector_image_export_diagnostic,"string","exportDiagnostic");
    QUERY->add_arg(QUERY,"string","format");
    QUERY->add_arg(QUERY,"float","fps");
    QUERY->add_arg(QUERY,"float","duration");
    QUERY->add_mfun(QUERY,vector_image_check_export,"int","checkExport");
    QUERY->add_arg(QUERY,"string","format");
    QUERY->add_arg(QUERY,"float","fps");
    QUERY->add_arg(QUERY,"float","duration");
    QUERY->add_mfun(QUERY,vector_image_export_android,"int","exportAndroidVector");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,vector_image_export_android_animated,"int","exportAndroidAnimatedVector");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float","duration");
    QUERY->add_mfun(QUERY,vector_image_export_lottie,"int","exportLottie");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float","fps");
    QUERY->add_arg(QUERY,"float","duration");
    QUERY->add_mfun(QUERY,vector_image_export_tgs,"int","exportTgs");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float","duration");
    QUERY->add_mfun(QUERY,vector_image_export_smil,"int","exportSmil");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float","start");
    QUERY->add_arg(QUERY,"float","step");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_arg(QUERY,"int","repeat");
    QUERY->add_mfun(QUERY,vector_image_export_raster_animation,"int","exportRasterAnimation");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","start");
    QUERY->add_arg(QUERY,"float","step");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_arg(QUERY,"int","loops");
    QUERY->add_arg(QUERY,"int","quality");
    QUERY->add_mfun(QUERY,vector_image_export_selection_pixels,"int","exportSelectionPixelsAt");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","seconds");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,vector_image_render_selection_at,"int","renderSelectionAt");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","seconds");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_mfun(QUERY,vector_image_render_at,"int","renderAt");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","seconds");
    QUERY->add_mfun(QUERY,vector_image_render_sequence,"int","renderSequence");
    QUERY->add_arg(QUERY,"string","prefix");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","start");
    QUERY->add_arg(QUERY,"float","step");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_mfun(QUERY,vector_image_render_spritesheet,"int","renderSpritesheet");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","start");
    QUERY->add_arg(QUERY,"float","step");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_arg(QUERY,"int","columns");
    QUERY->add_mfun(QUERY,vector_image_export_at,"int","exportPixelsAt");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","seconds");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,vector_image_create_composition,"int","createComposition");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_mfun(QUERY,vector_image_update_composition,"int","updateComposition");
    QUERY->add_arg(QUERY,"int","id");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_mfun(QUERY,vector_image_composition_count,"int","compositionCount");
    QUERY->add_mfun(QUERY,vector_image_add_instance,"int","addCompositionInstance");
    QUERY->add_arg(QUERY,"int","id");
    QUERY->add_arg(QUERY,"int[]","parent");
    QUERY->add_arg(QUERY,"int","position");
    QUERY->add_mfun(QUERY,vector_image_create_layer,"int","createLayer");
    QUERY->add_arg(QUERY,"int[]","parent");
    QUERY->add_arg(QUERY,"int","position");
    QUERY->add_mfun(QUERY,vector_image_layer_state,"int","layerState");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_mfun(QUERY,vector_image_change_layer,"int","changeLayer");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_mfun(QUERY,vector_image_transfer_node,"int","transferNode");
    QUERY->add_arg(QUERY,"int[]","source");
    QUERY->add_arg(QUERY,"int[]","parent");
    QUERY->add_arg(QUERY,"int","position");
    QUERY->add_arg(QUERY,"int","copy");
    QUERY->add_mfun(QUERY,vector_image_node_bounds,"int","getNodeBounds");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"float[]","bounds");
    QUERY->add_mfun(QUERY,vector_image_shift_selection,"int","shiftSelection");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_arg(QUERY,"float","dx");
    QUERY->add_arg(QUERY,"float","dy");
    QUERY->add_mfun(QUERY,vector_image_align_nodes,"int","alignNodes");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_arg(QUERY,"int","axis");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_arg(QUERY,"int","reference");
    QUERY->add_mfun(QUERY,vector_image_distribute_nodes,"int","distributeNodes");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_arg(QUERY,"int","axis");
    QUERY->add_arg(QUERY,"int","reference");
    QUERY->add_mfun(QUERY,vector_image_transform_node,"int","transformNode");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,vector_image_set_local_transform,"int","setNodeLocalTransform");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,vector_image_get_local_transform,"int","getNodeLocalTransform");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,vector_image_get_world_transform,"int","getNodeWorldTransform");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,vector_image_node_transform,"int","getNodeTransform");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_mfun(QUERY,vector_image_node_name,"string","nodeName");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_mfun(QUERY,vector_image_set_node_name,"int","setNodeName");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"string","name");
    QUERY->add_mfun(QUERY,vector_image_node_type,"string","nodeType");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_mfun(QUERY,vector_image_node_children,"int","nodeChildren");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_mfun(QUERY,vector_image_edit_node,"int","editNode");
    QUERY->add_arg(QUERY,"int[]","path");
    QUERY->add_arg(QUERY,"int","operation");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_mfun(QUERY,vector_image_group_shapes,"int","groupShapes");
    QUERY->add_arg(QUERY,"int","first");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_mfun(QUERY,vector_image_group_size,"int","groupSize");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_ungroup_shape,"int","ungroupShape");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_set_editable_svg,"int","setEditableSvg");
    QUERY->add_arg(QUERY,"string","svg");
    QUERY->add_mfun(QUERY,vector_image_import_vector_emoji,"int","importVectorEmoji");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_mfun(QUERY,vector_image_load_editable,"int","loadEditable");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,vector_image_save,"int","save");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,vector_image_export_pitches,"int","exportPitches");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","lowPitch");
    QUERY->add_arg(QUERY,"int","highPitch");
    QUERY->add_arg(QUERY,"int","alphaThreshold");
    QUERY->add_arg(QUERY,"int","scan");
    QUERY->add_arg(QUERY,"int[]","pitches");
    QUERY->add_mfun(QUERY,vector_image_import_rects,"int","importRects");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","rects");
    QUERY->add_mfun(QUERY,vector_image_import_triangles,"int","importTriangles");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","triangles");
    QUERY->add_mfun(QUERY,vector_image_import_selection,"int","importSelection");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","mask");
    QUERY->add_arg(QUERY,"int","threshold");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"float","alpha");
    QUERY->add_mfun(QUERY,vector_image_add_embedded_image,"int","addEmbeddedImage");
    QUERY->add_arg(QUERY,"int","pixelWidth");
    QUERY->add_arg(QUERY,"int","pixelHeight");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_mfun(QUERY,vector_image_replace_shared_font,"int","replaceSharedFont");
    QUERY->add_arg(QUERY,"string","oldFamily");
    QUERY->add_arg(QUERY,"string","newFamily");
    QUERY->add_mfun(QUERY,vector_image_create_shared_png,"int","createSharedPng");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_mfun(QUERY,vector_image_replace_shared_png,"int","replaceSharedPng");
    QUERY->add_arg(QUERY,"int","resource");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,vector_image_import_linked_png,"int","importLinkedPng");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_mfun(QUERY,vector_image_refresh_linked_png,"int","refreshLinkedPng");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_linked_png_source,"string","linkedPngSource");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,vector_image_relink_png,"int","relinkPng");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,vector_image_import_png,"int","importEmbeddedPng");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_mfun(QUERY,vector_image_replace_png,"int","replaceEmbeddedPng");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,vector_image_get_embedded_image_size,"int","getEmbeddedImageSize");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int[]","size");
    QUERY->add_mfun(QUERY,vector_image_get_image_rect,"int","getImageRect");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,vector_image_set_image_rect,"int","setImageRect");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_mfun(QUERY,vector_image_replace_embedded_image,"int","replaceEmbeddedImage");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","pixelWidth");
    QUERY->add_arg(QUERY,"int","pixelHeight");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,vector_image_trace_color_frequency,"int","traceColorFrequency");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_arg(QUERY,"int","rgb");
    QUERY->add_arg(QUERY,"int","alphaThreshold");
    QUERY->add_mfun(QUERY,vector_image_detect_palette,"int","detectTracePalette");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_arg(QUERY,"int","alphaThreshold");
    QUERY->add_arg(QUERY,"int[]","colors");
    QUERY->add_mfun(QUERY,vector_image_trace_pixels,"int","tracePixels");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_arg(QUERY,"int[]","palette");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_arg(QUERY,"int","alphaThreshold");
    QUERY->add_arg(QUERY,"int","invertAlpha");
    QUERY->add_arg(QUERY,"int","tolerance");
    QUERY->add_arg(QUERY,"int","minArea");
    QUERY->add_arg(QUERY,"int","outputRGB");
    QUERY->add_mfun(QUERY,vector_image_trace_contours,"int","traceContours");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_arg(QUERY,"int[]","palette");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_arg(QUERY,"int","alphaThreshold");
    QUERY->add_arg(QUERY,"int","invertAlpha");
    QUERY->add_arg(QUERY,"int","tolerance");
    QUERY->add_arg(QUERY,"int","minArea");
    QUERY->add_arg(QUERY,"int","outputRGB");
    QUERY->add_arg(QUERY,"int","expand");
    QUERY->add_arg(QUERY,"float","smoothing");
    QUERY->add_mfun(QUERY,vector_image_import_pixels,"int","importPixels");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,vector_image_alpha,"int","exportAlpha");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","alpha");
    QUERY->add_mfun(QUERY,vector_image_audio_samples,"int","exportAudioSamples");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","channels");
    QUERY->add_arg(QUERY,"float[]","samples");
    QUERY->add_mfun(QUERY,vector_image_export_frame_at,"int","exportFrameAt");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","background");
    QUERY->add_arg(QUERY,"float","time");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,vector_image_export_frame,"int","exportFrame");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","backgroundRGB");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,vector_image_export,"int","exportPixels");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","pixels");
    return QUERY->end_class(QUERY);
}
