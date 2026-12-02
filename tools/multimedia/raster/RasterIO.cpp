// Optional offline raster I/O for ChucK; no VM changes.
#include "chuck_dl.h"
#include "../media_color.h"
#include "../media_convolution.h"
#include "../media_noise.h"
#include "../file_compat.h"
#include "../capture/CaptureFrame.h"
#include "../capture/CameraCapture.h"
#include "../capture/ScreenCapture.h"
#include "../keyframe/keyframe.h"
#include <array>
#include <vector>
#if __has_include(<MagickWand/MagickWand.h>)
#include <MagickWand/MagickWand.h>
#else
#include <wand/MagickWand.h>
#endif
#include <memory>
#include <cstdio>
#include <cstdlib>
#include <mutex>
#include <fstream>
#include <sstream>
#include <locale>
#include <algorithm>
#include <cctype>
#include <cstdint>
#include <limits>
#include <new>
#include <queue>

namespace {
void rasterTrace(const char *stage) {
    const char *flag=std::getenv("CHUCK_RASTER_TRACE");
    if(flag && flag[0]=='1' && flag[1]=='\0') {
        std::fprintf(stderr,"[RasterIO native] %s\n",stage);
        std::fflush(stderr);
    }
}
MagickWand *destroyTracedWand(MagickWand *w) {
    rasterTrace("DestroyMagickWand begin");
    auto *result=DestroyMagickWand(w);
    rasterTrace("DestroyMagickWand end");
    return result;
}
using Wand = std::unique_ptr<MagickWand, decltype(&DestroyMagickWand)>;
Wand makeWand() {
    static std::once_flag once;
    rasterTrace("call_once begin");
    std::call_once(once, [] {
        rasterTrace("MagickWandGenesis begin");
        MagickWandGenesis();
        rasterTrace("MagickWandGenesis end");
    });
    rasterTrace("call_once end");
    rasterTrace("NewMagickWand begin");
    auto *w=NewMagickWand();
    rasterTrace("NewMagickWand end");
    return Wand(w, destroyTracedWand);
}
std::string format(const std::string &path) {
    auto pos = path.find_last_of('.');
    if(pos == std::string::npos) return "";
    auto ext = path.substr(pos + 1);
    std::transform(ext.begin(), ext.end(), ext.begin(),
                   [](unsigned char c) { return std::tolower(c); });
    if(ext == "jpg" || ext == "jpeg") return "JPEG";
    if(ext == "tif" || ext == "tiff") return "TIFF";
    if(ext == "png") return "PNG";
    if(ext == "bmp") return "BMP";
    if(ext == "webp") return "WEBP";
    if(ext == "gif") return "GIF";
    if(ext == "tga") return "TGA";
    return "";
}
void report(MagickWand *w, const char *stage) {
    ExceptionType severity;
    char *message = MagickGetException(w, &severity);
    std::fprintf(stderr, "[RasterIO] %s: %s\n", stage, message ? message : "unknown error");
    if(message) MagickRelinquishMemory(message);
}
bool read(MagickWand *w, const std::string &path, const std::string &explicitFormat = "") {
    const auto fmt = explicitFormat.empty()?format(path):explicitFormat;
    if(fmt.empty() || !w) return false;
    // Explicit format and FILE* avoid ImageMagick filename pseudo-protocols.
    rasterTrace("fopen begin");
    std::unique_ptr<FILE, decltype(&fclose)> f(fopen(path.c_str(), "rb"), fclose);
    rasterTrace("fopen end");
    if(!f) { std::fprintf(stderr, "[RasterIO] cannot open %s\n", path.c_str()); return false; }
    rasterTrace("MagickSetFormat begin");
    if(MagickSetFormat(w, fmt.c_str()) == MagickFalse) { report(w, "set format"); return false; }
    rasterTrace("MagickSetFormat end; MagickReadImageFile begin");
    if(MagickReadImageFile(w, f.get()) == MagickFalse) { report(w, "decode"); return false; }
    rasterTrace("MagickReadImageFile end; MagickSetIteratorIndex begin");
    if(MagickSetIteratorIndex(w, 0) == MagickFalse) { report(w, "select frame"); return false; }
    rasterTrace("MagickSetIteratorIndex end; fclose begin");
    f.reset();
    rasterTrace("fclose end");
    return true;
}
}
CK_DLL_SFUN(raster_width) {
    RETURN->v_int = -1;
    try {
        auto path = GET_NEXT_STRING_SAFE(ARGS);
        auto w = makeWand();
        if(read(w.get(), path)) {
            rasterTrace("MagickGetImageWidth begin");
            RETURN->v_int = MagickGetImageWidth(w.get());
            rasterTrace("MagickGetImageWidth end");
        }
    } catch(...) {}
}
CK_DLL_SFUN(raster_height) {
    RETURN->v_int = -1;
    try {
        auto path = GET_NEXT_STRING_SAFE(ARGS);
        auto w = makeWand();
        if(read(w.get(), path)) {
            rasterTrace("MagickGetImageHeight begin");
            RETURN->v_int = MagickGetImageHeight(w.get());
            rasterTrace("MagickGetImageHeight end");
        }
    } catch(...) {}
}
CK_DLL_SFUN(raster_convert) {
    RETURN->v_int = 0;
    try {
        const char *traceEnv=std::getenv("CHUCK_RASTER_TRACE");
        const bool trace=traceEnv && std::string(traceEnv)=="1";
        auto stage=[trace](const char *name) {
            if(trace) { std::fprintf(stderr,"[RasterIO convert] %s\n",name); std::fflush(stderr); }
        };
        auto source = GET_NEXT_STRING_SAFE(ARGS);
        auto dest = GET_NEXT_STRING_SAFE(ARGS);
        auto fmt = format(dest);
        if(fmt.empty()) return;
        stage("create wand");
        auto w = makeWand();
        stage("read source");
        if(!read(w.get(), source)) return;
        // Set both the wand output format and the current image format.
        // The wand retains the input format from read(), which can override encoding.
        stage("set output wand format");
        if(MagickSetFormat(w.get(), fmt.c_str()) == MagickFalse) { report(w.get(), "output wand format"); return; }
        stage("set output image format");
        if(MagickSetImageFormat(w.get(), fmt.c_str()) == MagickFalse) { report(w.get(), "output format"); return; }
        size_t size = 0;
        stage("encode image blob");
        unsigned char *blob = MagickGetImageBlob(w.get(), &size);
        if(!blob) { report(w.get(), "encode"); return; }
        std::unique_ptr<unsigned char, decltype(&MagickRelinquishMemory)> data(blob, MagickRelinquishMemory);
        // Exclusive creation: never overwrite an existing file.
        stage("open destination exclusively");
        FILE *out = mediaio::openNew(dest.c_str());
        if(!out) return;
        stage("write destination");
        bool ok = fwrite(blob, 1, size, out) == size;
        stage("close destination");
        if(fclose(out) != 0) ok = false;
        if(!ok) { std::remove(dest.c_str()); return; }
        stage("conversion complete; releasing resources");
        RETURN->v_int = 1;
    } catch(...) {}
}

namespace {
struct RasterAnimation {
    // RGB multipliers, opacity multiplier, brightness offset in normalized RGB.
    std::array<keyframes::Curve,5> curves;
    bool load(const std::string &path) {
        std::ifstream in(path,std::ios::binary);
        if(!in) return false;
        in.seekg(0,std::ios::end);
        auto size=in.tellg();
        if(size<=0 || size>8*1024*1024) return false;
        in.seekg(0,std::ios::beg);
        const std::array<std::string,5> names{{"red","green","blue","opacity","brightness"}};
        std::string line;
        bool any=false;
        while(std::getline(in,line)) {
            if(!line.empty() && line.back()=='\r') line.pop_back();
            if(line.empty() || line[0]=='#') continue;
            std::istringstream fields(line);
            fields.imbue(std::locale::classic());
            std::string name,mode,extra;
            double t,v;
            keyframes::Mode m;
            if(!(fields>>name>>t>>v>>mode) || (fields>>extra) ||
               !keyframes::mode(mode,m) || !std::isfinite(v)) return false;
            auto it=std::find(names.begin(),names.end(),name);
            if(it==names.end()) return false;
            size_t i=it-names.begin();
            if((i<3 && (v<0 || v>4)) || (i==3 && (v<0 || v>1)) ||
               (i==4 && (v< -1 || v>1)) || !curves[i].append(t,v,m)) return false;
            any=true;
        }
        return any && in.eof() && !in.bad();
    }
    bool sample(double time,std::array<double,5> &v) const {
        v={{1,1,1,1,0}};
        for(size_t i=0;i<v.size();++i)
            if(!curves[i].keys.empty() && !curves[i].sample(time,v[i])) return false;
        return true;
    }
};
struct SequenceOutput {
    std::vector<std::string> created;
    bool committed=false;
    ~SequenceOutput() {
        if(!committed) for(const auto &path:created) std::remove(path.c_str());
    }
    bool write(const std::string &path,const unsigned char *data,size_t size) {
        created.push_back(path);
        FILE *out=mediaio::openNew(path.c_str());
        if(!out) { created.pop_back(); return false; }
        bool ok=std::fwrite(data,1,size,out)==size;
        if(std::fclose(out)!=0) ok=false;
        return ok;
    }
};

struct RasterPixels {
    size_t width=0,height=0;
    std::vector<unsigned char> rgba;
    bool load(const std::string &path) {
        auto input=makeWand();
        if(!read(input.get(),path)) return false;
        size_t w=MagickGetImageWidth(input.get()),h=MagickGetImageHeight(input.get());
        if(!w || !h || w>8192 || h>8192 || w*h>16777216) return false;
        rasterTrace("MagickTransformImageColorspace begin");
        if(MagickTransformImageColorspace(input.get(),sRGBColorspace)==MagickFalse) return false;
        rasterTrace("MagickTransformImageColorspace end");
        std::vector<unsigned char> data(w*h*4);
        rasterTrace("MagickExportImagePixels begin");
        if(MagickExportImagePixels(input.get(),0,0,w,h,"RGBA",CharPixel,data.data())==MagickFalse)
            return false;
        rasterTrace("MagickExportImagePixels end");
        width=w; height=h; rgba=std::move(data);
        return true;
    }
    bool loaded() const { return !rgba.empty(); }
    bool render(const std::array<double,5> &v,const std::string &fmt,
                SequenceOutput &outputs,const std::string &path,int quality=0,int background=-1) const {
        if(!loaded() || fmt.empty()) return false;
        std::vector<unsigned char> pixels(rgba.size());
        for(size_t j=0;j<rgba.size();j+=4) {
            for(int c=0;c<3;++c) {
                double x=rgba[j+c]*v[c]+255*v[4];
                x=std::clamp(x,0.0,255.0);
                if(background>=0) {
                    const double alpha=rgba[j+3]*v[3]/255.0;
                    x=x*alpha+((background>>(16-8*c))&255)*(1-alpha);
                }
                pixels[j+c]=static_cast<unsigned char>(std::lround(x));
            }
            pixels[j+3]=background>=0?255:static_cast<unsigned char>(std::lround(rgba[j+3]*v[3]));
        }
        auto frame=makeWand();
        if(!frame) return false;
        rasterTrace("MagickConstituteImage begin");
        if(MagickConstituteImage(frame.get(),width,height,"RGBA",CharPixel,pixels.data())==MagickFalse) return false;
        rasterTrace("MagickConstituteImage end; MagickSetImageDepth begin");
        if(MagickSetImageDepth(frame.get(),8)==MagickFalse) return false;
        if(quality && MagickSetImageCompressionQuality(frame.get(),quality)==MagickFalse) return false;
        rasterTrace("MagickSetImageDepth end; MagickSetFormat begin");
        if(MagickSetFormat(frame.get(),fmt.c_str())==MagickFalse) return false;
        rasterTrace("MagickSetFormat end; MagickSetImageFormat begin");
        if(MagickSetImageFormat(frame.get(),fmt.c_str())==MagickFalse) return false;
        rasterTrace("MagickSetImageFormat end");
        size_t size=0;
        rasterTrace("MagickGetImageBlob begin");
        auto *blob=MagickGetImageBlob(frame.get(),&size);
        rasterTrace("MagickGetImageBlob end");
        if(!blob) return false;
        std::unique_ptr<unsigned char,decltype(&MagickRelinquishMemory)> data(blob,MagickRelinquishMemory);
        rasterTrace("SequenceOutput write begin");
        bool ok=outputs.write(path,blob,size);
        rasterTrace("SequenceOutput write end");
        return ok;
    }
};

bool animateRaster(const std::string &source,const std::string &manifest,
                   const std::string &prefix,int count,int fps) {
    RasterAnimation animation;
    if(prefix.empty() || !animation.load(manifest)) return false;
    RasterPixels input;
    if(!input.load(source)) return false;
    SequenceOutput outputs;
    outputs.created.reserve(count);
    for(int i=0;i<count;++i) {
        std::array<double,5> v;
        if(!animation.sample(static_cast<double>(i)/fps,v)) return false;
        char suffix[32];
        std::snprintf(suffix,sizeof(suffix),"%06d.png",i);
        if(!input.render(v,"PNG",outputs,prefix+suffix)) return false;
    }
    outputs.committed=true;
    return true;
}

}
CK_DLL_SFUN(raster_animate) {
    RETURN->v_int=0;
    try {
        auto source=GET_NEXT_STRING_SAFE(ARGS);
        auto manifest=GET_NEXT_STRING_SAFE(ARGS);
        auto prefix=GET_NEXT_STRING_SAFE(ARGS);
        auto count=GET_NEXT_INT(ARGS),fps=GET_NEXT_INT(ARGS);
        if(count<1 || count>10000 || fps<1 || fps>120) return;
        if(animateRaster(source,manifest,prefix,static_cast<int>(count),static_cast<int>(fps)))
            RETURN->v_int=1;
    } catch(...) {}
}


namespace {
struct RasterImageState {
    RasterPixels input;
    std::array<double,5> controls{{1,1,1,1,0}};
    void reset() { controls={{1,1,1,1,0}}; }
};
t_CKUINT rasterImageOffset=0;
RasterImageState *imageState(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<RasterImageState *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,rasterImageOffset)));
}
double imageControl(RasterImageState *state,size_t i) {
    return state?state->controls[i]:std::numeric_limits<double>::quiet_NaN();
}
double setImageControl(RasterImageState *state,size_t i,double value) {
    if(!state || !std::isfinite(value) ||
       (i<3 && (value<0 || value>4)) ||
       (i==3 && (value<0 || value>1)) ||
       (i==4 && (value< -1 || value>1)))
        return std::numeric_limits<double>::quiet_NaN();
    return state->controls[i]=value;
}
}
CK_DLL_CTOR(raster_image_ctor) {
    static_assert(sizeof(t_CKUINT)>=sizeof(uintptr_t),"ChucK integer must hold native pointer");
    OBJ_MEMBER_UINT(SELF,rasterImageOffset)=0;
    auto *p=new(std::nothrow) RasterImageState;
    OBJ_MEMBER_UINT(SELF,rasterImageOffset)=reinterpret_cast<uintptr_t>(p);
}
CK_DLL_DTOR(raster_image_dtor) {
    delete imageState(SELF,API);
    OBJ_MEMBER_UINT(SELF,rasterImageOffset)=0;
}
CK_DLL_MFUN(raster_image_load) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(p && p->input.load(path)) {
            p->reset();
            RETURN->v_int=1;
        }
    } catch(...) {}
}
CK_DLL_MFUN(raster_image_save) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        SequenceOutput output;
        if(p && p->input.render(p->controls,format(path),output,path)) {
            output.committed=true;
            RETURN->v_int=1;
        }
    } catch(...) {}
}
CK_DLL_MFUN(raster_image_loaded) {
    auto *p=imageState(SELF,API);
    RETURN->v_int=p && p->input.loaded();
}
CK_DLL_MFUN(raster_image_width) {
    auto *p=imageState(SELF,API);
    RETURN->v_int=p?static_cast<t_CKINT>(p->input.width):0;
}
CK_DLL_MFUN(raster_image_height) {
    auto *p=imageState(SELF,API);
    RETURN->v_int=p?static_cast<t_CKINT>(p->input.height):0;
}
CK_DLL_MFUN(raster_image_copy) {
    RETURN->v_int=0;
    try {
        auto *dst=imageState(SELF,API);
        auto *obj=GET_NEXT_OBJECT(ARGS);
        auto overwrite=GET_NEXT_INT(ARGS);
        if(!dst||!obj||(overwrite!=0&&overwrite!=1))return;
        auto *src=imageState(obj,API);
        if(!src||!src->input.loaded()||(!overwrite&&dst->input.loaded()))return;
        if(src!=dst){RasterImageState copy=*src;*dst=std::move(copy);}
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_clear) {
    if(auto *p=imageState(SELF,API)) {
        p->input=RasterPixels{};
        p->reset();
    }
}
CK_DLL_MFUN(raster_image_reset) {
    if(auto *p=imageState(SELF,API)) p->reset();
}
CK_DLL_MFUN(raster_image_get_red) {
    RETURN->v_float=imageControl(imageState(SELF,API),0);
}
CK_DLL_MFUN(raster_image_set_red) {
    RETURN->v_float=setImageControl(imageState(SELF,API),0,GET_NEXT_FLOAT(ARGS));
}
CK_DLL_MFUN(raster_image_get_green) {
    RETURN->v_float=imageControl(imageState(SELF,API),1);
}
CK_DLL_MFUN(raster_image_set_green) {
    RETURN->v_float=setImageControl(imageState(SELF,API),1,GET_NEXT_FLOAT(ARGS));
}
CK_DLL_MFUN(raster_image_get_blue) {
    RETURN->v_float=imageControl(imageState(SELF,API),2);
}
CK_DLL_MFUN(raster_image_set_blue) {
    RETURN->v_float=setImageControl(imageState(SELF,API),2,GET_NEXT_FLOAT(ARGS));
}
CK_DLL_MFUN(raster_image_get_opacity) {
    RETURN->v_float=imageControl(imageState(SELF,API),3);
}
CK_DLL_MFUN(raster_image_set_opacity) {
    RETURN->v_float=setImageControl(imageState(SELF,API),3,GET_NEXT_FLOAT(ARGS));
}
CK_DLL_MFUN(raster_image_get_brightness) {
    RETURN->v_float=imageControl(imageState(SELF,API),4);
}
CK_DLL_MFUN(raster_image_set_brightness) {
    RETURN->v_float=setImageControl(imageState(SELF,API),4,GET_NEXT_FLOAT(ARGS));
}


namespace {
bool rasterDimensions(t_CKINT w,t_CKINT h) {
    return w>0 && h>0 && w<=8192 && h<=8192 && w*h<=16777216;
}
bool rasterPosition(RasterImageState *p,t_CKINT x,t_CKINT y) {
    return p && p->input.loaded() && x>=0 && y>=0 &&
        static_cast<uint64_t>(x)<p->input.width && static_cast<uint64_t>(y)<p->input.height;
}
}
CK_DLL_MFUN(raster_image_create) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        if(!p || !rasterDimensions(w,h)) return;
        RasterPixels next;
        next.width=w; next.height=h;
        next.rgba.resize(static_cast<size_t>(w)*h*4,0);
        p->input=std::move(next); p->reset(); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_image_import_pixels) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p || !a || !rasterDimensions(w,h)) return;
        size_t n=static_cast<size_t>(w)*h*4;
        if(API->object->array_int_size(a)!=static_cast<t_CKINT>(n)) return;
        RasterPixels next; next.width=w; next.height=h; next.rgba.resize(n);
        for(size_t i=0;i<n;++i) {
            auto v=API->object->array_int_get_idx(a,i);
            if(v<0 || v>255) return;
            next.rgba[i]=static_cast<unsigned char>(v);
        }
        p->input=std::move(next); p->reset(); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_image_export_pixels) {
    RETURN->v_int=0;
    auto *p=imageState(SELF,API);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    if(!p || !a || !p->input.loaded() ||
       API->object->array_int_size(a)!=static_cast<t_CKINT>(p->input.rgba.size())) return;
    for(size_t i=0;i<p->input.rgba.size();++i) {
        size_t c=i%4;
        double v=p->input.rgba[i]*p->controls[c]+(c<3?255*p->controls[4]:0);
        API->object->array_int_set_idx(a,i,static_cast<t_CKINT>(std::lround(std::max(0.0,std::min(255.0,v)))));
    }
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_set_pixel) {
    RETURN->v_int=0;
    auto *p=imageState(SELF,API);
    auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS);
    auto r=GET_NEXT_INT(ARGS),g=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS),a=GET_NEXT_INT(ARGS);
    if(!rasterPosition(p,x,y) || r<0 || r>255 || g<0 || g>255 || b<0 || b>255 || a<0 || a>255) return;
    size_t i=(static_cast<size_t>(y)*p->input.width+x)*4;
    p->input.rgba[i]=r; p->input.rgba[i+1]=g; p->input.rgba[i+2]=b; p->input.rgba[i+3]=a;
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_pixel) {
    RETURN->v_int=-1;
    auto *p=imageState(SELF,API);
    auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
    if(rasterPosition(p,x,y) && c>=0 && c<4)
        RETURN->v_int=p->input.rgba[(static_cast<size_t>(y)*p->input.width+x)*4+c];
}


namespace {
using RGBA=std::array<unsigned char,4>;
bool readColor(void *&args,RGBA &color) {
    for(auto &c:color) {
        auto v=GET_NEXT_INT(args);
        if(v<0 || v>255) return false;
        c=static_cast<unsigned char>(v);
    }
    return true;
}
void paint(RasterPixels &p,int x,int y,const RGBA &c) {
    auto i=(static_cast<size_t>(y)*p.width+x)*4;
    std::copy(c.begin(),c.end(),p.rgba.begin()+i);
}
bool insideRect(RasterImageState *p,t_CKINT x,t_CKINT y,t_CKINT w,t_CKINT h) {
    return rasterPosition(p,x,y) && w>0 && h>0 &&
        static_cast<uint64_t>(w)<=p->input.width-x &&
        static_cast<uint64_t>(h)<=p->input.height-y;
}
}
// Extract one channel or Rec.709 luma from a rectangular region.
CK_DLL_MFUN(raster_image_extract_channel){
    RETURN->v_int=0;
    auto *p=imageState(SELF,API);auto c=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    auto controlled=GET_NEXT_INT(ARGS);
    if(!p||!p->input.loaded()||c<0||c>3||!a||(controlled!=0&&controlled!=1)||
       API->object->array_int_size(a)!=static_cast<t_CKINT>(p->input.rgba.size()/4))return;
    for(size_t i=0;i<p->input.rgba.size()/4;++i){
        double v=p->input.rgba[i*4+c];
        if(controlled)v=std::lround(std::clamp(v*p->controls[c]+(c<3?255*p->controls[4]:0),0.0,255.0));
        API->object->array_int_set_idx(a,i,static_cast<t_CKINT>(v));
    }
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_write_channel){
    RETURN->v_int=0;
    auto *p=imageState(SELF,API);auto c=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    if(!p||!p->input.loaded()||c<0||c>3||!a||
       API->object->array_int_size(a)!=static_cast<t_CKINT>(p->input.rgba.size()/4))return;
    for(size_t i=0;i<p->input.rgba.size()/4;++i){
        auto v=API->object->array_int_get_idx(a,i);if(v<0||v>255)return;
    }
    for(size_t i=0;i<p->input.rgba.size()/4;++i)
        p->input.rgba[i*4+c]=static_cast<unsigned char>(API->object->array_int_get_idx(a,i));
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_fill_channel){
    RETURN->v_int=0;auto *p=imageState(SELF,API);
    auto c=GET_NEXT_INT(ARGS),v=GET_NEXT_INT(ARGS);
    if(!p||!p->input.loaded()||c<0||c>3||v<0||v>255)return;
    for(size_t i=c;i<p->input.rgba.size();i+=4)p->input.rgba[i]=static_cast<unsigned char>(v);
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_invert_channel){
    RETURN->v_int=0;auto *p=imageState(SELF,API);auto c=GET_NEXT_INT(ARGS);
    if(!p||!p->input.loaded()||c<0||c>3)return;
    for(size_t i=c;i<p->input.rgba.size();i+=4)p->input.rgba[i]=255-p->input.rgba[i];
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_copy_channel){
    RETURN->v_int=0;auto *p=imageState(SELF,API);auto src=GET_NEXT_INT(ARGS),dst=GET_NEXT_INT(ARGS);
    if(!p||!p->input.loaded()||src<0||src>3||dst<0||dst>3)return;
    for(size_t i=0;i<p->input.rgba.size();i+=4)p->input.rgba[i+dst]=p->input.rgba[i+src];
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_combine_channels){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        std::array<Chuck_DL_Api::ArrayInt,4> a{};
        for(auto &v:a)v=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto overwrite=GET_NEXT_INT(ARGS);
        if(!p||!rasterDimensions(w,h)||(overwrite!=0&&overwrite!=1)||(!overwrite&&p->input.loaded()))return;
        size_t n=static_cast<size_t>(w)*h;
        for(auto v:a)if(!v||API->object->array_int_size(v)!=static_cast<t_CKINT>(n))return;
        RasterPixels next;next.width=w;next.height=h;next.rgba.resize(n*4);
        for(size_t i=0;i<n;++i)for(int c=0;c<4;++c){
            auto v=API->object->array_int_get_idx(a[c],i);if(v<0||v>255)return;
            next.rgba[i*4+c]=static_cast<unsigned char>(v);
        }
        p->input=std::move(next);p->reset();RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_opaque){
    RETURN->v_int=0;auto *p=imageState(SELF,API);
    auto r=GET_NEXT_INT(ARGS),g=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
    if(!p||!p->input.loaded()||r<0||r>255||g<0||g>255||b<0||b>255)return;
    const t_CKINT bg[3]={r,g,b};
    // Bake controlled appearance before compositing on opaque background.
    for(size_t i=0;i<p->input.rgba.size();i+=4){
        double a=std::lround(std::clamp(p->input.rgba[i+3]*p->controls[3],0.0,255.0))/255.0;
        for(int c=0;c<3;++c){
            double v=std::lround(std::clamp(p->input.rgba[i+c]*p->controls[c]+255*p->controls[4],0.0,255.0));
            p->input.rgba[i+c]=static_cast<unsigned char>(std::lround(v*a+bg[c]*(1-a)));
        }
        p->input.rgba[i+3]=255;
    }
    p->reset();RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_color_to_alpha){
    RETURN->v_int=0;auto *p=imageState(SELF,API);
    auto r=GET_NEXT_INT(ARGS),g=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
    if(!p||!p->input.loaded()||r<0||r>255||g<0||g>255||b<0||b>255)return;
    const double bg[3]={r/255.0,g/255.0,b/255.0};
    for(size_t i=0;i<p->input.rgba.size();i+=4){
        double c[3],a=0;
        for(int k=0;k<3;++k){
            c[k]=p->input.rgba[i+k]/255.0;
            double needed=c[k]>bg[k]?(c[k]-bg[k])/(1-bg[k]):c[k]<bg[k]?(bg[k]-c[k])/bg[k]:0;
            a=std::max(a,needed);
        }
        for(int k=0;k<3;++k)p->input.rgba[i+k]=a>0?static_cast<unsigned char>(
            std::lround(std::clamp(bg[k]+(c[k]-bg[k])/a,0.0,1.0)*255)):0;
        p->input.rgba[i+3]=static_cast<unsigned char>(std::lround(p->input.rgba[i+3]*a));
    }
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_analysis_samples) {
    RETURN->v_int=0;
    auto *p=imageState(SELF,API);
    auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
    auto channel=GET_NEXT_INT(ARGS),controlled=GET_NEXT_INT(ARGS);
    auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    if(!insideRect(p,x,y,w,h)||!out||channel<0||channel>4||
       (controlled!=0&&controlled!=1))return;
    size_t count=static_cast<size_t>(w)*h;
    if(count>4194304||API->object->array_float_size(out)!=static_cast<t_CKINT>(count))return;
    for(size_t j=0;j<static_cast<size_t>(h);j++)for(size_t i=0;i<static_cast<size_t>(w);i++){
        size_t pos=((static_cast<size_t>(y)+j)*p->input.width+static_cast<size_t>(x)+i)*4;
        auto component=[&](int c)->double{
            double v=p->input.rgba[pos+c];
            if(controlled)v=std::lround(std::clamp(v*p->controls[c]+(c<3?255*p->controls[4]:0),0.0,255.0));
            return v;
        };
        double value=channel<4?component(channel):0.2126*component(0)+0.7152*component(1)+0.0722*component(2);
        API->object->array_float_set_idx(out,j*w+i,value);
    }
    RETURN->v_int=1;
}

CK_DLL_MFUN(raster_image_fill) {
    RETURN->v_int=0;
    auto *p=imageState(SELF,API);
    RGBA c;
    if(!p || !p->input.loaded() || !readColor(ARGS,c)) return;
    for(size_t i=0;i<p->input.rgba.size();i+=4)
        std::copy(c.begin(),c.end(),p->input.rgba.begin()+i);
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_rect) {
    RETURN->v_int=0;
    auto *p=imageState(SELF,API);
    auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
    RGBA c;
    if(!insideRect(p,x,y,w,h) || !readColor(ARGS,c)) return;
    for(int j=y;j<y+h;++j) for(int i=x;i<x+w;++i) paint(p->input,i,j,c);
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_line) {
    RETURN->v_int=0;
    auto *p=imageState(SELF,API);
    auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),x2=GET_NEXT_INT(ARGS),y2=GET_NEXT_INT(ARGS);
    RGBA c;
    if(!rasterPosition(p,x,y) || !rasterPosition(p,x2,y2) || !readColor(ARGS,c)) return;
    int dx=std::abs(static_cast<int>(x2-x)),dy=-std::abs(static_cast<int>(y2-y));
    int sx=x<x2?1:-1,sy=y<y2?1:-1,err=dx+dy;
    for(;;) {
        paint(p->input,x,y,c);
        if(x==x2 && y==y2) break;
        int e=2*err;
        if(e>=dy) { err+=dy; x+=sx; }
        if(e<=dx) { err+=dx; y+=sy; }
    }
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_circle) {
    RETURN->v_int=0;
    auto *p=imageState(SELF,API);
    auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS);
    RGBA c;
    if(!rasterPosition(p,x,y) || radius<0 || radius>8192 || !readColor(ARGS,c)) return;
    int loX=std::max<int>(0,x-radius),hiX=std::min<int>(p->input.width-1,x+radius);
    int loY=std::max<int>(0,y-radius),hiY=std::min<int>(p->input.height-1,y+radius);
    for(int j=loY;j<=hiY;++j) for(int i=loX;i<=hiX;++i) {
        int64_t dx=i-x,dy=j-y;
        if(dx*dx+dy*dy<=radius*radius) paint(p->input,i,j,c);
    }
    RETURN->v_int=1;
}
// Canvas operations preserve raw RGBA and non-destructive controls.
CK_DLL_MFUN(raster_image_canvas) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto ox=GET_NEXT_INT(ARGS),oy=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!rasterDimensions(w,h))return;
        if(ox < -8192 || ox > 8192 || oy < -8192 || oy > 8192)return;
        RasterPixels next; next.width=w; next.height=h;
        next.rgba.resize(static_cast<size_t>(w)*h*4,0);
        for(size_t y=0;y<p->input.height;++y) {
            auto dy=static_cast<int64_t>(y)+oy;
            if(dy<0||dy>=h)continue;
            for(size_t x=0;x<p->input.width;++x) {
                auto dx=static_cast<int64_t>(x)+ox;
                if(dx<0||dx>=w)continue;
                std::copy_n(p->input.rgba.begin()+(y*p->input.width+x)*4,4,
                    next.rgba.begin()+(static_cast<size_t>(dy)*w+static_cast<size_t>(dx))*4);
            }
        }
        p->input=std::move(next); RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_trim_alpha) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto threshold=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||threshold<0||threshold>255)return;
        size_t x0=p->input.width,y0=p->input.height,x1=0,y1=0;
        bool found=false;
        for(size_t y=0;y<p->input.height;++y)for(size_t x=0;x<p->input.width;++x)
            if(p->input.rgba[(y*p->input.width+x)*4+3]>threshold){
                found=true;x0=std::min(x0,x);y0=std::min(y0,y);
                x1=std::max(x1,x);y1=std::max(y1,y);
            }
        if(!found)return;
        RasterPixels next;next.width=x1-x0+1;next.height=y1-y0+1;
        next.rgba.resize(next.width*next.height*4);
        for(size_t y=0;y<next.height;++y)
            std::copy_n(p->input.rgba.begin()+((y+y0)*p->input.width+x0)*4,
                next.width*4,next.rgba.begin()+y*next.width*4);
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_trim_color) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto red=GET_NEXT_INT(ARGS),green=GET_NEXT_INT(ARGS),blue=GET_NEXT_INT(ARGS);
        auto alpha=GET_NEXT_INT(ARGS),tolerance=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded())return;
        t_CKINT target[4]={red,green,blue,alpha};
        for(auto v:target)if(v<0||v>255)return;
        if(tolerance<0||tolerance>255)return;
        size_t x0=p->input.width,y0=p->input.height,x1=0,y1=0;
        bool found=false;
        for(size_t y=0;y<p->input.height;++y)for(size_t x=0;x<p->input.width;++x){
            size_t i=(y*p->input.width+x)*4;
            bool different=false;
            for(int c=0;c<4;++c)
                if(std::abs(static_cast<int>(p->input.rgba[i+c])-static_cast<int>(target[c]))>tolerance)different=true;
            if(different){found=true;x0=std::min(x0,x);y0=std::min(y0,y);x1=std::max(x1,x);y1=std::max(y1,y);}
        }
        if(!found)return;
        RasterPixels next;next.width=x1-x0+1;next.height=y1-y0+1;
        next.rgba.resize(next.width*next.height*4);
        for(size_t y=0;y<next.height;++y)
            std::copy_n(p->input.rgba.begin()+((y+y0)*p->input.width+x0)*4,
                next.width*4,next.rgba.begin()+y*next.width*4);
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_crop) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        if(!insideRect(p,x,y,w,h)) return;
        RasterPixels next; next.width=w; next.height=h; next.rgba.resize(static_cast<size_t>(w)*h*4);
        for(int j=0;j<h;++j)
            std::copy_n(p->input.rgba.begin()+((static_cast<size_t>(y)+j)*p->input.width+x)*4,
                        w*4,next.rgba.begin()+static_cast<size_t>(j)*w*4);
        p->input=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_image_resize) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        if(!p || !p->input.loaded() || !rasterDimensions(w,h)) return;
        RasterPixels next; next.width=w; next.height=h; next.rgba.resize(static_cast<size_t>(w)*h*4);
        for(size_t y=0;y<next.height;++y) for(size_t x=0;x<next.width;++x) {
            size_t src=((y*p->input.height/next.height)*p->input.width+x*p->input.width/next.width)*4;
            std::copy_n(p->input.rgba.begin()+src,4,next.rgba.begin()+(y*next.width+x)*4);
        }
        p->input=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
// Inverse-coordinate resampling, shared by matrix and displacement-map adapters.
// Pixel centers are integer coordinates. Border: 0 transparent, 1 clamp.
// Filter: 0 nearest, 1 bilinear (premultiplied alpha).
namespace {
RGBA warpSample(const RasterPixels &p,double x,double y,int filter,int border) {
    if(!std::isfinite(x)||!std::isfinite(y))return {};
    const double maxX=p.width-1,maxY=p.height-1;
    if(border==1){x=std::clamp(x,0.0,maxX);y=std::clamp(y,0.0,maxY);}
    if(border==2){
        x=std::fmod(x,double(p.width));y=std::fmod(y,double(p.height));
        if(x<0)x+=p.width;if(y<0)y+=p.height;
    }else if(x< -1 || y< -1 || x>maxX+1 || y>maxY+1)return {};
    auto pixel=[&](int64_t i,int64_t j)->RGBA{
        if(border==2){
            const int64_t w=p.width,h=p.height;
            i=(i%w+w)%w;j=(j%h+h)%h;
        }
        if(i<0||j<0||i>=static_cast<int64_t>(p.width)||j>=static_cast<int64_t>(p.height))return {};
        size_t n=(static_cast<size_t>(j)*p.width+static_cast<size_t>(i))*4;
        return {p.rgba[n],p.rgba[n+1],p.rgba[n+2],p.rgba[n+3]};
    };
    if(filter==0)return pixel(static_cast<int64_t>(std::floor(x+0.5)),static_cast<int64_t>(std::floor(y+0.5)));
    auto i=static_cast<int64_t>(std::floor(x)),j=static_cast<int64_t>(std::floor(y));
    double u=x-i,v=y-j,alpha=0,rgb[3]={};
    for(int dy=0;dy<2;dy++)for(int dx=0;dx<2;dx++){
        RGBA q=pixel(i+dx,j+dy);
        double w=(dx?u:1-u)*(dy?v:1-v)*q[3];
        alpha+=w;
        for(int c=0;c<3;c++)rgb[c]+=w*q[c];
    }
    RGBA out{};
    out[3]=static_cast<unsigned char>(std::lround(std::clamp(alpha,0.0,255.0)));
    if(out[3])for(int c=0;c<3;c++)out[c]=static_cast<unsigned char>(std::lround(std::clamp(rgb[c]/alpha,0.0,255.0)));
    return out;
}
template<class Mapper>
bool warpRaster(RasterImageState *p,t_CKINT w,t_CKINT h,t_CKINT filter,t_CKINT border,Mapper map){
    if(!p||!p->input.loaded()||!rasterDimensions(w,h)||filter<0||filter>1||border<0||border>2)return false;
    RasterPixels next;next.width=w;next.height=h;next.rgba.resize(static_cast<size_t>(w)*h*4);
    for(size_t y=0;y<next.height;y++)for(size_t x=0;x<next.width;x++){
        double sx=0,sy=0;
        RGBA q=map(x,y,sx,sy)?warpSample(p->input,sx,sy,static_cast<int>(filter),static_cast<int>(border)):RGBA{};
        std::copy(q.begin(),q.end(),next.rgba.begin()+(y*next.width+x)*4);
    }
    p->input=std::move(next);return true;
}
}
CK_DLL_MFUN(raster_image_thumbnail) {
    RETURN->v_int=0;
    try {
        auto *src=imageState(SELF,API);
        auto *obj=GET_NEXT_OBJECT(ARGS);
        auto mw=GET_NEXT_INT(ARGS),mh=GET_NEXT_INT(ARGS);
        auto filter=GET_NEXT_INT(ARGS),overwrite=GET_NEXT_INT(ARGS);
        if(!src||!obj||!src->input.loaded()||!rasterDimensions(mw,mh)||
           filter<0||filter>1||(overwrite!=0&&overwrite!=1))return;
        auto *dst=imageState(obj,API);
        if(!dst||dst==src||(!overwrite&&dst->input.loaded()))return;
        double scale=std::min({1.0,static_cast<double>(mw)/src->input.width,static_cast<double>(mh)/src->input.height});
        size_t w=std::max<size_t>(1,static_cast<size_t>(std::lround(src->input.width*scale)));
        size_t h=std::max<size_t>(1,static_cast<size_t>(std::lround(src->input.height*scale)));
        RasterImageState next;next.controls=src->controls;
        next.input.width=w;next.input.height=h;next.input.rgba.resize(w*h*4);
        for(size_t y=0;y<h;++y)for(size_t x=0;x<w;++x){
            double sx=(x+0.5)*src->input.width/w-0.5;
            double sy=(y+0.5)*src->input.height/h-0.5;
            auto q=warpSample(src->input,sx,sy,static_cast<int>(filter),1);
            std::copy(q.begin(),q.end(),next.input.rgba.begin()+(y*w+x)*4);
        }
        *dst=std::move(next);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_warp_matrix) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto filter=GET_NEXT_INT(ARGS),border=GET_NEXT_INT(ARGS);
        if(!a||API->object->array_float_size(a)!=9||border<0||border>1)return;
        double m[9];
        for(int i=0;i<9;i++){m[i]=API->object->array_float_get_idx(a,i);if(!std::isfinite(m[i]))return;}
        if(m[6]==0&&m[7]==0&&m[8]==0)return;
        RETURN->v_int=warpRaster(p,w,h,filter,border,[&](double x,double y,double &sx,double &sy){
            double z=m[6]*x+m[7]*y+m[8];
            if(!std::isfinite(z)||z==0)return false;
            sx=(m[0]*x+m[1]*y+m[2])/z;sy=(m[3]*x+m[4]*y+m[5])/z;
            return std::isfinite(sx)&&std::isfinite(sy);
        });
    }catch(...){}
}


CK_DLL_MFUN(raster_image_optical_distortion) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto kind=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto filter=GET_NEXT_INT(ARGS),border=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||kind<0||kind>3||!params||
           API->object->array_float_size(params)!=4||filter<0||filter>1||border<0||border>1)return;
        double a[4];for(int i=0;i<4;i++){a[i]=API->object->array_float_get_idx(params,i);if(!std::isfinite(a[i])||std::abs(a[i])>10000)return;}
        const double cx=a[0],cy=a[1],radius=a[2],value=a[3],pi=std::acos(-1.0);
        if(radius<1e-6||value<=0||value>10)return;
        const auto w=p->input.width,h=p->input.height;
        RETURN->v_int=warpRaster(p,w,h,filter,border,[&](double x,double y,double &sx,double &sy){
            double dx=x-cx,dy=y-cy,r=std::hypot(dx,dy)/radius;
            sx=x;sy=y;
            if(kind==0&&r>0&&r<1){
                // Spherical interface, elementary Snell-law radial ray mapping.
                double theta=std::asin(r),sinT=r/value;
                if(sinT>1)return false;
                double delta=theta-std::asin(sinT);
                double rr=r-std::sqrt(1-r*r)*std::tan(delta);
                sx=cx+dx*rr/r;sy=cy+dy*rr/r;
            }else if(kind==1&&r>0&&r<1){
                double rr=std::sin(r*pi/2);
                double scale=1+(rr/r-1)*std::min(value,1.0);
                sx=cx+dx*scale;sy=cy+dy*scale;
            }else if(kind==2){
                // Cylindrical view, focal length radius, angular scale value.
                double angle=dx/radius*value;
                if(std::abs(angle)>=pi/2)return false;
                sx=cx+radius*std::tan(angle);sy=cy+dy/std::cos(angle);
            }else if(kind==3){
                // Inverse stereographic projection into an equirectangular image.
                double longitude=std::atan2(dy,dx)/(2*pi)+0.5;
                longitude-=std::floor(longitude);
                sx=longitude*(w-1);
                sy=(2*std::atan(r/value)/pi)*(h-1);
            }
            return std::isfinite(sx)&&std::isfinite(sy);
        });
    }catch(...){}
}

CK_DLL_MFUN(raster_image_geometric_distortion) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto kind=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto filter=GET_NEXT_INT(ARGS),border=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||kind<0||kind>7||!params||
           API->object->array_float_size(params)!=5||filter<0||filter>1||border<0||border>1)return;
        double a[5];
        for(int i=0;i<5;i++){a[i]=API->object->array_float_get_idx(params,i);if(!std::isfinite(a[i])||std::abs(a[i])>10000)return;}
        const double cx=a[0],cy=a[1],radius=a[2],strength=a[3],frequency=a[4];
        if(radius<=0||radius<1e-6||std::abs(strength)>100||frequency<0||frequency>100)return;
        if(strength==0){RETURN->v_int=1;return;}
        const auto w=p->input.width,h=p->input.height;
        RETURN->v_int=warpRaster(p,w,h,filter,border,[&](double x,double y,double &sx,double &sy){
            double dx=x-cx,dy=y-cy,r=std::hypot(dx,dy)/radius;
            sx=x;sy=y;
            if(kind==0||kind==1||kind==2){
                double k=kind==0?std::abs(strength):kind==1?-std::abs(strength):strength;
                double scale=1+k*r*r+(kind==2?frequency*r*r*r*r:0);
                sx=cx+dx*scale;sy=cy+dy*scale;
            }else if(kind==3){
                sx=x+strength*std::sin(dy/radius*frequency);
            }else if(kind==4){
                if(r>0){double shift=strength*std::sin(r*frequency);sx=x+dx/(r*radius)*shift;sy=y+dy/(r*radius)*shift;}
            }else if(kind==5&&r<1){
                double t=strength*(1-r)*(1-r),c=std::cos(t),s=std::sin(t);
                sx=cx+c*dx-s*dy;sy=cy+s*dx+c*dy;
            }else if(kind==6&&r>0&&r<1){
                double scale=std::exp(strength*(1-r));sx=cx+dx*scale;sy=cy+dy*scale;
            }else if(kind==7){
                sx=x+strength*std::sin(std::floor(y)*frequency);
            }
            return std::isfinite(sx)&&std::isfinite(sy);
        });
    }catch(...){}
}




CK_DLL_MFUN(raster_image_coordinate_map){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto coordinates=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto relative=GET_NEXT_INT(ARGS),filter=GET_NEXT_INT(ARGS),border=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!rasterDimensions(w,h)||!coordinates||
           relative<0||relative>1||filter<0||filter>1||border<0||border>2)return;
        const size_t n=size_t(w)*h*2;
        if(API->object->array_float_size(coordinates)!=static_cast<t_CKINT>(n))return;
        std::vector<double> values(n);
        for(size_t i=0;i<n;i++){
            values[i]=API->object->array_float_get_idx(coordinates,i);
            if(!std::isfinite(values[i]))return;
        }
        RETURN->v_int=warpRaster(p,w,h,filter,border,[&](double x,double y,double &sx,double &sy){
            size_t i=(size_t(y)*w+size_t(x))*2;
            sx=values[i]+(relative?x:0);sy=values[i+1]+(relative?y:0);
            return std::isfinite(sx)&&std::isfinite(sy);
        });
    }catch(...){}
}
CK_DLL_MFUN(raster_image_project_texture){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),kind=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto filter=GET_NEXT_INT(ARGS),border=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!rasterDimensions(w,h)||kind<0||kind>5||!params||
           API->object->array_float_size(params)!=4||filter<0||filter>1||border<0||border>2)return;
        double a[4];for(int i=0;i<4;i++){a[i]=API->object->array_float_get_idx(params,i);if(!std::isfinite(a[i])||std::abs(a[i])>8192)return;}
        if(a[2]<=0||a[3]<=0)return;
        const double sw=p->input.width,sh=p->input.height,pi=std::acos(-1.0);
        RETURN->v_int=warpRaster(p,w,h,filter,border,[&](double x,double y,double &sx,double &sy){
            double u=(x+0.5)/w,v=(y+0.5)/h,dx=(u-a[0])/a[2],dy=(v-a[1])/a[3];
            if(kind==0){sx=(dx+0.5)*sw-0.5;sy=(dy+0.5)*sh-0.5;}
            else if(kind==1){
                double r2=dx*dx+dy*dy;if(r2>1)return false;
                double z=std::sqrt(std::max(0.0,1-r2));
                sx=(0.5+std::atan2(dx,z)/(2*pi))*sw-0.5;
                sy=(0.5+std::asin(std::clamp(dy,-1.0,1.0))/pi)*sh-0.5;
            }else if(kind==2){
                if(std::abs(dx)>1)return false;
                sx=(0.5+std::asin(dx)/(2*pi))*sw-0.5;
                sy=(dy+0.5)*sh-0.5;
            }else if(kind==3){
                // Cartesian source to polar output: angle on X, radius on Y.
                double theta=2*pi*u;
                sx=a[0]*sw-0.5+v*a[2]*sw*std::cos(theta);
                sy=a[1]*sh-0.5+v*a[3]*sh*std::sin(theta);
            }else if(kind==4){
                double r=std::hypot(dx,dy);if(r>1)return false;
                double theta=std::atan2(dy,dx)/(2*pi);theta-=std::floor(theta);
                sx=theta*sw-0.5;sy=r*sh-0.5;
            }else{
                sx=(u*a[2]+a[0])*sw-0.5;sy=(v*a[3]+a[1])*sh-0.5;
            }
            return std::isfinite(sx)&&std::isfinite(sy);
        });
    }catch(...){}
}

CK_DLL_MFUN(raster_image_warp_displacement) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto filter=GET_NEXT_INT(ARGS),border=GET_NEXT_INT(ARGS);
        if(!a||!rasterDimensions(w,h)||border<0||border>1)return;
        size_t n=static_cast<size_t>(w)*h*2;
        if(API->object->array_float_size(a)!=static_cast<t_CKINT>(n))return;
        for(size_t i=0;i<n;i++)if(!std::isfinite(API->object->array_float_get_idx(a,i)))return;
        RETURN->v_int=warpRaster(p,w,h,filter,border,[&](double x,double y,double &sx,double &sy){
            size_t i=(static_cast<size_t>(y)*w+static_cast<size_t>(x))*2;
            sx=x+API->object->array_float_get_idx(a,i);
            sy=y+API->object->array_float_get_idx(a,i+1);
            return std::isfinite(sx)&&std::isfinite(sy);
        });
    }catch(...){}
}

namespace {
using BlendRGB=std::array<double,3>;
double blendLum(const BlendRGB &c){return 0.3*c[0]+0.59*c[1]+0.11*c[2];}
double blendSat(const BlendRGB &c){return *std::max_element(c.begin(),c.end())-*std::min_element(c.begin(),c.end());}
BlendRGB blendSetLum(BlendRGB c,double l){
    double d=l-blendLum(c);for(auto &v:c)v+=d;
    double n=*std::min_element(c.begin(),c.end()),x=*std::max_element(c.begin(),c.end());
    if(n<0)for(auto &v:c)v=l+(v-l)*l/(l-n);
    if(x>1)for(auto &v:c)v=l+(v-l)*(1-l)/(x-l);
    for(auto &v:c)v=std::clamp(v,0.0,1.0);
    return c;
}
BlendRGB blendSetSat(BlendRGB c,double sat){
    std::array<int,3> order{{0,1,2}};
    std::sort(order.begin(),order.end(),[&](int a,int b){return c[a]<c[b];});
    double lo=c[order[0]],hi=c[order[2]];
    if(hi>lo){c[order[1]]=(c[order[1]]-lo)*sat/(hi-lo);c[order[2]]=sat;}
    else c[order[1]]=c[order[2]]=0;
    c[order[0]]=0;return c;
}
double blendChannel(double b,double s,int mode){
    switch(mode){
    case 1:return b*s;
    case 2:return b+s-b*s;
    case 3:return b<=0.5?2*b*s:1-2*(1-b)*(1-s);
    case 4:{double d=b<=0.25?((16*b-12)*b+4)*b:std::sqrt(b);
        return s<=0.5?b-(1-2*s)*b*(1-b):b+(2*s-1)*(d-b);}
    case 5:return s<=0.5?2*b*s:1-2*(1-b)*(1-s);
    case 6:return std::abs(b-s);
    case 7:return std::min(1.0,b+s);
    case 8:return std::max(0.0,b-s);
    case 9:return std::max(b,s);
    case 10:return std::min(b,s);
    default:return s;
    }
}
BlendRGB blendColor(const BlendRGB &b,const BlendRGB &s,int mode){
    switch(mode){
    case 11:return blendSetLum(blendSetSat(s,blendSat(b)),blendLum(b));
    case 12:return blendSetLum(blendSetSat(b,blendSat(s)),blendLum(b));
    case 13:return blendSetLum(b,blendLum(s));
    case 14:return blendSetLum(s,blendLum(b));
    default:{BlendRGB c{};for(int i=0;i<3;++i)c[i]=blendChannel(b[i],s[i],mode);return c;}
    }
}
// Coordinate-local deterministic dissolve; unsigned arithmetic is portable.
double dissolveAlpha(double alpha,int64_t x,int64_t y,uint64_t seed){
    if(alpha<=0)return 0;
    if(alpha>=1)return 1;
    uint64_t v=seed^(static_cast<uint64_t>(x)*0x9e3779b97f4a7c15ULL)^(static_cast<uint64_t>(y)*0xd6e8feb86659fd93ULL);
    v+=0x9e3779b97f4a7c15ULL;
    v=(v^(v>>30))*0xbf58476d1ce4e5b9ULL;
    v=(v^(v>>27))*0x94d049bb133111ebULL;
    v^=v>>31;
    return static_cast<double>(v>>11)*(1.0/9007199254740992.0)<alpha?1.0:0.0;
}
void blendPixel(unsigned char *dst,const BlendRGB &src,double as,int mode){
    if(as<=0)return;
    double ab=dst[3]/255.0,a=as+ab*(1-as);
    BlendRGB b{{dst[0]/255.0,dst[1]/255.0,dst[2]/255.0}};
    auto blended=blendColor(b,src,mode);
    for(int c=0;c<3;++c){
        double value=(as*(1-ab)*src[c]+as*ab*blended[c]+(1-as)*ab*b[c])/a;
        dst[c]=static_cast<unsigned char>(std::lround(std::clamp(value,0.0,1.0)*255));
    }
    dst[3]=static_cast<unsigned char>(std::lround(std::clamp(a,0.0,1.0)*255));
}
}
CK_DLL_MFUN(raster_image_dissolve){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto arr=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto opacity=GET_NEXT_FLOAT(ARGS);auto seed=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!arr||!rasterDimensions(w,h)||x< -8192||x>8192||
           y< -8192||y>8192||!std::isfinite(opacity)||opacity<0||opacity>1||
           API->object->array_int_size(arr)!=w*h*4)return;
        for(t_CKINT i=0;i<w*h*4;++i){auto v=API->object->array_int_get_idx(arr,i);if(v<0||v>255)return;}
        for(t_CKINT j=std::max<t_CKINT>(0,-y);j<h&&y+j<static_cast<t_CKINT>(p->input.height);++j)
            for(t_CKINT i=std::max<t_CKINT>(0,-x);i<w&&x+i<static_cast<t_CKINT>(p->input.width);++i){
                size_t q=(static_cast<size_t>(j)*w+i)*4;
                size_t d=(static_cast<size_t>(y+j)*p->input.width+x+i)*4;
                BlendRGB c{};for(int k=0;k<3;++k)c[k]=API->object->array_int_get_idx(arr,q+k)/255.0;
                double a=dissolveAlpha(API->object->array_int_get_idx(arr,q+3)/255.0*opacity,i,j,static_cast<uint64_t>(seed));
                blendPixel(p->input.rgba.data()+d,c,a,0);
            }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_composite_mode){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto arr=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto opacity=GET_NEXT_FLOAT(ARGS);auto mode=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!arr||!rasterDimensions(w,h)||x< -8192||x>8192||
           y< -8192||y>8192||!std::isfinite(opacity)||opacity<0||opacity>1||
           mode<0||mode>14||API->object->array_int_size(arr)!=w*h*4)return;
        for(t_CKINT i=0;i<w*h*4;++i){auto v=API->object->array_int_get_idx(arr,i);if(v<0||v>255)return;}
        for(t_CKINT j=std::max<t_CKINT>(0,-y);j<h&&y+j<static_cast<t_CKINT>(p->input.height);++j)
            for(t_CKINT i=std::max<t_CKINT>(0,-x);i<w&&x+i<static_cast<t_CKINT>(p->input.width);++i){
                size_t q=(static_cast<size_t>(j)*w+i)*4;
                size_t d=(static_cast<size_t>(y+j)*p->input.width+x+i)*4;
                BlendRGB c{};for(int k=0;k<3;++k)c[k]=API->object->array_int_get_idx(arr,q+k)/255.0;
                blendPixel(p->input.rgba.data()+d,c,API->object->array_int_get_idx(arr,q+3)/255.0*opacity,static_cast<int>(mode));
            }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_composite) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto arr=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto opacity=GET_NEXT_FLOAT(ARGS);
        if(!p || !p->input.loaded() || !arr || !rasterDimensions(w,h) ||
           x< -8192 || x>8192 || y< -8192 || y>8192 ||
           !std::isfinite(opacity) || opacity<0 || opacity>1 ||
           API->object->array_int_size(arr)!=w*h*4) return;
        for(t_CKINT i=0;i<w*h*4;++i) {
            auto v=API->object->array_int_get_idx(arr,i);
            if(v<0 || v>255) return;
        }
        for(int j=std::max<t_CKINT>(0,-y);j<h && y+j<static_cast<t_CKINT>(p->input.height);++j)
            for(int i=std::max<t_CKINT>(0,-x);i<w && x+i<static_cast<t_CKINT>(p->input.width);++i) {
                size_t src=(static_cast<size_t>(j)*w+i)*4;
                size_t dst=((static_cast<size_t>(y+j)*p->input.width)+x+i)*4;
                double a=API->object->array_int_get_idx(arr,src+3)/255.0*opacity;
                if(a==0) continue;
                double b=p->input.rgba[dst+3]/255.0*(1-a),out=a+b;
                for(int c=0;c<3;++c) p->input.rgba[dst+c]=static_cast<unsigned char>(
                    std::lround(std::clamp((API->object->array_int_get_idx(arr,src+c)*a+p->input.rgba[dst+c]*b)/out,0.0,255.0)));
                p->input.rgba[dst+3]=static_cast<unsigned char>(std::lround(std::clamp(out*255,0.0,255.0)));
            }
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(raster_image_audio_samples) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto channels=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!a||(channels!=1&&channels!=2)) return;
        size_t count=p->input.rgba.size()/4;
        if(API->object->array_float_size(a)!=static_cast<t_CKINT>(count*channels)) return;
        auto component=[&](size_t i,int c) {
            double v=p->input.rgba[4*i+c]*p->controls[c]+(c<3?255*p->controls[4]:0);
            return std::lround(std::clamp(v,0.0,255.0))/255.0;
        };
        for(size_t i=0;i<count;++i) {
            double red=component(i,0),green=component(i,1),blue=component(i,2),alpha=component(i,3);
            double lum=0.2126*red+0.7152*green+0.0722*blue;
            if(channels==1) API->object->array_float_set_idx(a,i,std::clamp(2*lum-1,-1.0,1.0)*alpha);
            else {
                double left=(red+green)*0.5,right=(blue+green)*0.5;
                API->object->array_float_set_idx(a,2*i,(2*left-1)*alpha);
                API->object->array_float_set_idx(a,2*i+1,(2*right-1)*alpha);
            }
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_image_heightmap) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!a) return;
        size_t n=p->input.rgba.size()/4;
        if(API->object->array_float_size(a)!=static_cast<t_CKINT>(n)) return;
        for(size_t i=0;i<n;++i) {
            auto component=[&](int c) {
                double v=p->input.rgba[4*i+c]*p->controls[c]+(c<3?255*p->controls[4]:0);
                return std::lround(std::clamp(v,0.0,255.0))/255.0;
            };
            double v=0.2126*component(0)+0.7152*component(1)+0.0722*component(2);
            API->object->array_float_set_idx(a,i,std::clamp(v*component(3),0.0,1.0));
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_image_export_pitches) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto low=GET_NEXT_INT(ARGS),high=GET_NEXT_INT(ARGS),threshold=GET_NEXT_INT(ARGS),scan=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!a||low<0||high>127||low>high||
           threshold<1||threshold>255||scan<0||scan>2) return;
        size_t w=p->input.width,h=p->input.height,n=w*h;
        if(n>100000||API->object->array_int_size(a)!=static_cast<t_CKINT>(n)) return;
        for(size_t i=0;i<n;++i) {
            size_t x=scan==1?i/h:i%w,y=scan==1?i%h:i/w;
            if(scan==2&&y%2) x=w-1-x;
            size_t pos=(y*w+x)*4;
            auto component=[&](int c) {
                double v=p->input.rgba[pos+c]*p->controls[c]+(c<3?255*p->controls[4]:0);
                return std::lround(std::clamp(v,0.0,255.0));
            };
            t_CKINT pitch=-1;
            if(component(3)>=threshold) {
                double lum=(0.2126*component(0)+0.7152*component(1)+0.0722*component(2))/255.0;
                pitch=low+std::lround(std::clamp(lum,0.0,1.0)*(high-low));
            }
            API->object->array_int_set_idx(a,i,pitch);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_image_export_blend) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto other=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        double t=GET_NEXT_FLOAT(ARGS);
        auto rgb=GET_NEXT_INT(ARGS);
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!other||!out||!std::isfinite(t)||t<0||t>1||
           rgb<0||rgb>0xffffff) return;
        size_t n=p->input.rgba.size();
        if(n>16777216||API->object->array_int_size(other)!=static_cast<t_CKINT>(n)||
           API->object->array_int_size(out)!=static_cast<t_CKINT>(n)) return;
        for(size_t i=0;i<n;++i) {
            auto v=API->object->array_int_get_idx(other,i);
            if(v<0||v>255) return;
        }
        auto component=[&](size_t i,int c) {
            double v=p->input.rgba[i+c]*p->controls[c]+(c<3?255*p->controls[4]:0);
            return std::lround(std::clamp(v,0.0,255.0));
        };
        for(size_t i=0;i<n;i+=4) {
            double a=component(i,3)/255.0;
            double b=API->object->array_int_get_idx(other,i+3)/255.0;
            for(int c=0;c<3;++c) {
                double bg=(rgb>>(16-8*c))&255;
                double left=component(i,c)*a+bg*(1-a);
                double right=API->object->array_int_get_idx(other,i+c)*b+bg*(1-b);
                API->object->array_int_set_idx(out,i+c,std::lround(std::clamp(left*(1-t)+right*t,0.0,255.0)));
            }
            API->object->array_int_set_idx(out,i+3,255);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
struct RasterCaptureState {
    media_capture::Frame frame;
};
t_CKUINT rasterCaptureOffset=0;
RasterCaptureState *captureState(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<RasterCaptureState *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,rasterCaptureOffset)));
}
}
CK_DLL_CTOR(raster_capture_ctor) {
    OBJ_MEMBER_UINT(SELF,rasterCaptureOffset)=reinterpret_cast<uintptr_t>(new(std::nothrow) RasterCaptureState);
}
CK_DLL_DTOR(raster_capture_dtor) {
    delete captureState(SELF,API); OBJ_MEMBER_UINT(SELF,rasterCaptureOffset)=0;
}
CK_DLL_MFUN(raster_capture_platform) {
    RETURN->v_int=static_cast<int>(media_capture::platform());
}
CK_DLL_MFUN(raster_capture_supported) {
    auto source=GET_NEXT_INT(ARGS);
    RETURN->v_int=(source==1&&media_capture::cameraSupported())||(source==2&&media_capture::screenSupported());
}
CK_DLL_MFUN(raster_capture_devices) {
    auto source=GET_NEXT_INT(ARGS);
    RETURN->v_int=-1;
    try {
        if(source==2) { int w=0,h=0; RETURN->v_int=media_capture::screenSize(w,h)?1:0; return; }
        if(source==1) { std::vector<std::string> names; RETURN->v_int=media_capture::cameraDevices(names); }
    } catch(...) {}
}
CK_DLL_MFUN(raster_capture_device_name) {
    std::string name;
    try {
        auto source=GET_NEXT_INT(ARGS),index=GET_NEXT_INT(ARGS);
        std::vector<std::string> names;
        if(source==2&&index==0) { int w=0,h=0; if(media_capture::screenSize(w,h)) name="primary"; }
        if(source==1&&index>=0&&media_capture::cameraDevices(names)>=0&&
           static_cast<uint64_t>(index)<names.size()) name=names[index];
    } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,name.c_str(),FALSE);
}
CK_DLL_MFUN(raster_capture_camera) {
    RETURN->v_int=0;
    try {
        auto *p=captureState(SELF,API); auto name=GET_NEXT_STRING_SAFE(ARGS);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        if(!p||!media_capture::Frame::dimensions(w,h)) return;
        media_capture::Frame next;
        if(!media_capture::cameraSnapshot(name,static_cast<int>(w),static_cast<int>(h),next)||!next.valid()) return;
        p->frame=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_capture_screen_width) {
    int w=0,h=0; RETURN->v_int=media_capture::screenSize(w,h)?w:-1;
}
CK_DLL_MFUN(raster_capture_screen_height) {
    int w=0,h=0; RETURN->v_int=media_capture::screenSize(w,h)?h:-1;
}
CK_DLL_MFUN(raster_capture_screen) {
    RETURN->v_int=0;
    try {
        auto *p=captureState(SELF,API);
        auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        if(!p) return;
        media_capture::Frame next;
        if(!media_capture::screenSnapshot(x,y,w,h,next)||!next.valid()) return;
        p->frame=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_capture_ingest) {
    RETURN->v_int=0;
    try {
        auto *p=captureState(SELF,API); auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        double seconds=GET_NEXT_FLOAT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!a||!media_capture::Frame::dimensions(w,h)||!std::isfinite(seconds)||seconds<0) return;
        size_t n=static_cast<size_t>(w)*h*4;
        if(API->object->array_int_size(a)!=static_cast<t_CKINT>(n)) return;
        media_capture::Frame next; next.width=static_cast<int>(w); next.height=static_cast<int>(h); next.seconds=seconds;
        next.rgba.resize(n);
        for(size_t k=0;k<n;++k) {
            auto v=API->object->array_int_get_idx(a,k);
            if(v<0||v>255) return;
            next.rgba[k]=static_cast<unsigned char>(v);
        }
        p->frame=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_capture_ready) {
    auto *p=captureState(SELF,API); RETURN->v_int=p&&p->frame.valid();
}
CK_DLL_MFUN(raster_capture_width) {
    auto *p=captureState(SELF,API); RETURN->v_int=p&&p->frame.valid()?p->frame.width:-1;
}
CK_DLL_MFUN(raster_capture_height) {
    auto *p=captureState(SELF,API); RETURN->v_int=p&&p->frame.valid()?p->frame.height:-1;
}
CK_DLL_MFUN(raster_capture_seconds) {
    auto *p=captureState(SELF,API); RETURN->v_float=p&&p->frame.valid()?p->frame.seconds:-1;
}
CK_DLL_MFUN(raster_capture_export) {
    RETURN->v_int=0;
    auto *p=captureState(SELF,API);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    if(!p||!p->frame.valid()||!a||API->object->array_int_size(a)!=static_cast<t_CKINT>(p->frame.rgba.size())) return;
    for(size_t k=0;k<p->frame.rgba.size();++k) API->object->array_int_set_idx(a,k,p->frame.rgba[k]);
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_capture_clear) {
    if(auto *p=captureState(SELF,API)) p->frame=media_capture::Frame{};
}
CK_DLL_MFUN(raster_capture_save) {
    RETURN->v_int=0;
    try {
        auto *p=captureState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!p||!p->frame.valid()||format(path).empty()) return;
        RasterPixels snapshot;
        snapshot.width=p->frame.width; snapshot.height=p->frame.height;
        snapshot.rgba=p->frame.rgba;
        SequenceOutput output;
        if(snapshot.render({{1,1,1,1,0}},format(path),output,path)) {
            output.committed=true; RETURN->v_int=1;
        }
    } catch(...) {}
}
CK_DLL_MFUN(raster_image_import_capture) {
    RETURN->v_int=0;
    try {
        auto *p=imageState(SELF,API);
        auto *obj=GET_NEXT_OBJECT(ARGS);
        auto *source=obj?captureState(obj,API):nullptr;
        if(!p||!source||!source->frame.valid()) return;
        RasterPixels next;
        next.width=source->frame.width; next.height=source->frame.height;
        next.rgba=source->frame.rgba;
        p->input=std::move(next); p->reset();
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
struct RasterLayerEffect {
    double gain=1, offset=0, opacity=1;
    int mode=0;
    bool enabled=true;
    std::vector<unsigned char> mask;
};
struct RasterLayerEntry {
    RasterImageState image;
    std::string name;
    t_CKINT x=0,y=0;
    bool visible=true,locked=false,group=false;
    uint64_t id=0,parentId=0;
    int blendMode=0;
    double layerOpacity=1.0;
    t_CKINT dissolveSeed=0;
    std::vector<unsigned char> mask;
    bool maskEnabled=true;
    std::vector<RasterLayerEffect> effects;
    size_t bytes() const {
        size_t total=image.input.rgba.size()+mask.size();
        for(const auto &effect:effects) total+=effect.mask.size();
        return total;
    }
};
struct RasterLayerState {
    uint64_t nextId=1;
    std::vector<RasterLayerEntry> layers;
    size_t bytes() const {
        size_t n=0;for(const auto &layer:layers)n+=layer.bytes();return n;
    }
};
constexpr size_t layerByteLimit=256u*1024u*1024u;
constexpr size_t layerCountLimit=1024;
t_CKUINT rasterLayerOffset=0;
RasterLayerState *layerState(Chuck_Object *self,CK_DL_API API){
    return reinterpret_cast<RasterLayerState *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,rasterLayerOffset)));
}
bool layerIndex(const RasterLayerState *p,t_CKINT i){return p&&i>=0&&static_cast<size_t>(i)<p->layers.size();}
bool layerFlag(t_CKINT v){return v==0||v==1;}
bool layerPosition(t_CKINT v){return v>=-8192&&v<=8192;}
t_CKINT layerFind(const RasterLayerState *p,uint64_t id){
    if(!p||!id)return -1;
    for(size_t i=0;i<p->layers.size();++i)if(p->layers[i].id==id)return static_cast<t_CKINT>(i);
    return -1;
}
bool layerAncestorLocked(const RasterLayerState *p,t_CKINT i){
    if(!layerIndex(p,i))return true;
    uint64_t id=p->layers[i].parentId;
    for(size_t n=0;id&&n<p->layers.size();++n){
        auto j=layerFind(p,id);
        if(j<0||p->layers[j].locked)return true;
        id=p->layers[j].parentId;
    }
    return id!=0;
}
bool layerEffectiveLocked(const RasterLayerState *p,t_CKINT i){
    return !layerIndex(p,i)||p->layers[i].locked||layerAncestorLocked(p,i);
}
bool layerHasChildren(const RasterLayerState *p,uint64_t id){
    for(const auto &e:p->layers)if(e.parentId==id)return true;
    return false;
}
bool layerWouldCycle(const RasterLayerState *p,uint64_t child,uint64_t parent){
    for(size_t n=0;parent&&n<p->layers.size();++n){
        if(parent==child)return true;
        auto i=layerFind(p,parent);if(i<0)return true;
        parent=p->layers[i].parentId;
    }
    return parent!=0;
}
}
CK_DLL_CTOR(raster_layers_ctor){
    OBJ_MEMBER_UINT(SELF,rasterLayerOffset)=0;
    auto *p=new(std::nothrow) RasterLayerState;
    OBJ_MEMBER_UINT(SELF,rasterLayerOffset)=reinterpret_cast<uintptr_t>(p);
}
CK_DLL_DTOR(raster_layers_dtor){
    delete layerState(SELF,API);OBJ_MEMBER_UINT(SELF,rasterLayerOffset)=0;
}
CK_DLL_MFUN(raster_layers_count){
    auto *p=layerState(SELF,API);RETURN->v_int=p?static_cast<t_CKINT>(p->layers.size()):0;
}
CK_DLL_MFUN(raster_layers_add){
    RETURN->v_int=-1;
    try{
        auto *p=layerState(SELF,API);auto *obj=GET_NEXT_OBJECT(ARGS);
        auto name=GET_NEXT_STRING_SAFE(ARGS);auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS);
        auto *src=obj?imageState(obj,API):nullptr;
        if(!p||!src||!src->input.loaded()||p->layers.size()>=layerCountLimit||
           !layerPosition(x)||!layerPosition(y)||name.size()>4096||p->nextId==std::numeric_limits<uint64_t>::max()||
           src->input.rgba.size()>layerByteLimit-p->bytes())return;
        RasterLayerEntry next;next.image=*src;next.name=std::move(name);next.x=x;next.y=y;next.id=p->nextId;
        p->layers.push_back(std::move(next));++p->nextId;RETURN->v_int=static_cast<t_CKINT>(p->layers.size()-1);
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_duplicate){
    RETURN->v_int=-1;
    try{
        auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
        if(!layerIndex(p,i)||p->layers[i].group||layerAncestorLocked(p,i)||p->layers.size()>=layerCountLimit||p->nextId==std::numeric_limits<uint64_t>::max()||
           p->layers[i].bytes()>layerByteLimit-p->bytes())return;
        RasterLayerEntry next=p->layers[i];next.id=p->nextId;p->layers.push_back(std::move(next));++p->nextId;
        RETURN->v_int=static_cast<t_CKINT>(p->layers.size()-1);
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_remove){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    if(layerEffectiveLocked(p,i)||layerHasChildren(p,p->layers[i].id))return;
    p->layers.erase(p->layers.begin()+i);RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_move){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),j=GET_NEXT_INT(ARGS);
    if(layerEffectiveLocked(p,i)||!layerIndex(p,j)||p->layers[i].parentId!=p->layers[j].parentId)return;
    auto a=p->layers.begin();
    if(i<j)std::rotate(a+i,a+i+1,a+j+1);
    else if(i>j)std::rotate(a+j,a+i,a+i+1);
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_name){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_string=API->object->create_string(VM,layerIndex(p,i)?p->layers[i].name.c_str():"",FALSE);
}
CK_DLL_MFUN(raster_layers_rename){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);auto name=GET_NEXT_STRING_SAFE(ARGS);
        if(layerEffectiveLocked(p,i)||name.size()>4096)return;
        p->layers[i].name=std::move(name);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_visible){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=layerIndex(p,i)?static_cast<t_CKINT>(p->layers[i].visible):-1;
}
CK_DLL_MFUN(raster_layers_set_visible){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),v=GET_NEXT_INT(ARGS);
    if(!layerIndex(p,i)||layerAncestorLocked(p,i)||!layerFlag(v))return;
    p->layers[i].visible=v;RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_locked){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=layerIndex(p,i)?static_cast<t_CKINT>(p->layers[i].locked):-1;
}
CK_DLL_MFUN(raster_layers_set_locked){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),v=GET_NEXT_INT(ARGS);
    if(!layerIndex(p,i)||layerAncestorLocked(p,i)||!layerFlag(v))return;
    p->layers[i].locked=v;RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_position){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    if(!layerIndex(p,i)||!a||API->object->array_int_size(a)!=2)return;
    API->object->array_int_set_idx(a,0,p->layers[i].x);
    API->object->array_int_set_idx(a,1,p->layers[i].y);RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_set_position){
    RETURN->v_int=0;auto *p=layerState(SELF,API);
    auto i=GET_NEXT_INT(ARGS),x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS);
    if(layerEffectiveLocked(p,i)||!layerPosition(x)||!layerPosition(y))return;
    p->layers[i].x=x;p->layers[i].y=y;RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_get_image){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);auto *obj=GET_NEXT_OBJECT(ARGS);
        auto overwrite=GET_NEXT_INT(ARGS);auto *dst=obj?imageState(obj,API):nullptr;
        if(!layerIndex(p,i)||p->layers[i].group||!dst||!layerFlag(overwrite)||(!overwrite&&dst->input.loaded()))return;
        RasterImageState next=p->layers[i].image;*dst=std::move(next);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_set_image){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);auto *obj=GET_NEXT_OBJECT(ARGS);
        auto overwrite=GET_NEXT_INT(ARGS);auto *src=obj?imageState(obj,API):nullptr;
        if(layerEffectiveLocked(p,i)||p->layers[i].group||!src||!src->input.loaded()||overwrite!=1||
           src->input.rgba.size()>layerByteLimit-p->bytes()+p->layers[i].image.input.rgba.size())return;
        if((!p->layers[i].mask.empty()||!p->layers[i].effects.empty())&&(src->input.width!=p->layers[i].image.input.width||src->input.height!=p->layers[i].image.input.height))return;
        RasterImageState next=*src;p->layers[i].image=std::move(next);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_add_group){
    RETURN->v_int=-1;
    try{
        auto *p=layerState(SELF,API);auto name=GET_NEXT_STRING_SAFE(ARGS);
        auto parent=GET_NEXT_INT(ARGS);
        if(!p||p->layers.size()>=layerCountLimit||name.size()>4096||
           p->nextId==std::numeric_limits<uint64_t>::max()||parent< -1)return;
        if(parent>=0&&(!layerIndex(p,parent)||!p->layers[parent].group||layerEffectiveLocked(p,parent)))return;
        RasterLayerEntry e;e.group=true;e.id=p->nextId;e.name=std::move(name);
        if(parent>=0)e.parentId=p->layers[parent].id;
        p->layers.push_back(std::move(e));++p->nextId;
        RETURN->v_int=static_cast<t_CKINT>(p->layers.size()-1);
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_is_group){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=layerIndex(p,i)?static_cast<t_CKINT>(p->layers[i].group):-1;
}
CK_DLL_MFUN(raster_layers_parent){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=layerIndex(p,i)?layerFind(p,p->layers[i].parentId):-2;
}
CK_DLL_MFUN(raster_layers_set_parent){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),parent=GET_NEXT_INT(ARGS);
    if(layerEffectiveLocked(p,i)||parent< -1)return;
    uint64_t id=0;
    if(parent>=0){
        if(!layerIndex(p,parent)||!p->layers[parent].group||layerEffectiveLocked(p,parent))return;
        id=p->layers[parent].id;
        if(layerWouldCycle(p,p->layers[i].id,id))return;
    }
    p->layers[i].parentId=id;RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_child_count){
    RETURN->v_int=-1;auto *p=layerState(SELF,API);auto parent=GET_NEXT_INT(ARGS);
    if(!p||parent< -1||(parent>=0&&(!layerIndex(p,parent)||!p->layers[parent].group)))return;
    uint64_t id=parent<0?0:p->layers[parent].id;t_CKINT n=0;
    for(const auto &e:p->layers)if(e.parentId==id)++n;
    RETURN->v_int=n;
}
CK_DLL_MFUN(raster_layers_child_at){
    RETURN->v_int=-1;auto *p=layerState(SELF,API);auto parent=GET_NEXT_INT(ARGS),ordinal=GET_NEXT_INT(ARGS);
    if(!p||parent< -1||ordinal<0||(parent>=0&&(!layerIndex(p,parent)||!p->layers[parent].group)))return;
    uint64_t id=parent<0?0:p->layers[parent].id;
    for(size_t i=0;i<p->layers.size();++i)if(p->layers[i].parentId==id){
        if(ordinal==0){RETURN->v_int=static_cast<t_CKINT>(i);return;}--ordinal;
    }
}
CK_DLL_MFUN(raster_layers_effective_visible){
    RETURN->v_int=-1;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    if(!layerIndex(p,i))return;
    for(size_t n=0;n<p->layers.size();++n){
        const auto &e=p->layers[i];if(!e.visible){RETURN->v_int=0;return;}
        if(!e.parentId){RETURN->v_int=1;return;}
        i=layerFind(p,e.parentId);if(i<0)return;
    }
}
CK_DLL_MFUN(raster_layers_effective_locked){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=layerIndex(p,i)?static_cast<t_CKINT>(layerEffectiveLocked(p,i)):-1;
}
CK_DLL_MFUN(raster_layers_world_position){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    if(!layerIndex(p,i)||!a||API->object->array_int_size(a)!=2)return;
    t_CKINT x=0,y=0;
    for(size_t n=0;n<p->layers.size();++n){
        const auto &e=p->layers[i];x+=e.x;y+=e.y;
        if(!e.parentId){API->object->array_int_set_idx(a,0,x);API->object->array_int_set_idx(a,1,y);RETURN->v_int=1;return;}
        i=layerFind(p,e.parentId);if(i<0)return;
    }
}
namespace {
struct LayerPlacement {size_t index;int64_t x,y;};
void collectLayerLeaves(const RasterLayerState &p,uint64_t parent,int64_t x,int64_t y,
                        std::vector<LayerPlacement> &out,bool visibleOnly){
    for(size_t i=0;i<p.layers.size();++i){
        const auto &e=p.layers[i];
        if(e.parentId!=parent||(visibleOnly&&!e.visible))continue;
        if(e.group)collectLayerLeaves(p,e.id,x+e.x,y+e.y,out,visibleOnly);
        else if(e.image.input.loaded())out.push_back({i,x+e.x,y+e.y});
    }
}
struct LayerBounds {int64_t x=0,y=0,w=0,h=0;};
bool layerBounds(const RasterLayerState &p,const std::vector<LayerPlacement> &leaves,LayerBounds &b){
    if(leaves.empty())return false;
    int64_t x0=leaves[0].x,y0=leaves[0].y,x1=x0,y1=y0;
    for(const auto &l:leaves){
        const auto &im=p.layers[l.index].image.input;
        x0=std::min(x0,l.x);y0=std::min(y0,l.y);
        x1=std::max(x1,l.x+static_cast<int64_t>(im.width));
        y1=std::max(y1,l.y+static_cast<int64_t>(im.height));
    }
    b={x0,y0,x1-x0,y1-y0};return true;
}
unsigned char layerByte(double v){return static_cast<unsigned char>(std::lround(std::clamp(v,0.0,255.0)));}
BlendRGB layerEffectColor(const RasterLayerEntry &entry, size_t pixel) {
    BlendRGB color{};
    const auto *raw=entry.image.input.rgba.data()+4*pixel;
    for(int channel=0;channel<3;++channel) color[channel]=raw[channel]/255.0;
    for(const auto &effect:entry.effects) {
        if(!effect.enabled) continue;
        const double mix=effect.opacity*(effect.mask.empty()?1.0:effect.mask[pixel]/255.0);
        BlendRGB adjusted{};
        for(int channel=0;channel<3;++channel)
            adjusted[channel]=std::clamp(color[channel]*effect.gain+effect.offset,0.0,1.0);
        const auto blended=blendColor(color,adjusted,effect.mode);
        for(int channel=0;channel<3;++channel)
            color[channel]=layerByte(255*(color[channel]+mix*(blended[channel]-color[channel])))/255.0;
    }
    return color;
}
bool renderLayerLeaves(const RasterLayerState &p,const std::vector<LayerPlacement> &leaves,
                       int64_t ox,int64_t oy,t_CKINT w,t_CKINT h,RasterImageState &out){
    if(!rasterDimensions(w,h))return false;
    RasterImageState next;next.input.width=w;next.input.height=h;
    next.input.rgba.resize(static_cast<size_t>(w)*h*4,0);
    for(const auto &l:leaves){
        const auto &entry=p.layers[l.index];const auto &im=entry.image;
        int64_t dx=l.x-ox,dy=l.y-oy;
        int64_t sx0=std::max<int64_t>(0,-dx),sy0=std::max<int64_t>(0,-dy);
        int64_t sx1=std::min<int64_t>(im.input.width,w-dx),sy1=std::min<int64_t>(im.input.height,h-dy);
        for(int64_t y=sy0;y<sy1;++y)for(int64_t x=sx0;x<sx1;++x){
            size_t i=(static_cast<size_t>(y)*im.input.width+x)*4;
            size_t j=(static_cast<size_t>(y+dy)*w+x+dx)*4;
            double a=layerByte(im.input.rgba[i+3]*im.controls[3])/255.0*entry.layerOpacity;
            if(entry.maskEnabled&&!entry.mask.empty())a*=entry.mask[i/4]/255.0;
            if(entry.blendMode==15)a=dissolveAlpha(a,x,y,static_cast<uint64_t>(entry.dissolveSeed));
            if(a==0)continue;
            auto src=layerEffectColor(entry,i/4);
            for(int c=0;c<3;++c)src[c]=layerByte(src[c]*255*im.controls[c]+255*im.controls[4])/255.0;
            blendPixel(next.input.rgba.data()+j,src,a,entry.blendMode==15?0:entry.blendMode);
        }
    }
    out=std::move(next);return true;
}
bool layerInSubtree(const RasterLayerState &p,size_t i,uint64_t root){
    uint64_t id=p.layers[i].id;
    for(size_t n=0;id&&n<p.layers.size();++n){
        if(id==root)return true;
        auto j=layerFind(&p,id);if(j<0)return false;
        id=p.layers[j].parentId;
    }
    return false;
}
}
namespace {
RasterLayerEntry *editableEffectLayer(RasterLayerState *state,t_CKINT index) {
    if(layerEffectiveLocked(state,index)||state->layers[index].group) return nullptr;
    return &state->layers[index];
}
bool effectIndex(const RasterLayerEntry *layer,t_CKINT index) {
    return layer && index>=0 && static_cast<size_t>(index)<layer->effects.size();
}
}

CK_DLL_MFUN(raster_layers_configure_effect) {
    RETURN->v_int=-1;
    try {
        auto *state=layerState(SELF,API);
        auto layerIndex=GET_NEXT_INT(ARGS), index=GET_NEXT_INT(ARGS);
        auto gain=GET_NEXT_FLOAT(ARGS), offset=GET_NEXT_FLOAT(ARGS), opacity=GET_NEXT_FLOAT(ARGS);
        auto mode=GET_NEXT_INT(ARGS);
        auto *layer=editableEffectLayer(state,layerIndex);
        if(!layer || !(gain>=0 && gain<=4 && offset>=-1 && offset<=1 && opacity>=0 && opacity<=1) ||
           mode<0 || mode>14) return;
        if(index==-1) {
            if(layer->effects.size()>=256) return;
            index=static_cast<t_CKINT>(layer->effects.size());
            layer->effects.emplace_back();
        }
        if(!effectIndex(layer,index)) return;
        auto &effect=layer->effects[index];
        effect.gain=gain;
        effect.offset=offset;
        effect.opacity=opacity;
        effect.mode=static_cast<int>(mode);
        RETURN->v_int=index;
    } catch(...) {}
}

CK_DLL_MFUN(raster_layers_enable_effect) {
    RETURN->v_int=0;
    auto layerIndex=GET_NEXT_INT(ARGS), index=GET_NEXT_INT(ARGS), enabled=GET_NEXT_INT(ARGS);
    auto *layer=editableEffectLayer(layerState(SELF,API),layerIndex);
    if(!effectIndex(layer,index)||!layerFlag(enabled)) return;
    layer->effects[index].enabled=enabled!=0;
    RETURN->v_int=1;
}

CK_DLL_MFUN(raster_layers_move_effect) {
    RETURN->v_int=0;
    auto layerIndex=GET_NEXT_INT(ARGS), from=GET_NEXT_INT(ARGS), to=GET_NEXT_INT(ARGS);
    auto *layer=editableEffectLayer(layerState(SELF,API),layerIndex);
    if(!effectIndex(layer,from)||!effectIndex(layer,to)) return;
    auto start=layer->effects.begin();
    if(from<to) std::rotate(start+from,start+from+1,start+to+1);
    if(from>to) std::rotate(start+to,start+from,start+from+1);
    RETURN->v_int=1;
}

CK_DLL_MFUN(raster_layers_remove_effect) {
    RETURN->v_int=0;
    auto layerIndex=GET_NEXT_INT(ARGS), index=GET_NEXT_INT(ARGS);
    auto *layer=editableEffectLayer(layerState(SELF,API),layerIndex);
    if(!effectIndex(layer,index)) return;
    layer->effects.erase(layer->effects.begin()+index);
    RETURN->v_int=1;
}

CK_DLL_MFUN(raster_layers_mask_effect) {
    RETURN->v_int=0;
    try {
        auto *state=layerState(SELF,API);
        auto layerIndex=GET_NEXT_INT(ARGS), index=GET_NEXT_INT(ARGS);
        auto values=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto *layer=editableEffectLayer(state,layerIndex);
        if(!effectIndex(layer,index)||!values) return;
        auto &mask=layer->effects[index].mask;
        const auto count=API->object->array_float_size(values);
        if(count==0) {
            mask.clear();
        } else {
            if(count!=layer->image.input.rgba.size()/4 || count>layerByteLimit-state->bytes()+mask.size()) return;
            std::vector<unsigned char> staged(count);
            for(size_t pixel=0;pixel<count;++pixel) {
                const auto value=API->object->array_float_get_idx(values,pixel);
                if(!(value>=0 && value<=1)) return;
                staged[pixel]=layerByte(255*value);
            }
            mask=std::move(staged);
        }
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(raster_layers_apply_effects) {
    RETURN->v_int=0;
    auto layerIndex=GET_NEXT_INT(ARGS), overwrite=GET_NEXT_INT(ARGS);
    auto *layer=editableEffectLayer(layerState(SELF,API),layerIndex);
    if(!layer||overwrite!=1) return;
    for(size_t pixel=0;pixel<layer->image.input.rgba.size()/4;++pixel) {
        const auto color=layerEffectColor(*layer,pixel);
        for(int channel=0;channel<3;++channel)
            layer->image.input.rgba[4*pixel+channel]=layerByte(color[channel]*255);
    }
    layer->effects.clear();
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_bounds){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto visible=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!layerFlag(visible)||!a||API->object->array_int_size(a)!=4)return;
        std::vector<LayerPlacement> leaves;collectLayerLeaves(*p,0,0,0,leaves,visible!=0);
        LayerBounds b;if(!layerBounds(*p,leaves,b))return;
        API->object->array_int_set_idx(a,0,b.x);API->object->array_int_set_idx(a,1,b.y);
        API->object->array_int_set_idx(a,2,b.w);API->object->array_int_set_idx(a,3,b.h);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_render){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto *obj=GET_NEXT_OBJECT(ARGS);
        auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto overwrite=GET_NEXT_INT(ARGS);auto *dst=obj?imageState(obj,API):nullptr;
        if(!p||!dst||!layerFlag(overwrite)||(!overwrite&&dst->input.loaded())||
           x< -8388608||x>8388608||y< -8388608||y>8388608)return;
        std::vector<LayerPlacement> leaves;collectLayerLeaves(*p,0,0,0,leaves,true);
        RETURN->v_int=renderLayerLeaves(*p,leaves,x,y,w,h,*dst);
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_render_fit){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto *obj=GET_NEXT_OBJECT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto overwrite=GET_NEXT_INT(ARGS);auto *dst=obj?imageState(obj,API):nullptr;
        if(!p||!dst||!layerFlag(overwrite)||(!overwrite&&dst->input.loaded())||
           !a||API->object->array_int_size(a)!=2)return;
        std::vector<LayerPlacement> leaves;collectLayerLeaves(*p,0,0,0,leaves,true);
        LayerBounds b;if(!layerBounds(*p,leaves,b)||!renderLayerLeaves(*p,leaves,b.x,b.y,b.w,b.h,*dst))return;
        API->object->array_int_set_idx(a,0,b.x);API->object->array_int_set_idx(a,1,b.y);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_merge_group){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),overwrite=GET_NEXT_INT(ARGS);
        if(!layerIndex(p,i)||!p->layers[i].group||overwrite!=1||layerEffectiveLocked(p,i))return;
        const auto id=p->layers[i].id;
        size_t removedBytes=0;
        for(size_t j=0;j<p->layers.size();++j)if(layerInSubtree(*p,j,id)){
            if(p->layers[j].locked)return;
            removedBytes+=p->layers[j].bytes();
        }
        std::vector<LayerPlacement> leaves;collectLayerLeaves(*p,id,0,0,leaves,true);
        for(const auto &l:leaves)if(p->layers[l.index].blendMode>0&&p->layers[l.index].blendMode<15)return;
        LayerBounds b;if(!layerBounds(*p,leaves,b)||!rasterDimensions(b.w,b.h))return;
        auto nx=p->layers[i].x+b.x,ny=p->layers[i].y+b.y;
        if(!layerPosition(nx)||!layerPosition(ny)||static_cast<size_t>(b.w*b.h*4)>layerByteLimit-p->bytes()+removedBytes)return;
        RasterImageState merged;if(!renderLayerLeaves(*p,leaves,b.x,b.y,b.w,b.h,merged))return;
        std::vector<RasterLayerEntry> next;next.reserve(p->layers.size());
        for(size_t j=0;j<p->layers.size();++j){
            if(j==static_cast<size_t>(i)){
                RasterLayerEntry e=p->layers[j];e.group=false;e.x=nx;e.y=ny;e.image=std::move(merged);
                next.push_back(std::move(e));
            }else if(!layerInSubtree(*p,j,id))next.push_back(p->layers[j]);
        }
        p->layers.swap(next);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_flatten){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto overwrite=GET_NEXT_INT(ARGS);
        if(!p||overwrite!=1||p->nextId==std::numeric_limits<uint64_t>::max())return;
        for(const auto &e:p->layers)if(e.locked)return;
        std::vector<LayerPlacement> leaves;collectLayerLeaves(*p,0,0,0,leaves,true);
        LayerBounds b;if(!layerBounds(*p,leaves,b)||!layerPosition(b.x)||!layerPosition(b.y))return;
        RasterLayerEntry e;if(!renderLayerLeaves(*p,leaves,b.x,b.y,b.w,b.h,e.image))return;
        e.id=p->nextId;e.name="Flattened";e.x=b.x;e.y=b.y;
        std::vector<RasterLayerEntry> next;next.push_back(std::move(e));
        p->layers.swap(next);++p->nextId;RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_duplicate_group){
    RETURN->v_int=-1;
    try{
        auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
        if(!layerIndex(p,i)||!p->layers[i].group||layerAncestorLocked(p,i))return;
        const uint64_t root=p->layers[i].id;
        std::vector<size_t> indices;size_t bytes=0;
        for(size_t j=0;j<p->layers.size();++j)if(layerInSubtree(*p,j,root)){
            indices.push_back(j);bytes+=p->layers[j].bytes();
        }
        if(indices.size()>layerCountLimit-p->layers.size()||bytes>layerByteLimit-p->bytes()||
           indices.size()>std::numeric_limits<uint64_t>::max()-p->nextId)return;
        std::vector<RasterLayerEntry> copies;copies.reserve(indices.size());
        t_CKINT rootIndex=-1;
        for(size_t k=0;k<indices.size();++k){
            auto e=p->layers[indices[k]];
            if(e.id==root)rootIndex=static_cast<t_CKINT>(p->layers.size()+k);
            else {
                auto parent=layerFind(p,e.parentId);
                auto it=std::find(indices.begin(),indices.end(),static_cast<size_t>(parent));
                if(parent<0||it==indices.end())return;
                e.parentId=p->nextId+static_cast<uint64_t>(it-indices.begin());
            }
            e.id=p->nextId+k;copies.push_back(std::move(e));
        }
        p->layers.reserve(p->layers.size()+copies.size());
        for(auto &e:copies)p->layers.push_back(std::move(e));
        p->nextId+=copies.size();RETURN->v_int=rootIndex;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_merge_visible){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto overwrite=GET_NEXT_INT(ARGS);
        if(!p||overwrite!=1||p->nextId==std::numeric_limits<uint64_t>::max())return;
        std::vector<LayerPlacement> leaves;collectLayerLeaves(*p,0,0,0,leaves,true);
        LayerBounds b;
        if(!layerBounds(*p,leaves,b)||!rasterDimensions(b.w,b.h)||
           !layerPosition(b.x)||!layerPosition(b.y))return;
        std::vector<bool> remove(p->layers.size(),false);
        size_t removedBytes=0;
        for(const auto &l:leaves){
            if(layerEffectiveLocked(p,static_cast<t_CKINT>(l.index)))return;
            remove[l.index]=true;removedBytes+=p->layers[l.index].bytes();
        }
        if(p->layers.size()-leaves.size()+1>layerCountLimit||
           static_cast<size_t>(b.w*b.h*4)>layerByteLimit-p->bytes()+removedBytes)return;
        RasterLayerEntry merged;
        if(!renderLayerLeaves(*p,leaves,b.x,b.y,b.w,b.h,merged.image))return;
        merged.id=p->nextId;merged.name="Merged visible";merged.x=b.x;merged.y=b.y;
        std::vector<RasterLayerEntry> next;next.reserve(p->layers.size()-leaves.size()+1);
        for(size_t j=0;j<p->layers.size();++j)if(!remove[j])next.push_back(p->layers[j]);
        next.push_back(std::move(merged));
        p->layers.swap(next);++p->nextId;RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_blend_mode){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=layerIndex(p,i)&&!p->layers[i].group?p->layers[i].blendMode:-1;
}
CK_DLL_MFUN(raster_layers_set_blend_mode){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),mode=GET_NEXT_INT(ARGS);
    if(layerEffectiveLocked(p,i)||p->layers[i].group||mode<0||mode>15)return;
    p->layers[i].blendMode=static_cast<int>(mode);RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_opacity){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_float=layerIndex(p,i)&&!p->layers[i].group?p->layers[i].layerOpacity:-1.0;
}
CK_DLL_MFUN(raster_layers_set_opacity){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);auto v=GET_NEXT_FLOAT(ARGS);
    if(layerEffectiveLocked(p,i)||p->layers[i].group||!std::isfinite(v)||v<0||v>1)return;
    p->layers[i].layerOpacity=v;RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_seed){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=layerIndex(p,i)&&!p->layers[i].group?p->layers[i].dissolveSeed:0;
}
CK_DLL_MFUN(raster_layers_set_seed){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS);
    if(layerEffectiveLocked(p,i)||p->layers[i].group)return;
    p->layers[i].dissolveSeed=seed;RETURN->v_int=1;
}
namespace {
bool maskLeaf(const RasterLayerState *p,t_CKINT i){
    return layerIndex(p,i)&&!p->layers[i].group&&p->layers[i].image.input.loaded();
}
bool maskWritable(const RasterLayerState *p,t_CKINT i){
    return maskLeaf(p,i)&&!layerEffectiveLocked(p,i);
}
bool maskCapacity(const RasterLayerState *p,t_CKINT i,size_t n,t_CKINT overwrite){
    return maskWritable(p,i)&&layerFlag(overwrite)&&(overwrite||p->layers[i].mask.empty())&&
        n<=layerByteLimit-p->bytes()+p->layers[i].mask.size();
}
}
CK_DLL_MFUN(raster_layers_mask_create){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);auto value=GET_NEXT_FLOAT(ARGS);auto overwrite=GET_NEXT_INT(ARGS);
        if(!maskWritable(p,i)||!std::isfinite(value)||value<0||value>1)return;
        size_t n=p->layers[i].image.input.rgba.size()/4;
        if(!maskCapacity(p,i,n,overwrite))return;
        std::vector<unsigned char> next(n,layerByte(value*255));
        p->layers[i].mask.swap(next);p->layers[i].maskEnabled=true;RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_mask_import){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));auto overwrite=GET_NEXT_INT(ARGS);
        if(!maskWritable(p,i)||!a)return;
        size_t n=p->layers[i].image.input.rgba.size()/4;
        if(API->object->array_float_size(a)!=static_cast<t_CKINT>(n)||!maskCapacity(p,i,n,overwrite))return;
        std::vector<unsigned char> next(n);
        for(size_t j=0;j<n;++j){
            double v=API->object->array_float_get_idx(a,j);if(!std::isfinite(v)||v<0||v>1)return;
            next[j]=layerByte(v*255);
        }
        p->layers[i].mask.swap(next);p->layers[i].maskEnabled=true;RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_mask_export){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    if(!maskLeaf(p,i)||!a||p->layers[i].mask.empty()||
       API->object->array_float_size(a)!=static_cast<t_CKINT>(p->layers[i].mask.size()))return;
    for(size_t j=0;j<p->layers[i].mask.size();++j)API->object->array_float_set_idx(a,j,p->layers[i].mask[j]/255.0);
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_mask_from_alpha){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),overwrite=GET_NEXT_INT(ARGS);
        if(!maskWritable(p,i))return;
        const auto &im=p->layers[i].image.input;size_t n=im.rgba.size()/4;
        if(!maskCapacity(p,i,n,overwrite))return;
        std::vector<unsigned char> next(n);
        for(size_t j=0;j<n;++j)next[j]=im.rgba[4*j+3];
        p->layers[i].mask.swap(next);p->layers[i].maskEnabled=true;RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_mask_copy){
    RETURN->v_int=0;
    try{
        auto *p=layerState(SELF,API);auto src=GET_NEXT_INT(ARGS),dst=GET_NEXT_INT(ARGS),overwrite=GET_NEXT_INT(ARGS);
        if(!maskLeaf(p,src)||!maskWritable(p,dst)||src==dst||p->layers[src].mask.empty())return;
        const auto &a=p->layers[src];auto &b=p->layers[dst];
        if(a.image.input.width!=b.image.input.width||a.image.input.height!=b.image.input.height||
           !maskCapacity(p,dst,a.mask.size(),overwrite))return;
        auto next=a.mask;b.mask.swap(next);b.maskEnabled=a.maskEnabled;RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_layers_mask_invert){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    if(!maskWritable(p,i)||p->layers[i].mask.empty())return;
    for(auto &v:p->layers[i].mask)v=255-v;
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_mask_remove){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    if(!maskWritable(p,i)||p->layers[i].mask.empty())return;
    std::vector<unsigned char>().swap(p->layers[i].mask);p->layers[i].maskEnabled=true;RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_mask_enabled){
    auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=maskLeaf(p,i)&&!p->layers[i].mask.empty()?static_cast<t_CKINT>(p->layers[i].maskEnabled):-1;
}
CK_DLL_MFUN(raster_layers_mask_set_enabled){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),v=GET_NEXT_INT(ARGS);
    if(!maskWritable(p,i)||p->layers[i].mask.empty()||!layerFlag(v))return;
    p->layers[i].maskEnabled=v;RETURN->v_int=1;
}
CK_DLL_MFUN(raster_layers_mask_apply){
    RETURN->v_int=0;auto *p=layerState(SELF,API);auto i=GET_NEXT_INT(ARGS),overwrite=GET_NEXT_INT(ARGS);
    if(!maskWritable(p,i)||p->layers[i].mask.empty()||!p->layers[i].maskEnabled||overwrite!=1)return;
    auto &e=p->layers[i];
    for(size_t j=0;j<e.mask.size();++j)e.image.input.rgba[j*4+3]=layerByte(e.image.input.rgba[j*4+3]*e.mask[j]/255.0);
    std::vector<unsigned char>().swap(e.mask);e.maskEnabled=true;RETURN->v_int=1;
}
namespace {
bool selectionArray(Chuck_DL_Api::ArrayFloat a,t_CKINT w,t_CKINT h,CK_DL_API API){
    return a&&rasterDimensions(w,h)&&API->object->array_float_size(a)==w*h;
}
bool readSelection(Chuck_DL_Api::ArrayFloat a,size_t n,std::vector<double> &v,CK_DL_API API){
    v.resize(n);
    for(size_t i=0;i<n;++i){
        double x=API->object->array_float_get_idx(a,i);
        if(!std::isfinite(x)||x<0||x>1)return false;
        v[i]=x;
    }
    return true;
}
void writeSelection(Chuck_DL_Api::ArrayFloat a,const std::vector<double> &v,CK_DL_API API){
    for(size_t i=0;i<v.size();++i)API->object->array_float_set_idx(a,i,v[i]);
}
}
CK_DLL_SFUN(raster_selection_shape){
    RETURN->v_int=0;
    auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
    auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS),rw=GET_NEXT_FLOAT(ARGS),rh=GET_NEXT_FLOAT(ARGS);
    auto ellipse=GET_NEXT_INT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    if(!selectionArray(a,w,h,API)||!std::isfinite(x)||!std::isfinite(y)||!std::isfinite(rw)||!std::isfinite(rh)||
       rw<=0||rh<=0||!std::isfinite(x+rw)||!std::isfinite(y+rh)||(ellipse!=0&&ellipse!=1))return;
    for(t_CKINT j=0;j<h;++j)for(t_CKINT i=0;i<w;++i){
        double u=(i+0.5-x)/rw,v=(j+0.5-y)/rh;
        bool inside=ellipse?((2*u-1)*(2*u-1)+(2*v-1)*(2*v-1)<=1):(u>=0&&u<1&&v>=0&&v<1);
        API->object->array_float_set_idx(a,j*w+i,inside?1.0:0.0);
    }
    RETURN->v_int=1;
}
CK_DLL_SFUN(raster_selection_polygon){
    RETURN->v_int=0;
    try{
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto points=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!selectionArray(a,w,h,API)||!points)return;
        auto n=API->object->array_float_size(points);
        if(n<6||n>2048||n%2||static_cast<uint64_t>(w)*h*(n/2)>134217728ULL)return;
        std::vector<double> p(n);
        for(t_CKINT i=0;i<n;++i){p[i]=API->object->array_float_get_idx(points,i);if(!std::isfinite(p[i])||std::abs(p[i])>1000000)return;}
        for(t_CKINT y=0;y<h;++y)for(t_CKINT x=0;x<w;++x){
            bool inside=false;double px=x+0.5,py=y+0.5;
            for(t_CKINT i=0,j=n-2;i<n;j=i,i+=2){
                if((p[i+1]>py)!=(p[j+1]>py)&&px<(p[j]-p[i])*(py-p[i+1])/(p[j+1]-p[i+1])+p[i])inside=!inside;
            }
            API->object->array_float_set_idx(a,y*w+x,inside?1.0:0.0);
        }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(raster_selection_fill){
    RETURN->v_int=0;auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);auto v=GET_NEXT_FLOAT(ARGS);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    if(!selectionArray(a,w,h,API)||!std::isfinite(v)||v<0||v>1)return;
    for(t_CKINT i=0;i<w*h;++i)API->object->array_float_set_idx(a,i,v);
    RETURN->v_int=1;
}
CK_DLL_SFUN(raster_selection_boolean){
    RETURN->v_int=0;
    try{
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto b=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto mode=GET_NEXT_INT(ARGS);
        if(!selectionArray(a,w,h,API)||!selectionArray(out,w,h,API)||mode<0||mode>4||
           (mode!=4&&!selectionArray(b,w,h,API)))return;
        std::vector<double> av,bv;size_t n=static_cast<size_t>(w)*h;
        if(!readSelection(a,n,av,API)||(mode!=4&&!readSelection(b,n,bv,API)))return;
        for(size_t i=0;i<n;++i){
            double x=av[i],y=mode==4?0:bv[i];
            av[i]=mode==0?std::max(x,y):mode==1?std::min(x,y):mode==2?std::max(0.0,x-y):mode==3?std::abs(x-y):1-x;
        }
        writeSelection(out,av,API);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_select_color){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto r=GET_NEXT_INT(ARGS),g=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS),a=GET_NEXT_INT(ARGS),tol=GET_NEXT_INT(ARGS);
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!selectionArray(out,p->input.width,p->input.height,API)||tol<0||tol>255)return;
        t_CKINT c[4]={r,g,b,a};for(auto v:c)if(v<0||v>255)return;
        for(size_t i=0;i<p->input.rgba.size()/4;++i){
            bool match=true;for(int k=0;k<4;++k)if(std::abs(static_cast<int>(p->input.rgba[i*4+k])-static_cast<int>(c[k]))>tol)match=false;
            API->object->array_float_set_idx(out,i,match?1.0:0.0);
        }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_select_contiguous){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),tol=GET_NEXT_INT(ARGS),diagonal=GET_NEXT_INT(ARGS);
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!rasterPosition(p,x,y)||tol<0||tol>255||(diagonal!=0&&diagonal!=1)||
           !selectionArray(out,p->input.width,p->input.height,API))return;
        size_t w=p->input.width,h=p->input.height,n=w*h,seed=static_cast<size_t>(y)*w+x;
        std::vector<unsigned char> seen(n,0);std::vector<size_t> queue;queue.push_back(seed);seen[seed]=1;
        for(size_t k=0;k<queue.size();++k){
            auto i=queue[k];int64_t px=i%w,py=i/w;
            for(int dy=-1;dy<=1;++dy)for(int dx=-1;dx<=1;++dx){
                if((!dx&&!dy)||(!diagonal&&dx&&dy))continue;
                int64_t nx=px+dx,ny=py+dy;
                if(nx<0||ny<0||nx>=static_cast<int64_t>(w)||ny>=static_cast<int64_t>(h))continue;
                size_t j=static_cast<size_t>(ny)*w+nx;if(seen[j])continue;
                bool match=true;for(int c=0;c<4;++c)if(std::abs(static_cast<int>(p->input.rgba[j*4+c])-static_cast<int>(p->input.rgba[seed*4+c]))>tol)match=false;
                seen[j]=match?1:2;if(match)queue.push_back(j);
            }
        }
        for(size_t i=0;i<n;++i)API->object->array_float_set_idx(out,i,seen[i]==1?1.0:0.0);
        RETURN->v_int=1;
    }catch(...){}
}
namespace {
// Separable square-window morphology and box feather; outside canvas is zero.
void selectionWindow(const std::vector<double> &in,std::vector<double> &out,size_t w,size_t h,int radius,int mode,bool vertical){
    size_t lines=vertical?w:h,length=vertical?h:w;
    auto index=[&](size_t line,size_t pos){return vertical?pos*w+line:line*w+pos;};
    if(mode==2){
        for(size_t line=0;line<lines;++line){
            double sum=0;
            for(int j=0;j<=radius&&static_cast<size_t>(j)<length;++j)sum+=in[index(line,j)];
            for(size_t pos=0;pos<length;++pos){
                out[index(line,pos)]=std::clamp(sum/(2*radius+1),0.0,1.0);
                if(pos>=static_cast<size_t>(radius))sum-=in[index(line,pos-radius)];
                if(pos+radius+1<length)sum+=in[index(line,pos+radius+1)];
            }
        }
    }else{
        // Monotone queue of in-range positions. Zero padding only affects erosion.
        std::vector<size_t> queue(length);
        for(size_t line=0;line<lines;++line){
            size_t head=0,tail=0,next=0;
            for(size_t pos=0;pos<length;++pos){
                size_t lo=pos>=static_cast<size_t>(radius)?pos-radius:0;
                size_t hi=std::min(length-1,pos+static_cast<size_t>(radius));
                while(head<tail&&queue[head]<lo)++head;
                while(next<=hi){
                    double value=in[index(line,next)];
                    while(head<tail&&(mode==0?in[index(line,queue[tail-1])]<=value:in[index(line,queue[tail-1])]>=value))--tail;
                    queue[tail++]=next++;
                }
                out[index(line,pos)]=(mode==1&&(pos<static_cast<size_t>(radius)||pos+radius>=length))?0:in[index(line,queue[head])];
            }
        }
    }
}
}
CK_DLL_SFUN(raster_selection_filter){
    RETURN->v_int=0;
    try{
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto radius=GET_NEXT_INT(ARGS),mode=GET_NEXT_INT(ARGS);
        if(!selectionArray(a,w,h,API)||!selectionArray(out,w,h,API)||radius<0||radius>8192||mode<0||mode>3)return;
        size_t n=static_cast<size_t>(w)*h;
        std::vector<double> av,tmp(n),result(n);
        if(!readSelection(a,n,av,API))return;
        int filter=mode==3?1:static_cast<int>(mode);
        selectionWindow(av,tmp,w,h,static_cast<int>(radius),filter,false);
        selectionWindow(tmp,result,w,h,static_cast<int>(radius),filter,true);
        if(mode==3)for(size_t i=0;i<n;++i)result[i]=std::max(0.0,av[i]-result[i]);
        writeSelection(out,result,API);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(raster_selection_copy){
    RETURN->v_int=0;
    try{
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!selectionArray(a,w,h,API)||!selectionArray(out,w,h,API))return;
        std::vector<double> v;if(!readSelection(a,static_cast<size_t>(w)*h,v,API))return;
        writeSelection(out,v,API);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(raster_selection_to_bytes){
    RETURN->v_int=0;
    auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
    auto src=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto dst=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    if(!selectionArray(src,w,h,API)||!dst||API->object->array_int_size(dst)!=w*h)return;
    for(t_CKINT i=0;i<w*h;++i){
        double v=API->object->array_float_get_idx(src,i);
        if(!std::isfinite(v)||v<0||v>1)return;
    }
    for(t_CKINT i=0;i<w*h;++i)
        API->object->array_int_set_idx(dst,i,static_cast<t_CKINT>(std::lround(API->object->array_float_get_idx(src,i)*255)));
    RETURN->v_int=1;
}
CK_DLL_SFUN(raster_selection_from_bytes){
    RETURN->v_int=0;
    auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
    auto src=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    auto dst=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    if(!selectionArray(dst,w,h,API)||!src||API->object->array_int_size(src)!=w*h)return;
    for(t_CKINT i=0;i<w*h;++i){
        auto v=API->object->array_int_get_idx(src,i);if(v<0||v>255)return;
    }
    for(t_CKINT i=0;i<w*h;++i)
        API->object->array_float_set_idx(dst,i,API->object->array_int_get_idx(src,i)/255.0);
    RETURN->v_int=1;
}
CK_DLL_MFUN(raster_image_paint_selection){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto r=GET_NEXT_INT(ARGS),g=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
        auto opacity=GET_NEXT_FLOAT(ARGS);auto mode=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           r<0||r>255||g<0||g>255||b<0||b>255||!std::isfinite(opacity)||opacity<0||opacity>1||
           mode<0||mode>14)return;
        std::vector<double> coverage;
        if(!readSelection(mask,p->input.width*p->input.height,coverage,API))return;
        BlendRGB color{{r/255.0,g/255.0,b/255.0}};
        for(size_t i=0;i<coverage.size();++i)
            blendPixel(p->input.rgba.data()+4*i,color,coverage[i]*opacity,static_cast<int>(mode));
        RETURN->v_int=1;
    }catch(...){}
}

 // Brush centers are pixel-center coordinates; angle is in radians.
namespace {
void paintBrushStamp(RasterPixels &dstImage,const RasterPixels &tip,double cx,double cy,
                     double sx,double sy,double angle,double opacity,double hardness,
                     double red,double green,double blue,int mode,int filter,double radius){
    double ca=std::cos(angle),sa=std::sin(angle);
    int x0=std::max(0,int(std::floor(cx-radius))),y0=std::max(0,int(std::floor(cy-radius)));
    int x1=std::min(int(dstImage.width)-1,int(std::ceil(cx+radius))),y1=std::min(int(dstImage.height)-1,int(std::ceil(cy+radius)));
    for(int y=y0;y<=y1;++y)for(int x=x0;x<=x1;++x){
        double dx=x-cx,dy=y-cy;
        double u=(ca*dx+sa*dy)/sx,v=(-sa*dx+ca*dy)/sy;
        auto q=warpSample(tip,u+(tip.width-1)/2.0,v+(tip.height-1)/2.0,filter,0);
        double alpha=q[3]/255.0*opacity;
        if(hardness<1){
            double r=std::hypot(2*u/tip.width,2*v/tip.height);
            alpha*=std::clamp((1-r)/(1-hardness),0.0,1.0);
        }
        if(alpha==0)continue;
        auto *dst=dstImage.rgba.data()+4*(size_t(y)*dstImage.width+x);
        if(mode==15)dst[3]=static_cast<unsigned char>(std::lround(dst[3]*(1-alpha)));
        else blendPixel(dst,BlendRGB{{q[0]/255.0*red,q[1]/255.0*green,q[2]/255.0*blue}},alpha,mode);
    }
}
uint64_t brushRandom(uint64_t &state){
    uint64_t z=(state+=UINT64_C(0x9e3779b97f4a7c15));
    z=(z^(z>>30))*UINT64_C(0xbf58476d1ce4e5b9);
    z=(z^(z>>27))*UINT64_C(0x94d049bb133111eb);
    return z^(z>>31);
}
double brushSignedRandom(uint64_t &state){
    return 2.0*double(brushRandom(state)>>11)/9007199254740992.0-1.0;
}
}

CK_DLL_MFUN(raster_image_brush_stroke){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto *obj=GET_NEXT_OBJECT(ARGS);
        auto points=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double scale=GET_NEXT_FLOAT(ARGS),angle=GET_NEXT_FLOAT(ARGS),opacity=GET_NEXT_FLOAT(ARGS),spacing=GET_NEXT_FLOAT(ARGS);
        auto mode=GET_NEXT_INT(ARGS),filter=GET_NEXT_INT(ARGS);
        auto *brush=obj?imageState(obj,API):nullptr;
        if(!p||!p->input.loaded()||!brush||!brush->input.loaded()||!points||
           !std::isfinite(scale)||scale<0.01||scale>64||!std::isfinite(angle)||
           !std::isfinite(opacity)||opacity<0||opacity>1||!std::isfinite(spacing)||spacing<0.25||spacing>8192||
           mode<0||mode>15||filter<0||filter>1)return;
        auto n=API->object->array_float_size(points);
        if(n<2||n>8192||n%2)return;
        std::vector<std::array<double,2>> path;
        for(t_CKINT i=0;i<n;i+=2){
            double x=API->object->array_float_get_idx(points,i),y=API->object->array_float_get_idx(points,i+1);
            if(!std::isfinite(x)||!std::isfinite(y)||std::abs(x)>16384||std::abs(y)>16384)return;
            path.push_back({x,y});
        }
        double radius=scale*std::hypot(double(brush->input.width)+1,double(brush->input.height)+1)/2;
        if(radius>8192)return;
        std::vector<std::array<double,2>> stamps{path.front()};
        double carry=spacing;
        for(size_t i=1;i<path.size();++i){
            auto a=path[i-1],b=path[i];double dx=b[0]-a[0],dy=b[1]-a[1],len=std::hypot(dx,dy);
            if(len==0)continue;
            while(carry<=len){
                if(stamps.size()>=16384)return;
                stamps.push_back({a[0]+dx*(carry/len),a[1]+dy*(carry/len)});
                carry+=spacing;
            }
            carry-=len;
        }
        if(std::hypot(stamps.back()[0]-path.back()[0],stamps.back()[1]-path.back()[1])>1e-9){
            if(stamps.size()>=16384)return;
            stamps.push_back(path.back());
        }
        if(stamps.size()*std::pow(2*radius+3,2)>100000000.0)return;
        RasterPixels tip=brush->input; // snapshot also makes self-aliasing safe
        for(auto center:stamps)
            paintBrushStamp(p->input,tip,center[0],center[1],scale,scale,angle,opacity,1,1,1,1,int(mode),int(filter),radius);
        RETURN->v_int=1;
    }catch(...){}
}


// Each record: x,y,scaleX,scaleY,angle,opacity,hardness,force,flow,red,green,blue,scatter.
CK_DLL_MFUN(raster_image_brush_dynamics){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto *obj=GET_NEXT_OBJECT(ARGS);
        auto arr=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto seed=GET_NEXT_INT(ARGS),mode=GET_NEXT_INT(ARGS),filter=GET_NEXT_INT(ARGS);
        auto *brush=obj?imageState(obj,API):nullptr;
        if(!p||!p->input.loaded()||!brush||!brush->input.loaded()||!arr||mode<0||mode>15||filter<0||filter>1)return;
        auto n=API->object->array_float_size(arr);
        if(n<13||n%13||n>13*16384)return;
        struct Stamp{std::array<double,13> v;double radius;};
        std::vector<Stamp> stamps;
        stamps.reserve(n/13);
        double work=0;
        uint64_t randomState=static_cast<uint64_t>(seed);
        for(t_CKINT i=0;i<n;i+=13){
            Stamp s{};
            for(int j=0;j<13;++j){
                s.v[j]=API->object->array_float_get_idx(arr,i+j);
                if(!std::isfinite(s.v[j]))return;
            }
            auto &v=s.v;
            if(std::abs(v[0])>16384||std::abs(v[1])>16384||v[2]<0.01||v[2]>64||v[3]<0.01||v[3]>64||
               v[12]<0||v[12]>8192)return;
            for(int j=5;j<12;++j)if(v[j]<0||v[j]>1)return;
            s.radius=std::hypot(v[2]*(brush->input.width+1),v[3]*(brush->input.height+1))/2;
            if(s.radius>8192)return;
            work+=std::pow(2*s.radius+3,2);
            if(work>100000000.0)return;
            v[0]+=v[12]*brushSignedRandom(randomState);
            v[1]+=v[12]*brushSignedRandom(randomState);
            stamps.push_back(s);
        }
        RasterPixels tip=brush->input;
        for(const auto &s:stamps){
            const auto &v=s.v;
            paintBrushStamp(p->input,tip,v[0],v[1],v[2],v[3],v[4],v[5]*v[7]*v[8],v[6],v[9],v[10],v[11],int(mode),int(filter),s.radius);
        }
        RETURN->v_int=1;
    }catch(...){}
}


// Drag a sampled color reservoir along explicitly spaced brush centers.
// Sampling is from the evolving destination before each stamp.
CK_DLL_MFUN(raster_image_smudge){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto points=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double radius=GET_NEXT_FLOAT(ARGS),strength=GET_NEXT_FLOAT(ARGS),pickup=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!points||!std::isfinite(radius)||radius<0.5||radius>256||
           !std::isfinite(strength)||strength<0||strength>1||!std::isfinite(pickup)||pickup<0||pickup>1)return;
        auto n=API->object->array_float_size(points);
        if(n<2||n%2||n>32768||double(n/2)*std::pow(2*radius+3,2)>100000000)return;
        std::vector<std::array<double,2>> centers;
        for(t_CKINT i=0;i<n;i+=2){
            double x=API->object->array_float_get_idx(points,i),y=API->object->array_float_get_idx(points,i+1);
            if(!std::isfinite(x)||!std::isfinite(y)||x<0||y<0||x>p->input.width-1||y>p->input.height-1)return;
            centers.push_back({x,y});
        }
        auto initial=warpSample(p->input,centers[0][0],centers[0][1],1,1);
        std::array<double,4> reservoir{};
        reservoir[3]=initial[3]/255.0;
        for(int k=0;k<3;k++)reservoir[k]=initial[k]/255.0*reservoir[3];
        for(size_t i=1;i<centers.size();++i){
            double cx=centers[i][0],cy=centers[i][1];
            auto sample=warpSample(p->input,cx,cy,1,1);
            int x0=std::max(0,int(std::floor(cx-radius))),y0=std::max(0,int(std::floor(cy-radius)));
            int x1=std::min(int(p->input.width)-1,int(std::ceil(cx+radius))),y1=std::min(int(p->input.height)-1,int(std::ceil(cy+radius)));
            for(int y=y0;y<=y1;y++)for(int x=x0;x<=x1;x++){
                double w=strength*std::clamp(1-std::hypot(x-cx,y-cy)/radius,0.0,1.0);
                if(w==0)continue;
                auto *d=p->input.rgba.data()+4*(size_t(y)*p->input.width+x);
                double oldA=d[3]/255.0,newA=oldA*(1-w)+reservoir[3]*w;
                for(int k=0;k<3;k++){
                    double v=d[k]/255.0*oldA*(1-w)+reservoir[k]*w;
                    d[k]=newA>0?static_cast<unsigned char>(std::lround(std::clamp(v/newA,0.0,1.0)*255)):0;
                }
                d[3]=static_cast<unsigned char>(std::lround(std::clamp(newA,0.0,1.0)*255));
            }
            double a=sample[3]/255.0;
            for(int k=0;k<3;k++)reservoir[k]=reservoir[k]*(1-pickup)+sample[k]/255.0*a*pickup;
            reservoir[3]=reservoir[3]*(1-pickup)+a*pickup;
        }
        RETURN->v_int=1;
    }catch(...){}
}
// Generate an antialiased elliptical ink tip; reusable with brushDynamics.
CK_DLL_MFUN(raster_image_ink_tip){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),red=GET_NEXT_INT(ARGS),green=GET_NEXT_INT(ARGS),blue=GET_NEXT_INT(ARGS);
        auto overwrite=GET_NEXT_INT(ARGS);
        if(!p||!rasterDimensions(w,h)||w>1024||h>1024||red<0||red>255||green<0||green>255||blue<0||blue>255||
           (overwrite!=0&&overwrite!=1)||(!overwrite&&p->input.loaded()))return;
        RasterPixels tip;tip.width=w;tip.height=h;tip.rgba.resize(size_t(w)*h*4);
        for(int y=0;y<h;y++)for(int x=0;x<w;x++){
            int hits=0;
            for(int j=0;j<4;j++)for(int i=0;i<4;i++){
                double u=2*(x+(i+0.5)/4)/w-1,v=2*(y+(j+0.5)/4)/h-1;
                if(u*u+v*v<=1)hits++;
            }
            size_t k=4*(size_t(y)*w+x);
            tip.rgba[k]=red;tip.rgba[k+1]=green;tip.rgba[k+2]=blue;
            tip.rgba[k+3]=static_cast<unsigned char>(std::lround(hits*255.0/16));
        }
        p->input=std::move(tip);p->reset();RETURN->v_int=1;
    }catch(...){}
}


 // Periodic sampling extends the existing warp sampler with a wrap border.
CK_DLL_MFUN(raster_image_pattern_fill){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto *obj=GET_NEXT_OBJECT(ARGS);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto matrix=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double opacity=GET_NEXT_FLOAT(ARGS);
        auto mode=GET_NEXT_INT(ARGS),filter=GET_NEXT_INT(ARGS);
        auto *tile=obj?imageState(obj,API):nullptr;
        if(!p||!p->input.loaded()||!tile||!tile->input.loaded()||
           !selectionArray(mask,p->input.width,p->input.height,API)||!matrix||
           API->object->array_float_size(matrix)!=6||
           !std::isfinite(opacity)||opacity<0||opacity>1||mode<0||mode>14||filter<0||filter>1)return;
        double m[6];
        for(int i=0;i<6;i++){
            m[i]=API->object->array_float_get_idx(matrix,i);
            if(!std::isfinite(m[i])||std::abs(m[i])>1000000)return;
        }
        if(std::abs(m[0]*m[4]-m[1]*m[3])<1e-12)return;
        std::vector<double> coverage;
        if(!readSelection(mask,p->input.width*p->input.height,coverage,API))return;
        RasterPixels source=tile->input;
        for(size_t y=0;y<p->input.height;++y)for(size_t x=0;x<p->input.width;++x){
            size_t i=y*p->input.width+x;
            if(coverage[i]==0)continue;
            auto q=warpSample(source,m[0]*x+m[1]*y+m[2],m[3]*x+m[4]*y+m[5],int(filter),2);
            blendPixel(p->input.rgba.data()+4*i,BlendRGB{{q[0]/255.0,q[1]/255.0,q[2]/255.0}},q[3]/255.0*opacity*coverage[i],int(mode));
        }
        RETURN->v_int=1;
    }catch(...){}
}


CK_DLL_MFUN(raster_image_gradient_fill){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto stops=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto field=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),repeat=GET_NEXT_INT(ARGS),reverse=GET_NEXT_INT(ARGS),interpolation=GET_NEXT_INT(ARGS);
        double opacity=GET_NEXT_FLOAT(ARGS);auto mode=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||!stops||!field||
           kind<0||kind>7||repeat<0||repeat>2||(reverse!=0&&reverse!=1)||interpolation<0||interpolation>2||
           !std::isfinite(opacity)||opacity<0||opacity>1||mode<0||mode>14)return;
        auto n=API->object->array_float_size(stops);
        if(n<10||n>1280||n%5)return;
        std::vector<std::array<double,5>> colors;
        for(t_CKINT i=0;i<n;i+=5){
            std::array<double,5> s{};
            for(int k=0;k<5;k++){s[k]=API->object->array_float_get_idx(stops,i+k);if(!std::isfinite(s[k])||s[k]<0||s[k]>1)return;}
            if(!colors.empty()&&s[0]<=colors.back()[0])return;
            colors.push_back(s);
        }
        if(colors.front()[0]!=0||colors.back()[0]!=1)return;
        std::vector<double> coverage;
        size_t count=p->input.width*p->input.height;
        if(!readSelection(mask,count,coverage,API))return;
        double m[6]={};
        std::vector<double> custom;
        if(kind==7){
            if(API->object->array_float_size(field)!=count)return;
            custom.resize(count);
            for(size_t i=0;i<count;i++){
                custom[i]=API->object->array_float_get_idx(field,i);
                if(!std::isfinite(custom[i])||std::abs(custom[i])>1000000)return;
            }
        }else{
            if(API->object->array_float_size(field)!=6)return;
            for(int i=0;i<6;i++){m[i]=API->object->array_float_get_idx(field,i);if(!std::isfinite(m[i])||std::abs(m[i])>1000000)return;}
        }
        const double pi=3.14159265358979323846;
        for(size_t y=0;y<p->input.height;++y)for(size_t x=0;x<p->input.width;++x){
            size_t i=y*p->input.width+x;if(coverage[i]==0)continue;
            double u=m[0]*x+m[1]*y+m[2],v=m[3]*x+m[4]*y+m[5],t=0;
            double theta=std::atan2(v,u);
            switch(kind){
                case 0:t=u;break;
                case 1:t=std::abs(u);break;
                case 2:t=std::hypot(u,v);break;
                case 3:t=std::max(std::abs(u),std::abs(v));break;
                case 4:t=std::abs(theta)/pi;break;
                case 5:t=theta/(2*pi);t-=std::floor(t);break;
                case 6:t=std::hypot(u,v)+theta/(2*pi);break;
                case 7:t=custom[i];break;
            }
            if(repeat==1)t-=std::floor(t);
            else if(repeat==2){t=std::fmod(t,2.0);if(t<0)t+=2;t=1-std::abs(1-t);}
            else t=std::clamp(t,0.0,1.0);
            if(reverse)t=1-t;
            auto hi=std::upper_bound(colors.begin(),colors.end(),t,[](double val,const std::array<double,5>& s){return val<s[0];});
            if(hi==colors.end())hi=colors.end()-1;
            if(hi==colors.begin())++hi;
            const auto &a=*(hi-1),&b=*hi;
            double f=(t-a[0])/(b[0]-a[0]);
            if(interpolation==1)f=f*f*(3-2*f);
            double alpha=a[4]*(1-f)+b[4]*f;
            BlendRGB rgb{};
            for(int k=0;k<3;k++){
                if(interpolation==2){
                    auto linear=[](double q){return q<=0.04045?q/12.92:std::pow((q+0.055)/1.055,2.4);};
                    double q=alpha>0?(linear(a[k+1])*a[4]*(1-f)+linear(b[k+1])*b[4]*f)/alpha:0;
                    rgb[k]=q<=0.0031308?q*12.92:1.055*std::pow(q,1.0/2.4)-0.055;
                }else rgb[k]=alpha>0?(a[k+1]*a[4]*(1-f)+b[k+1]*b[4]*f)/alpha:0;
            }
            blendPixel(p->input.rgba.data()+4*i,rgb,alpha*opacity*coverage[i],int(mode));
        }
        RETURN->v_int=1;
    }catch(...){}
}


CK_DLL_MFUN(raster_image_clone_selection){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto *obj=GET_NEXT_OBJECT(ARGS);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto matrix=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double opacity=GET_NEXT_FLOAT(ARGS);
        auto mode=GET_NEXT_INT(ARGS),filter=GET_NEXT_INT(ARGS),border=GET_NEXT_INT(ARGS);
        auto *src=obj?imageState(obj,API):nullptr;
        if(!p||!p->input.loaded()||!src||!src->input.loaded()||
           !selectionArray(mask,p->input.width,p->input.height,API)||!matrix||
           API->object->array_float_size(matrix)!=9||!std::isfinite(opacity)||opacity<0||opacity>1||
           mode<0||mode>14||filter<0||filter>1||border<0||border>2)return;
        double m[9],maxCoeff=0;
        for(int i=0;i<9;i++){
            m[i]=API->object->array_float_get_idx(matrix,i);
            if(!std::isfinite(m[i]))return;
            maxCoeff=std::max(maxCoeff,std::abs(m[i]));
        }
        if(maxCoeff==0)return;
        for(auto &v:m)v/=maxCoeff;
        double det=m[0]*(m[4]*m[8]-m[5]*m[7])-m[1]*(m[3]*m[8]-m[5]*m[6])+m[2]*(m[3]*m[7]-m[4]*m[6]);
        if(std::abs(det)<1e-15)return;
        std::vector<double> coverage;
        if(!readSelection(mask,p->input.width*p->input.height,coverage,API))return;
        RasterPixels snapshot=src->input;
        for(size_t y=0;y<p->input.height;++y)for(size_t x=0;x<p->input.width;++x){
            size_t i=y*p->input.width+x;if(coverage[i]==0)continue;
            double z=m[6]*x+m[7]*y+m[8];
            if(std::abs(z)<1e-15)continue;
            double u=(m[0]*x+m[1]*y+m[2])/z,v=(m[3]*x+m[4]*y+m[5])/z;
            auto q=warpSample(snapshot,u,v,int(filter),int(border));
            blendPixel(p->input.rgba.data()+4*i,BlendRGB{{q[0]/255.0,q[1]/255.0,q[2]/255.0}},q[3]/255.0*coverage[i]*opacity,int(mode));
        }
        RETURN->v_int=1;
    }catch(...){}
}


 // Local correction on an immutable source; selection controls the interpolation.
CK_DLL_MFUN(raster_image_retouch){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS);
        double amount=GET_NEXT_FLOAT(ARGS),threshold=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>5||radius<0||radius>16||!std::isfinite(amount)||amount<0||amount>1||
           !std::isfinite(threshold)||threshold<0||threshold>1)return;
        size_t w=p->input.width,h=p->input.height,n=w*h;
        if(kind>=3&&(radius<1||double(n)*std::pow(2*radius+1,2)>100000000.0))return;
        std::vector<double> coverage;
        if(!readSelection(mask,n,coverage,API))return;
        RasterPixels src=p->input;
        std::array<std::vector<double>,3> samples;
        if(kind==5)for(auto &s:samples)s.reserve(size_t(2*radius+1)*(2*radius+1));
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=amount*coverage[i];if(mix==0)continue;
            auto *d=p->input.rgba.data()+4*i;
            const auto *o=src.rgba.data()+4*i;
            if(!o[3])continue;
            double rgb[3]={o[0]/255.0,o[1]/255.0,o[2]/255.0},target[3]={rgb[0],rgb[1],rgb[2]};
            if(kind==0||kind==1){
                for(int k=0;k<3;k++)target[k]=kind==0?1.0:0.0;
            }else if(kind==2){
                double neutral=(rgb[1]+rgb[2])/2;
                if(rgb[0]-std::max(rgb[1],rgb[2])>threshold)target[0]=neutral;
            }else{
                double sum[3]={},weight=0;
                if(kind==5)for(auto &s:samples)s.clear();
                for(int dy=-int(radius);dy<=radius;dy++)for(int dx=-int(radius);dx<=radius;dx++){
                    int xx=std::clamp(int(x)+dx,0,int(w)-1),yy=std::clamp(int(y)+dy,0,int(h)-1);
                    auto *q=src.rgba.data()+4*(size_t(yy)*w+xx);
                    double a=q[3]/255.0;
                    weight+=a;
                    for(int k=0;k<3;k++){
                        sum[k]+=q[k]/255.0*a;
                        if(kind==5&&a>0)samples[k].push_back(q[k]/255.0);
                    }
                }
                if(weight<=0)continue;
                for(int k=0;k<3;k++){
                    double mean=sum[k]/weight;
                    if(kind==3)target[k]=mean;
                    else if(kind==4)target[k]=std::clamp(2*rgb[k]-mean,0.0,1.0);
                    else{
                        auto &s=samples[k];auto mid=s.begin()+s.size()/2;
                        std::nth_element(s.begin(),mid,s.end());
                        target[k]=std::abs(rgb[k]-*mid)>threshold?*mid:rgb[k];
                    }
                }
            }
            for(int k=0;k<3;k++)d[k]=static_cast<unsigned char>(std::lround(std::clamp(rgb[k]*(1-mix)+target[k]*mix,0.0,1.0)*255));
        }
        RETURN->v_int=1;
    }catch(...){}
}
// Local healing transfers source detail with a neighborhood mean correction.
CK_DLL_MFUN(raster_image_heal){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);auto *obj=GET_NEXT_OBJECT(ARGS);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto ox=GET_NEXT_INT(ARGS),oy=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS);
        double amount=GET_NEXT_FLOAT(ARGS);
        auto *src=obj?imageState(obj,API):nullptr;
        if(!p||!p->input.loaded()||!src||!src->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           ox< -8192||ox>8192||oy< -8192||oy>8192||radius<1||radius>16||!std::isfinite(amount)||amount<0||amount>1)return;
        size_t w=p->input.width,h=p->input.height,n=w*h;
        if(double(n)*std::pow(2*radius+1,2)>50000000.0)return;
        std::vector<double> coverage;
        if(!readSelection(mask,n,coverage,API))return;
        RasterPixels dest=p->input,source=src->input;
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=coverage[i]*amount;if(mix==0)continue;
            int sx=int(x)+int(ox),sy=int(y)+int(oy);
            if(sx<0||sy<0||sx>=int(source.width)||sy>=int(source.height))continue;
            auto *o=dest.rgba.data()+4*i;auto *q=source.rgba.data()+4*(size_t(sy)*source.width+sx);
            if(!o[3]||!q[3])continue;
            double dm[3]={},sm[3]={},dw=0,sw=0;
            for(int dy=-int(radius);dy<=radius;dy++)for(int dx=-int(radius);dx<=radius;dx++){
                // Use the surrounding ring, rather than the damaged center.
                if(std::max(std::abs(dx),std::abs(dy))!=radius)continue;
                auto d=warpSample(dest,int(x)+dx,int(y)+dy,0,1);
                auto s=warpSample(source,sx+dx,sy+dy,0,1);
                double da=d[3]/255.0,sa=s[3]/255.0;dw+=da;sw+=sa;
                for(int k=0;k<3;k++){dm[k]+=d[k]*da;sm[k]+=s[k]*sa;}
            }
            if(dw<=0||sw<=0)continue;
            auto *out=p->input.rgba.data()+4*i;
            for(int k=0;k<3;k++){
                double corrected=std::clamp(q[k]+dm[k]/dw-sm[k]/sw,0.0,255.0);
                out[k]=static_cast<unsigned char>(std::lround(o[k]*(1-mix)+corrected*mix));
            }
        }
        RETURN->v_int=1;
    }catch(...){}
}


 // Normalized channel LUT: three 256-entry tables, shared or independent.
CK_DLL_MFUN(raster_image_apply_lut){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto lut=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||!lut)return;
        auto n=API->object->array_float_size(lut);
        if(n!=256&&n!=768)return;
        std::vector<double> table(n),coverage;
        for(t_CKINT i=0;i<n;i++){
            table[i]=API->object->array_float_get_idx(lut,i);
            if(!std::isfinite(table[i])||table[i]<0||table[i]>1)return;
        }
        if(!readSelection(mask,p->input.width*p->input.height,coverage,API))return;
        for(size_t i=0;i<coverage.size();i++)for(int k=0;k<3;k++){
            auto &v=p->input.rgba[4*i+k];
            v=static_cast<unsigned char>(std::lround(v*(1-coverage[i])+255*table[(n==256?0:256*k)+v]*coverage[i]));
        }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_tonal){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||!params||kind<0||kind>10)return;
        const int counts[]={1,1,1,1,5,0,0,1,1,3,9};
        if(API->object->array_float_size(params)!=counts[kind])return;
        double a[9]={};
        for(int j=0;j<counts[kind];j++){
            a[j]=API->object->array_float_get_idx(params,j);if(!std::isfinite(a[j]))return;
        }
        switch(kind){
            case 0:if(a[0]< -1||a[0]>1)return;break;
            case 1:if(a[0]<0||a[0]>8)return;break;
            case 2:if(a[0]< -16||a[0]>16)return;break;
            case 3:if(a[0]<0.01||a[0]>16)return;break;
            case 4:if(a[0]<0||a[1]>1||a[0]>=a[1]||a[2]<0.01||a[2]>16||a[3]<0||a[4]>1||a[3]>a[4])return;break;
            case 7:if(a[0]<2||a[0]>256||std::floor(a[0])!=a[0])return;break;
            case 8:if(a[0]<0||a[0]>1)return;break;
            case 9:for(int j=0;j<3;j++)if(a[j]< -1||a[j]>1)return;break;
            case 10:for(int j=0;j<9;j++)if(std::abs(a[j])>8)return;break;
        }
        std::vector<double> coverage;
        if(!readSelection(mask,p->input.width*p->input.height,coverage,API))return;
        auto linear=[](double v){return v<=0.04045?v/12.92:std::pow((v+0.055)/1.055,2.4);};
        auto encoded=[](double v){return v<=0.0031308?12.92*v:1.055*std::pow(v,1.0/2.4)-0.055;};
        for(size_t i=0;i<coverage.size();i++){
            double w=coverage[i];if(w==0)continue;
            auto *d=p->input.rgba.data()+4*i;
            double rgb[3]={d[0]/255.0,d[1]/255.0,d[2]/255.0};
            double lum=0.2126*rgb[0]+0.7152*rgb[1]+0.0722*rgb[2];
            for(int k=0;k<3;k++){
                double v=rgb[k],out=v;
                switch(kind){
                    case 0:out=v+a[0];break;
                    case 1:out=(v-0.5)*a[0]+0.5;break;
                    case 2:out=encoded(std::clamp(linear(v)*std::exp2(a[0]),0.0,1.0));break;
                    case 3:out=std::pow(v,1/a[0]);break;
                    case 4:out=a[3]+(a[4]-a[3])*std::pow(std::clamp((v-a[0])/(a[1]-a[0]),0.0,1.0),1/a[2]);break;
                    case 5:out=lum;break;
                    case 6:out=1-v;break;
                    case 7:out=std::round(v*(a[0]-1))/(a[0]-1);break;
                    case 8:out=lum>=a[0]?1:0;break;
                    case 9:out=v+a[k];break;
                    case 10:out=a[3*k]*rgb[0]+a[3*k+1]*rgb[1]+a[3*k+2]*rgb[2];break;
                }
                d[k]=static_cast<unsigned char>(std::lround(255*(v*(1-w)+std::clamp(out,0.0,1.0)*w)));
            }
        }
        RETURN->v_int=1;
    }catch(...){}
}


CK_DLL_MFUN(raster_image_chromatic){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||!params||kind<0||kind>5)return;
        const int counts[]={2,2,2,3,0,7};
        if(API->object->array_float_size(params)!=counts[kind])return;
        double a[7]={};
        for(int j=0;j<counts[kind];j++){
            a[j]=API->object->array_float_get_idx(params,j);if(!std::isfinite(a[j]))return;
        }
        if(kind<=2&&(std::abs(a[0])>3600||a[1]<0||a[1]>4))return;
        if(kind==3&&(std::abs(a[0])>3600||a[1]<0||a[1]>1||a[2]<0||a[2]>1))return;
        if(kind==5)for(int j=0;j<7;j++)if(a[j]<0||a[j]>1)return;
        std::vector<double> coverage;
        if(!readSelection(mask,p->input.width*p->input.height,coverage,API))return;
        for(size_t i=0;i<coverage.size();i++){
            double w=coverage[i];if(w==0)continue;
            auto *d=p->input.rgba.data()+4*i;
            double rgb[3]={d[0]/255.0,d[1]/255.0,d[2]/255.0},out[3]={rgb[0],rgb[1],rgb[2]},c[3]={};
            if(kind<=2||kind==4){
                int space=kind==2?5:kind==1?3:2;
                if(!media_color::colorConvert(0,space,rgb,c))continue;
                if(kind==2){c[2]+=a[0];c[1]*=a[1];}
                else if(kind==4)c[2]=1-c[2];
                else{c[0]+=a[0];c[1]=std::clamp(c[1]*a[1],0.0,1.0);}
                if(!media_color::colorConvert(space,0,c,out))continue;
            }else if(kind==3){
                double l=0.2126*rgb[0]+0.7152*rgb[1]+0.0722*rgb[2];
                c[0]=a[0];c[1]=a[1];c[2]=std::clamp(l+a[2]-0.5,0.0,1.0);
                if(!media_color::colorConvert(3,0,c,out))continue;
            }else{
                double dist=std::max({std::abs(rgb[0]-a[0]),std::abs(rgb[1]-a[1]),std::abs(rgb[2]-a[2])});
                if(dist>a[6])continue;
                for(int k=0;k<3;k++)out[k]=a[k+3];
            }
            for(int k=0;k<3;k++)d[k]=static_cast<unsigned char>(std::lround(255*std::clamp(rgb[k]*(1-w)+out[k]*w,0.0,1.0)));
        }
        RETURN->v_int=1;
    }catch(...){}
}


CK_DLL_MFUN(raster_image_auto_tone){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS);
        double amount=GET_NEXT_FLOAT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||!params||
           kind<0||kind>4||!std::isfinite(amount)||amount<0||amount>1)return;
        const int counts[]={1,0,0,0,2};
        if(API->object->array_float_size(params)!=counts[kind])return;
        double a[2]={};
        for(int j=0;j<counts[kind];j++){
            a[j]=API->object->array_float_get_idx(params,j);if(!std::isfinite(a[j]))return;
        }
        if(kind==0&&(a[0]< -1||a[0]>1))return;
        if(kind==4&&(a[0]<0||a[0]>1||a[1]<0||a[1]>1))return;
        std::vector<double> coverage;
        if(!readSelection(mask,p->input.width*p->input.height,coverage,API))return;
        std::array<double,256> hist{},cdf{};
        double sum[3]={},weight=0,lo=1,hi=0;
        auto luma=[](const unsigned char *d){return (0.2126*d[0]+0.7152*d[1]+0.0722*d[2])/255.0;};
        if(kind>=1&&kind<=3){
            for(size_t i=0;i<coverage.size();i++){
                const auto *d=p->input.rgba.data()+4*i;
                double w=coverage[i]*d[3]/255.0;if(w<=0)continue;
                weight+=w;
                for(int k=0;k<3;k++)sum[k]+=w*media_color::srgbDecode(d[k]/255.0);
                double y=luma(d);lo=std::min(lo,y);hi=std::max(hi,y);
                hist[std::clamp(int(std::lround(255*y)),0,255)]+=w;
            }
            if(weight==0){RETURN->v_int=1;return;}
        }
        if(kind==2){
            double cumulative=0,base=0;bool found=false;
            for(int j=0;j<256;j++){
                cumulative+=hist[j];
                if(!found&&hist[j]>0){base=cumulative;found=true;}
                cdf[j]=cumulative;
            }
            if(weight-base<=1e-12){RETURN->v_int=1;return;}
            for(auto &v:cdf)v=std::clamp((v-base)/(weight-base),0.0,1.0);
        }
        if(kind==3&&hi-lo<=1e-12){RETURN->v_int=1;return;}
        double gains[3]={1,1,1};
        if(kind==1){
            double avg=(sum[0]+sum[1]+sum[2])/3;
            for(int k=0;k<3;k++)if(sum[k]>1e-12)gains[k]=std::clamp(avg/sum[k],0.25,4.0);
        }
        for(size_t i=0;i<coverage.size();i++){
            double mix=coverage[i]*amount;if(mix==0)continue;
            auto *d=p->input.rgba.data()+4*i;if(!d[3])continue;
            double rgb[3]={d[0]/255.0,d[1]/255.0,d[2]/255.0},y=luma(d),target=y;
            if(kind==2)target=cdf[std::clamp(int(std::lround(y*255)),0,255)];
            if(kind==3)target=std::clamp((y-lo)/(hi-lo),0.0,1.0);
            if(kind==4)target=std::clamp(y+a[0]*y*(1-y)*(1-y)*2-a[1]*y*y*(1-y)*2,0.0,1.0);
            for(int k=0;k<3;k++){
                double out=rgb[k];
                if(kind==0){
                    double gain=std::exp2(k==0?a[0]:k==2?-a[0]:0.0);
                    out=media_color::srgbEncode(std::clamp(media_color::srgbDecode(rgb[k])*gain,0.0,1.0));
                }else if(kind==1)out=media_color::srgbEncode(std::clamp(media_color::srgbDecode(rgb[k])*gains[k],0.0,1.0));
                else out=std::clamp(rgb[k]+target-y,0.0,1.0);
                d[k]=static_cast<unsigned char>(std::lround(255*std::clamp(rgb[k]*(1-mix)+out*mix,0.0,1.0)));
            }
        }
        RETURN->v_int=1;
    }catch(...){}
}


CK_DLL_MFUN(raster_image_spatial_filter){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS);
        double amount=GET_NEXT_FLOAT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||!params||
           kind<0||kind>8||radius<1||radius>32||!std::isfinite(amount)||amount<0||amount>1)return;
        const int counts[]={1,2,1,1,3,3,0,2,1};
        if(API->object->array_float_size(params)!=counts[kind])return;
        double a[3]={};
        for(int j=0;j<counts[kind];j++){a[j]=API->object->array_float_get_idx(params,j);if(!std::isfinite(a[j])||std::abs(a[j])>16384)return;}
        if((kind==0||kind==1||kind==7||kind==8)&&(a[0]<0.01||a[0]>64))return;
        if((kind==1||kind==7)&&(a[1]<0.001||a[1]>1))return;
        if(kind==2&&(a[0]<0||a[0]>1))return;
        if(kind==4&&(std::abs(a[2])>6.283185307179586))return;
        if(kind==5&&(a[2]<0||a[2]>1))return;
        size_t w=p->input.width,h=p->input.height,n=w*h;
        double cost=kind>=3&&kind<=5?2*radius+1:std::pow(2*radius+1,2);
        if(n*cost>100000000.0)return;
        std::vector<double> coverage;
        if(!readSelection(mask,n,coverage,API))return;
        RasterPixels src=p->input;
        std::array<std::vector<double>,3> samples;
        if(kind==2)for(auto &s:samples)s.reserve(size_t(cost));
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=amount*coverage[i];if(mix==0)continue;
            const auto *o=src.rgba.data()+4*i;
            double sum[3]={},alpha=0,weight=0;
            if(kind==2)for(auto &s:samples)s.clear();
            auto add=[&](RGBA q,double v){
                double qa=q[3]/255.0;
                if(kind==1||kind==7){
                    double d=0;for(int k=0;k<3;k++){double e=(int(q[k])-int(o[k]))/255.0;d+=e*e;}
                    if(kind==1){if(d>a[1]*a[1])return;}
                    else v*=std::exp(-d/(2*a[1]*a[1]));
                }
                weight+=v;alpha+=v*qa;
                for(int k=0;k<3;k++){sum[k]+=v*qa*q[k]/255.0;if(kind==2&&qa>0)samples[k].push_back(q[k]/255.0);}
            };
            if(kind>=3&&kind<=5){
                for(int j=-int(radius);j<=radius;j++){
                    double t=double(j)/radius,sx=x,sy=y;
                    if(kind==3){sx+=j*std::cos(a[0]);sy+=j*std::sin(a[0]);}
                    else if(kind==4){double ang=t*a[2],dx=double(x)-a[0],dy=double(y)-a[1];sx=a[0]+std::cos(ang)*dx-std::sin(ang)*dy;sy=a[1]+std::sin(ang)*dx+std::cos(ang)*dy;}
                    else{double scale=1+t*a[2];sx=a[0]+(double(x)-a[0])*scale;sy=a[1]+(double(y)-a[1])*scale;}
                    add(warpSample(src,sx,sy,1,1),1);
                }
            }else if(kind==6){
                int block=int(radius),bx=int(x)/block*block,by=int(y)/block*block;
                for(int yy=by;yy<std::min(by+block,int(h));yy++)for(int xx=bx;xx<std::min(bx+block,int(w));xx++)add(warpSample(src,xx,yy,0,1),1);
            }else{
                for(int dy=-int(radius);dy<=radius;dy++)for(int dx=-int(radius);dx<=radius;dx++){
                    double v=kind==2?1:std::exp(-(dx*dx+dy*dy)/(2*a[0]*a[0]));
                    add(warpSample(src,double(x)+dx,double(y)+dy,0,1),v);
                }
            }
            if(weight<=0)continue;
            double oldA=o[3]/255.0,newA=alpha/weight;
            double target[3]={};
            for(int k=0;k<3;k++){
                target[k]=alpha>0?sum[k]/alpha:0;
                if(kind==2){
                    auto &s=samples[k];if(s.empty())target[k]=o[k]/255.0;
                    else{auto mid=s.begin()+s.size()/2;std::nth_element(s.begin(),mid,s.end());target[k]=std::abs(o[k]/255.0-*mid)>a[0]?*mid:o[k]/255.0;}
                }
                if(kind==8)target[k]=std::clamp(2*o[k]/255.0-target[k],0.0,1.0);
            }
            if(kind==2||kind==8)newA=oldA;
            double outA=oldA*(1-mix)+newA*mix;
            auto *d=p->input.rgba.data()+4*i;
            for(int k=0;k<3;k++){
                double out=outA>0?(o[k]/255.0*oldA*(1-mix)+target[k]*newA*mix)/outA:0;
                d[k]=static_cast<unsigned char>(std::lround(255*std::clamp(out,0.0,1.0)));
            }
            d[3]=static_cast<unsigned char>(std::lround(255*std::clamp(outA,0.0,1.0)));
        }
        RETURN->v_int=1;
    }catch(...){}
}











CK_DLL_MFUN(raster_image_recursive_composite){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),iterations=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double opacity=GET_NEXT_FLOAT(ARGS);
        auto filter=GET_NEXT_INT(ARGS),border=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!rasterDimensions(w,h)||iterations<1||iterations>32||
           !params||API->object->array_float_size(params)!=6||!media_color::unit(opacity)||
           filter<0||filter>1||border<0||border>2||double(w)*h*iterations>50000000.0)return;
        double a[6];for(int i=0;i<6;i++){a[i]=API->object->array_float_get_idx(params,i);if(!std::isfinite(a[i])||std::abs(a[i])>8192)return;}
        const RasterPixels &src=p->input;
        RasterPixels next;next.width=w;next.height=h;next.rgba.assign(size_t(w)*h*4,0);
        for(size_t y=0;y<next.height;y++)for(size_t x=0;x<next.width;x++){
            double u=(x+0.5)/w,v=(y+0.5)/h;
            auto *d=next.rgba.data()+4*(y*next.width+x);
            for(int j=0;j<iterations;j++){
                double uu=a[0]*u+a[1]*v+a[2],vv=a[3]*u+a[4]*v+a[5];
                if(!std::isfinite(uu)||!std::isfinite(vv)||std::abs(uu)>1e9||std::abs(vv)>1e9)break;
                u=uu;v=vv;
                auto q=warpSample(src,u*src.width-0.5,v*src.height-0.5,int(filter),int(border));
                blendPixel(d,BlendRGB{{q[0]/255.0,q[1]/255.0,q[2]/255.0}},q[3]/255.0*opacity,0);
            }
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_paper_composite){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto tile=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS);
        double shift=GET_NEXT_FLOAT(ARGS),opacity=GET_NEXT_FLOAT(ARGS);
        auto filter=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||tile<1||tile>1024||!media_color::unit(shift)||
           !media_color::unit(opacity)||filter<0||filter>1)return;
        const RasterPixels &src=p->input;size_t w=src.width,h=src.height;
        if(double(w)*h>5000000.0)return;
        RasterPixels next;next.width=w;next.height=h;next.rgba.assign(w*h*4,0);
        for(size_t by=0;by<h;by+=tile)for(size_t bx=0;bx<w;bx+=tile){
            uint64_t state=media_noise::hash(int64_t(bx/tile),int64_t(by/tile),0,uint64_t(seed));
            int64_t dx=std::llround(brushSignedRandom(state)*tile*shift),dy=std::llround(brushSignedRandom(state)*tile*shift);
            for(size_t y=by;y<std::min(h,by+size_t(tile));y++)for(size_t x=bx;x<std::min(w,bx+size_t(tile));x++){
                int64_t xx=int64_t(x)+dx,yy=int64_t(y)+dy;
                if(xx<0||yy<0||xx>=int64_t(w)||yy>=int64_t(h))continue;
                auto q=warpSample(src,x,y,int(filter),1);
                blendPixel(next.rgba.data()+4*(size_t(yy)*w+size_t(xx)),BlendRGB{{q[0]/255.0,q[1]/255.0,q[2]/255.0}},q[3]/255.0*opacity,0);
            }
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_advanced_remap){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),kind=GET_NEXT_INT(ARGS),iterations=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto filter=GET_NEXT_INT(ARGS),border=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!rasterDimensions(w,h)||kind<0||kind>6||iterations<1||iterations>32||
           !params||API->object->array_float_size(params)!=6||filter<0||filter>1||border<0||border>2)return;
        double a[6];for(int i=0;i<6;i++){a[i]=API->object->array_float_get_idx(params,i);if(!std::isfinite(a[i])||std::abs(a[i])>8192)return;}
        if((kind==1&&(a[0]<1||a[0]>64||a[0]!=std::floor(a[0])))||
           (kind==3&&(a[0]<1||a[0]>1024||a[1]<0||a[1]>1))||
           (kind==4&&(a[0]<0||a[0]>0.5))||
           (kind==5&&(a[0]<1||a[0]>64||a[1]<1||a[1]>64||a[0]!=std::floor(a[0])||a[1]!=std::floor(a[1])))||
           (kind==6&&(a[0]<0||a[0]>5||a[0]!=std::floor(a[0]))))return;
        if(double(w)*h*(kind==0||kind==2?iterations:1)>100000000.0)return;
        const double sw=p->input.width,sh=p->input.height,pi=std::acos(-1.0);
        if(kind==4){
            RasterPixels next;next.width=w;next.height=h;next.rgba.resize(size_t(w)*h*4);
            auto mixSample=[&](double u,double v){
                double f=a[0],tx=f>0?std::clamp((f-std::max(0.0,std::min(u,1-u)-0.5/w))/(2*f),0.0,0.5):0;
                double ty=f>0?std::clamp((f-std::max(0.0,std::min(v,1-v)-0.5/h))/(2*f),0.0,0.5):0;
                double uu=1-u,vv=1-v;
                double alpha=0,rgb[3]={};
                for(int j=0;j<2;j++)for(int i=0;i<2;i++){
                    double sx=i?uu:u,sy=j?vv:v;sx-=std::floor(sx);sy-=std::floor(sy);
                    auto q=warpSample(p->input,sx*sw-0.5,sy*sh-0.5,int(filter),2);
                    double weight=(i?tx:1-tx)*(j?ty:1-ty)*q[3];
                    alpha+=weight;for(int c=0;c<3;c++)rgb[c]+=weight*q[c];
                }
                RGBA q{};q[3]=static_cast<unsigned char>(std::lround(std::clamp(alpha,0.0,255.0)));
                if(q[3])for(int c=0;c<3;c++)q[c]=static_cast<unsigned char>(std::lround(std::clamp(rgb[c]/alpha,0.0,255.0)));
                return q;
            };
            for(size_t y=0;y<next.height;y++)for(size_t x=0;x<next.width;x++){
                auto q=mixSample((x+0.5)/w,(y+0.5)/h);
                std::copy(q.begin(),q.end(),next.rgba.begin()+4*(y*next.width+x));
            }
            p->input=std::move(next);RETURN->v_int=1;return;
        }
        RETURN->v_int=warpRaster(p,w,h,filter,border,[&](double x,double y,double &sx,double &sy){
            double u=(x+0.5)/w,v=(y+0.5)/h;
            if(kind==0){
                double zx=(u-0.5)*2,zy=(v-0.5)*2;
                for(int j=0;j<iterations;j++){
                    double xx=zx*zx-zy*zy+a[0],yy=2*zx*zy+a[1];
                    if(!std::isfinite(xx)||!std::isfinite(yy)||std::abs(xx)>1e6||std::abs(yy)>1e6)break;
                    zx=xx;zy=yy;
                }
                u=0.5+0.5*zx;v=0.5+0.5*zy;
            }else if(kind==1){
                double dx=u-0.5,dy=v-0.5,r=std::hypot(dx,dy),angle=std::atan2(dy,dx);
                double sector=2*pi/a[0];angle=std::fmod(angle+2*pi,sector);
                angle=std::min(angle,sector-angle)+a[1];
                u=0.5+r*std::cos(angle);v=0.5+r*std::sin(angle);
            }else if(kind==2){
                for(int j=0;j<iterations;j++){
                    double xx=a[0]*u+a[1]*v+a[2],yy=a[3]*u+a[4]*v+a[5];
                    if(!std::isfinite(xx)||!std::isfinite(yy)||std::abs(xx)>1e9||std::abs(yy)>1e9)return false;
                    u=xx;v=yy;
                }
            }else if(kind==3){
                double tile=a[0],px=x+0.5,py=y+0.5,bx=std::floor(px/tile),by=std::floor(py/tile);
                uint64_t state=media_noise::hash(int64_t(bx),int64_t(by),0,uint64_t(seed));
                double dx=brushSignedRandom(state)*tile*a[1],dy=brushSignedRandom(state)*tile*a[1];
                double lx=px-bx*tile-dx,ly=py-by*tile-dy;
                if(lx<0||ly<0||lx>=tile||ly>=tile)return false;
                u=(bx*tile+lx)/w;v=(by*tile+ly)/h;
            }else if(kind==5){
                u*=a[0];v*=a[1];u-=std::floor(u);v-=std::floor(v);
            }else if(kind==6){
                double px=2*u-1,py=2*v-1,dx=0,dy=0,dz=0;
                switch(int(a[0])){
                    case 0:dx=1;dy=-py;dz=-px;break;
                    case 1:dx=-1;dy=-py;dz=px;break;
                    case 2:dx=px;dy=1;dz=py;break;
                    case 3:dx=px;dy=-1;dz=-py;break;
                    case 4:dx=px;dy=-py;dz=1;break;
                    default:dx=-px;dy=-py;dz=-1;break;
                }
                u=0.5+std::atan2(dx,dz)/(2*pi);
                v=0.5-std::asin(dy/std::sqrt(dx*dx+dy*dy+dz*dz))/pi;
            }
            sx=u*sw-0.5;sy=v*sh-0.5;return std::isfinite(sx)&&std::isfinite(sy);
        });
    }catch(...){}
}

CK_DLL_MFUN(raster_image_decorative_effect){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>9||radius<1||radius>8192||!params||API->object->array_float_size(params)!=5||
           !media_color::unit(amount))return;
        double a[5];for(int c=0;c<5;c++){a[c]=API->object->array_float_get_idx(params,c);if(!media_color::unit(a[c]))return;}
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        std::vector<double> coverage;if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        auto heightAt=[&](double x,double y){auto q=warpSample(src,x,y,1,1);return q[3]/255.0*(0.2126*q[0]+0.7152*q[1]+0.0722*q[2])/255.0;};
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=coverage[i]*amount;if(mix==0)continue;
            auto o=src.rgba.data()+4*i;auto d=next.rgba.data()+4*i;
            double edge=double(std::min({x,y,w-1-x,h-1-y}));
            double rgb[3]={o[0]/255.0,o[1]/255.0,o[2]/255.0};
            if(kind==2){
                double r=std::min(double(radius),0.5*std::min(w,h));
                double dx=std::max(0.0,std::abs(double(x)-(w-1)/2.0)-(w/2.0-r));
                double dy=std::max(0.0,std::abs(double(y)-(h-1)/2.0)-(h/2.0-r));
                double cov=std::clamp(r+0.5-std::hypot(dx,dy),0.0,1.0);
                d[3]=static_cast<unsigned char>(std::lround(o[3]*(1-mix+mix*cov)));
                continue;
            }
            if(kind==0||kind==1||kind==4){
                double f=kind==1?std::clamp(1-edge/radius,0.0,1.0):(edge<radius?1:0);
                if(kind==4&&f>0){
                    bool hole=(x%std::max(2,int(radius)*2)==0)&&(y< size_t(radius)||h-1-y<size_t(radius));
                    if(hole){d[3]=static_cast<unsigned char>(std::lround(o[3]*(1-mix)));continue;}
                }
                blendPixel(d,BlendRGB{{a[0],a[1],a[2]}},f*a[3]*mix,0);continue;
            }
            if(o[3]==0)continue;
            double v[3]={rgb[0],rgb[1],rgb[2]};
            if(kind==3){
                double l=0.2126*rgb[0]+0.7152*rgb[1]+0.0722*rgb[2];
                double dx=(double(x)-(w-1)/2.0)/std::max(1.0,w/2.0),dy=(double(y)-(h-1)/2.0)/std::max(1.0,h/2.0);
                uint64_t state=media_noise::hash(int64_t(x),int64_t(y),0,uint64_t(seed));
                double f=1-a[3]*std::min(1.0,dx*dx+dy*dy),noise=brushSignedRandom(state)*a[4]*0.1;
                for(int c=0;c<3;c++)v[c]=std::clamp((l*(0.5+0.5*a[c])+noise)*f,0.0,1.0);
            }else if(kind==5||kind==6){
                double noise=media_noise::perlin(double(x)/radius,double(y)/radius,0,uint64_t(seed));
                double f=std::clamp(0.5+0.5*noise,0.0,1.0);
                if(kind==6)f=std::clamp((f-a[4])*4,0.0,1.0);
                f*=a[3];
                for(int c=0;c<3;c++)v[c]=rgb[c]*(1-f)+a[c]*f;
            }else{
                double gx=heightAt(double(x)+1,y)-heightAt(double(x)-1,y);
                double gy=heightAt(x,double(y)+1)-heightAt(x,double(y)-1);
                double slope=std::clamp((gx+gy)*a[3]*2,-1.0,1.0),l=heightAt(x,y);
                for(int c=0;c<3;c++){
                    if(kind==7)v[c]=std::clamp(a[c]*(0.5+0.5*l)-slope*0.5,0.0,1.0);
                    else if(kind==8)v[c]=std::clamp(a[c]*(0.5+0.5*std::cos(l*12+slope*4)),0.0,1.0);
                    else v[c]=std::clamp(rgb[c]+slope*a[c],0.0,1.0);
                }
            }
            for(int c=0;c<3;c++)d[c]=static_cast<unsigned char>(std::lround(255*std::clamp(rgb[c]*(1-mix)+v[c]*mix,0.0,1.0)));
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_stylization){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),step=GET_NEXT_INT(ARGS),iterations=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>3||step<2||step>64||iterations<1||iterations>16||
           !params||API->object->array_float_size(params)!=2||!media_color::unit(amount))return;
        double a[2];for(int c=0;c<2;c++){a[c]=API->object->array_float_get_idx(params,c);if(!media_color::unit(a[c]))return;}
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        if(n>1048576||double(n)*iterations*(kind==0?9:kind==3?2*step+1:4)>100000000.0)return;
        std::vector<double> coverage;if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        auto sample=[&](double x,double y){return warpSample(src,x,y,1,1);};
        auto lum=[](RGBA q){return (0.2126*q[0]+0.7152*q[1]+0.0722*q[2])/255.0*q[3]/255.0;};
        auto gradient=[&](double x,double y){
            return std::array<double,2>{{lum(sample(x+1,y))-lum(sample(x-1,y)),lum(sample(x,y+1))-lum(sample(x,y-1))}};
        };
        const size_t nx=(w+step-1)/step,ny=(h+step-1)/step;
        struct Center{double x=0,y=0,r=0,g=0,b=0,weight=0;};
        std::vector<Center> centers(nx*ny);
        std::vector<size_t> labels(n,0);
        if(kind<=1){
            for(size_t j=0;j<ny;j++)for(size_t i=0;i<nx;i++){
                double x=std::min(double(w-1),(i+0.5)*step),y=std::min(double(h-1),(j+0.5)*step);
                if(kind==1){
                    double best=1e9,bx=x,by=y;
                    for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
                        double xx=std::clamp(x+dx,0.0,double(w-1)),yy=std::clamp(y+dy,0.0,double(h-1));
                        auto g=gradient(xx,yy);double v=std::hypot(g[0],g[1]);
                        if(v<best){best=v;bx=xx;by=yy;}
                    }
                    x=bx;y=by;
                }
                auto q=sample(x,y);centers[j*nx+i]={x,y,q[0]/255.0,q[1]/255.0,q[2]/255.0,0};
            }
            if(kind==0){
                for(int pass=0;pass<iterations;pass++){
                    std::vector<Center> sums(centers.size());
                    for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
                        size_t i=y*w+x,best=0;double score=1e99;
                        auto q=src.rgba.data()+4*i;
                        for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
                            int64_t xx=int64_t(x/step)+dx,yy=int64_t(y/step)+dy;
                            if(xx<0||yy<0||xx>=int64_t(nx)||yy>=int64_t(ny))continue;
                            size_t k=size_t(yy)*nx+size_t(xx);auto c=centers[k];
                            double dr=q[0]/255.0-c.r,dg=q[1]/255.0-c.g,db=q[2]/255.0-c.b;
                            double px=(double(x)-c.x)/step,py=(double(y)-c.y)/step;
                            double s=dr*dr+dg*dg+db*db+(0.001+a[0]*a[0])*(px*px+py*py);
                            if(s<score){score=s;best=k;}
                        }
                        labels[i]=best;
                        auto &c=sums[best];double wt=q[3]/255.0;
                        c.x+=x*wt;c.y+=y*wt;c.r+=q[0]/255.0*wt;c.g+=q[1]/255.0*wt;c.b+=q[2]/255.0*wt;c.weight+=wt;
                    }
                    for(size_t k=0;k<centers.size();k++)if(sums[k].weight>0){
                        auto c=sums[k];double z=c.weight;centers[k]={c.x/z,c.y/z,c.r/z,c.g/z,c.b/z,z};
                    }
                }
            }else{
                // Marker-controlled minimax flood with gradient and spatial regularization.
                struct Node{double cost;size_t pixel,label;};
                auto cmp=[](const Node&a,const Node&b){if(a.cost!=b.cost)return a.cost>b.cost;if(a.label!=b.label)return a.label>b.label;return a.pixel>b.pixel;};
                std::priority_queue<Node,std::vector<Node>,decltype(cmp)> queue(cmp);
                std::vector<double> dist(n,std::numeric_limits<double>::infinity()),edge(n);
                std::vector<unsigned char> done(n,0);
                for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){auto g=gradient(x,y);edge[y*w+x]=std::hypot(g[0],g[1]);}
                for(size_t k=0;k<centers.size();k++){
                    size_t x=size_t(std::lround(centers[k].x)),y=size_t(std::lround(centers[k].y)),i=y*w+x;
                    if(dist[i]==0)continue;
                    dist[i]=0;labels[i]=k;queue.push({0,i,k});
                }
                const int dx[4]={1,-1,0,0},dy[4]={0,0,1,-1};
                while(!queue.empty()){
                    auto u=queue.top();queue.pop();
                    if(done[u.pixel]||u.cost!=dist[u.pixel]||u.label!=labels[u.pixel])continue;
                    done[u.pixel]=1;size_t x=u.pixel%w,y=u.pixel/w;
                    for(int j=0;j<4;j++){
                        int64_t xx=int64_t(x)+dx[j],yy=int64_t(y)+dy[j];
                        if(xx<0||yy<0||xx>=int64_t(w)||yy>=int64_t(h))continue;
                        size_t i=size_t(yy)*w+size_t(xx);if(done[i])continue;
                        auto c=centers[u.label];double spatial=std::hypot(double(xx)-c.x,double(yy)-c.y)/step;
                        double v=std::max(u.cost,edge[i]+(0.0001+a[0])*spatial);
                        if(v<dist[i]){dist[i]=v;labels[i]=u.label;queue.push({v,i,u.label});}
                    }
                }
                std::vector<Center> sums(centers.size());
                for(size_t i=0;i<n;i++){
                    auto q=src.rgba.data()+4*i;auto &c=sums[labels[i]];double wt=q[3]/255.0;
                    c.r+=q[0]/255.0*wt;c.g+=q[1]/255.0*wt;c.b+=q[2]/255.0*wt;c.weight+=wt;
                }
                for(size_t k=0;k<centers.size();k++)if(sums[k].weight>0){
                    centers[k].r=sums[k].r/sums[k].weight;centers[k].g=sums[k].g/sums[k].weight;centers[k].b=sums[k].b/sums[k].weight;
                }
            }
        }
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=coverage[i]*amount;auto o=src.rgba.data()+4*i;
            if(mix==0||o[3]==0)continue;
            double v[3]={o[0]/255.0,o[1]/255.0,o[2]/255.0};
            if(kind<=1){auto c=centers[labels[i]];v[0]=c.r;v[1]=c.g;v[2]=c.b;}
            else if(kind==2){
                size_t bx=x/step,by=y/step;uint64_t state=media_noise::hash(int64_t(bx),int64_t(by),0,uint64_t(seed));
                double cx=std::clamp((bx+0.5)*step+brushSignedRandom(state)*step*0.25,0.0,double(w-1));
                double cy=std::clamp((by+0.5)*step+brushSignedRandom(state)*step*0.25,0.0,double(h-1));
                auto g=gradient(cx,cy);double theta=std::atan2(g[1],g[0])+std::acos(-1.0)/2;
                theta+=brushSignedRandom(state)*a[1]*std::acos(-1.0);
                double dx=double(x)-cx,dy=double(y)-cy,along=dx*std::cos(theta)+dy*std::sin(theta),across=-dx*std::sin(theta)+dy*std::cos(theta);
                double brush=std::exp(-(along*along+across*across*(1+8*a[0]))/(step*step*0.25));
                auto q=sample(cx,cy);if(q[3])for(int c=0;c<3;c++)v[c]=v[c]*(1-brush)+q[c]/255.0*brush;
            }else{
                double sums[3]={},weight=0;
                for(int sign:{-1,1}){
                    double px=x,py=y;
                    for(int j=0;j<=step;j++){
                        if(j==0&&sign==1)continue;
                        auto q=sample(px,py);double wt=(1-double(j)/(step+1))*q[3]/255.0;
                        for(int c=0;c<3;c++)sums[c]+=q[c]/255.0*wt;
                        weight+=wt;
                        auto g=gradient(px,py);double len=std::hypot(g[0],g[1]);
                        double vx=len>1e-9?-g[1]/len:1,vy=len>1e-9?g[0]/len:0;
                        px=std::clamp(px+sign*vx*(0.25+a[0]),0.0,double(w-1));
                        py=std::clamp(py+sign*vy*(0.25+a[0]),0.0,double(h-1));
                    }
                }
                if(weight>0)for(int c=0;c<3;c++)v[c]=sums[c]/weight;
            }
            for(int c=0;c<3;c++)next.rgba[4*i+c]=static_cast<unsigned char>(std::lround(255*std::clamp(o[c]/255.0*(1-mix)+v[c]*mix,0.0,1.0)));
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_artistic_effect){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>7||radius<1||radius>32||!params||API->object->array_float_size(params)!=3||
           !media_color::unit(amount))return;
        double a[3];for(int c=0;c<3;c++){a[c]=API->object->array_float_get_idx(params,c);if(!media_color::unit(a[c]))return;}
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        if(kind==4&&double(n)*(2*radius+1)*(2*radius+1)>50000000.0)return;
        std::vector<double> coverage;if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        const double pi=std::acos(-1.0);
        auto lum=[](RGBA q){return (0.2126*q[0]+0.7152*q[1]+0.0722*q[2])/255.0*q[3]/255.0;};
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=coverage[i]*amount;
            const auto *o=src.rgba.data()+4*i;if(mix==0||o[3]==0)continue;
            double rgb[3]={o[0]/255.0,o[1]/255.0,o[2]/255.0},v[3]={rgb[0],rgb[1],rgb[2]};
            auto sample=[&](double xx,double yy){return warpSample(src,xx,yy,1,1);};
            double xx=double(x),yy=double(y);
            double u=xx/radius,t=yy/radius,sx=std::sin(2*pi*u),sy=std::sin(2*pi*t);
            if(kind==0||kind==6||kind==7){
                double f=kind==0?(sx+sy)/2:kind==6?0.7*sx+0.3*sy:
                    ((int64_t(std::floor(u))+int64_t(std::floor(t)))%2==0?sx:sy);
                for(int c=0;c<3;c++)v[c]=rgb[c]*(1+a[0]*f);
            }else if(kind==1||kind==5){
                double edge=std::hypot(lum(sample(xx+1,yy))-lum(sample(xx-1,yy)),
                                       lum(sample(xx,yy+1))-lum(sample(xx,yy-1)));
                double l=0.2126*rgb[0]+0.7152*rgb[1]+0.0722*rgb[2];
                int levels=2+int(a[1]*14);
                for(int c=0;c<3;c++)v[c]=kind==1?(edge>a[0]?0:std::round(rgb[c]*(levels-1))/(levels-1)):
                    (l-a[1]*edge>=a[0]?1:0);
            }else if(kind==2||kind==3){
                double bx=std::floor(u),by=std::floor(t),cx=(bx+0.5)*radius,cy=(by+0.5)*radius;
                uint64_t state=media_noise::hash(int64_t(bx),int64_t(by),0,uint64_t(seed));
                double angle=brushSignedRandom(state)*pi*a[1],dx=xx-cx,dy=yy-cy;
                if(kind==2){
                    double rx=std::cos(angle)*dx-std::sin(angle)*dy,ry=std::sin(angle)*dx+std::cos(angle)*dy;
                    auto q=sample(cx,cy);bool grout=std::max(std::abs(rx),std::abs(ry))>radius*(0.5-0.45*a[0]);
                    for(int c=0;c<3;c++)v[c]=grout?a[2]:q[c]/255.0;
                }else{
                    auto q=sample(xx+dx*a[0]+radius*a[1]*sx/2,yy+dy*a[0]+radius*a[1]*sy/2);
                    if(q[3])for(int c=0;c<3;c++)v[c]=q[c]/255.0;
                }
            }else{
                double bins[16]={},sums[16][3]={};int count=2+int(a[0]*14);
                for(int dy=-int(radius);dy<=int(radius);dy++)for(int dx=-int(radius);dx<=int(radius);dx++){
                    if(dx*dx+dy*dy>radius*radius)continue;
                    auto q=sample(xx+dx,yy+dy);double weight=q[3]/255.0;if(weight==0)continue;
                    int b=std::min(count-1,int(lum(q)*count));bins[b]+=weight;
                    for(int c=0;c<3;c++)sums[b][c]+=q[c]/255.0*weight;
                }
                int best=int(std::max_element(bins,bins+count)-bins);
                if(bins[best]>0)for(int c=0;c<3;c++)v[c]=sums[best][c]/bins[best];
            }
            for(int c=0;c<3;c++)next.rgba[4*i+c]=static_cast<unsigned char>(std::lround(255*std::clamp(rgb[c]*(1-mix)+v[c]*mix,0.0,1.0)));
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_pixel_arithmetic){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);auto *obj=GET_NEXT_OBJECT(ARGS);
        auto *src=obj?imageState(obj,API):nullptr;
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),zero=GET_NEXT_INT(ARGS),channels=GET_NEXT_INT(ARGS);
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!src||!p->input.loaded()||!src->input.loaded()||
           p->input.width!=src->input.width||p->input.height!=src->input.height||
           !selectionArray(mask,p->input.width,p->input.height,API)||kind<0||kind>4||
           zero<0||zero>2||channels<1||channels>15||!media_color::unit(amount))return;
        const size_t n=p->input.width*p->input.height;
        std::vector<double> coverage;if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels next=p->input;
        for(size_t i=0;i<n;i++){
            double mix=amount*coverage[i];if(mix==0)continue;
            for(int c=0;c<4;c++){
                if(!(channels&(1<<c)))continue;
                double a=p->input.rgba[4*i+c]/255.0,b=src->input.rgba[4*i+c]/255.0,v=a;
                if(kind==0)v=std::abs(a-b);
                else if(kind==1)v=a+b;
                else if(kind==2)v=a-b;
                else if(kind==3)v=a*b;
                else if(b>0)v=a/b;
                else if(zero==0)v=0;
                else if(zero==1)v=1;
                else continue;
                next.rgba[4*i+c]=static_cast<unsigned char>(std::lround(255*(a*(1-mix)+std::clamp(v,0.0,1.0)*mix)));
            }
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_propagate_values){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS),channel=GET_NEXT_INT(ARGS);
        double threshold=GET_NEXT_FLOAT(ARGS),amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>1||radius<1||radius>32||channel<0||channel>3||
           !media_color::unit(threshold)||!media_color::unit(amount))return;
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        if(double(n)*(2*radius+1)*(2*radius+1)>50000000.0)return;
        std::vector<double> coverage;if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels next=p->input;
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x,best=i;double mix=coverage[i]*amount;if(mix==0)continue;
            int base=p->input.rgba[4*i+channel],value=base;
            for(int dy=-int(radius);dy<=int(radius);dy++)for(int dx=-int(radius);dx<=int(radius);dx++){
                if(std::abs(dx)+std::abs(dy)>radius)continue;
                int64_t xx=int64_t(x)+dx,yy=int64_t(y)+dy;
                if(xx<0||yy<0||xx>=int64_t(w)||yy>=int64_t(h))continue;
                size_t j=size_t(yy)*w+size_t(xx);int v=p->input.rgba[4*j+channel];
                if((kind==0?v>value:v<value)&&std::abs(v-base)/255.0>=threshold){best=j;value=v;}
            }
            for(int c=0;c<3;c++)next.rgba[4*i+c]=static_cast<unsigned char>(std::lround(p->input.rgba[4*i+c]*(1-mix)+p->input.rgba[4*best+c]*mix));
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_convolve){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kw=GET_NEXT_INT(ARGS),kh=GET_NEXT_INT(ARGS),ax=GET_NEXT_INT(ARGS),ay=GET_NEXT_INT(ARGS);
        auto kernel=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double divisor=GET_NEXT_FLOAT(ARGS),bias=GET_NEXT_FLOAT(ARGS),amount=GET_NEXT_FLOAT(ARGS);
        auto border=GET_NEXT_INT(ARGS),output=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kw<1||kw>65||kh<1||kh>65||ax<0||ax>=kw||ay<0||ay>=kh||!kernel||
           API->object->array_float_size(kernel)!=kw*kh||!std::isfinite(divisor)||std::abs(divisor)<1e-12||
           !std::isfinite(bias)||std::abs(bias)>100||!media_color::unit(amount)||border<0||border>2||output<0||output>1)return;
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        if(double(n)*kw*kh*3>100000000.0)return;
        std::vector<double> k(size_t(kw*kh)),coverage;
        for(size_t j=0;j<k.size();j++){k[j]=API->object->array_float_get_idx(kernel,j);if(!std::isfinite(k[j])||std::abs(k[j])>10000)return;}
        if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=coverage[i]*amount;const auto *o=src.rgba.data()+4*i;
            if(mix==0||o[3]==0)continue;
            for(int c=0;c<3;c++){
                double v=media_convolution::kernelSum(size_t(kw),size_t(kh),[&](size_t kx,size_t ky){
                    auto q=warpSample(src,double(x)+double(kx)-ax,double(y)+double(ky)-ay,0,int(border));
                    return q[c]/255.0*q[3]/255.0;
                },[&](size_t kx,size_t ky){return k[ky*size_t(kw)+kx];})/divisor;
                if(output==1)v=std::abs(v);
                v=std::clamp(v/(o[3]/255.0)+bias,0.0,1.0);
                next.rgba[4*i+c]=static_cast<unsigned char>(std::lround(o[c]*(1-mix)+255*v*mix));
            }
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_morphology){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS),channel=GET_NEXT_INT(ARGS);
        double threshold=GET_NEXT_FLOAT(ARGS),amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>3||radius<1||radius>128||channel<0||channel>3||
           !media_color::unit(threshold)||!media_color::unit(amount))return;
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        std::vector<double> coverage;if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        std::vector<double> field(n),tmp(n),out(n);
        for(size_t i=0;i<n;i++)field[i]=src.rgba[4*i+channel]/255.0;
        if(kind<=1){
            selectionWindow(field,tmp,w,h,int(radius),int(kind),false);
            selectionWindow(tmp,out,w,h,int(radius),int(kind),true);
        }else if(kind==2){
            // Exact Manhattan distance to threshold class, capped at radius.
            for(size_t i=0;i<n;i++)out[i]=field[i]>=threshold?0:double(radius);
            for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
                size_t i=y*w+x;if(x)out[i]=std::min(out[i],out[i-1]+1);if(y)out[i]=std::min(out[i],out[i-w]+1);
            }
            for(size_t y=h;y-->0;)for(size_t x=w;x-->0;){
                size_t i=y*w+x;if(x+1<w)out[i]=std::min(out[i],out[i+1]+1);if(y+1<h)out[i]=std::min(out[i],out[i+w]+1);
            }
            for(auto &v:out)v/=radius;
        }
        auto at=[&](int64_t x,int64_t y){x=std::clamp(x,int64_t(0),int64_t(w)-1);y=std::clamp(y,int64_t(0),int64_t(h)-1);return field[size_t(y)*w+size_t(x)];};
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=coverage[i]*amount;if(mix==0)continue;
            if(kind<3){
                int c=int(channel);next.rgba[4*i+c]=static_cast<unsigned char>(std::lround(src.rgba[4*i+c]*(1-mix)+255*out[i]*mix));
            }else{
                double dx=(at(int64_t(x)+1,y)-at(int64_t(x)-1,y))*radius/2;
                double dy=(at(x,int64_t(y)+1)-at(x,int64_t(y)-1))*radius/2;
                double len=std::sqrt(dx*dx+dy*dy+1),v[3]={(-dx/len+1)/2,(-dy/len+1)/2,(1/len+1)/2};
                for(int c=0;c<3;c++)next.rgba[4*i+c]=static_cast<unsigned char>(std::lround(src.rgba[4*i+c]*(1-mix)+255*v[c]*mix));
            }
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_edge_detection){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS);
        double sigma=GET_NEXT_FLOAT(ARGS),gain=GET_NEXT_FLOAT(ARGS),amount=GET_NEXT_FLOAT(ARGS);
        auto output=GET_NEXT_INT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>7||radius<1||radius>32||!std::isfinite(sigma)||sigma<0.1||sigma>32||
           !std::isfinite(gain)||gain<0||gain>100||!media_color::unit(amount)||output<0||output>2)return;
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        if(kind==0&&double(n)*(2*radius+1)*4>100000000.0)return;
        std::vector<double> coverage;if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        std::vector<double> lum(n),dog;
        for(size_t i=0;i<n;i++){
            auto q=src.rgba.data()+4*i;
            lum[i]=(0.2126*q[0]+0.7152*q[1]+0.0722*q[2])/255.0*q[3]/255.0;
        }
        auto at=[&](const std::vector<double>&v,int64_t x,int64_t y){
            x=std::clamp(x,int64_t(0),int64_t(w)-1);y=std::clamp(y,int64_t(0),int64_t(h)-1);
            return v[size_t(y)*w+size_t(x)];
        };
        if(kind==0){
            auto blur=[&](double s){
                std::vector<double> k(2*radius+1),tmp(n),out(n);
                double sum=0;for(int j=-int(radius);j<=int(radius);j++){double z=std::exp(-0.5*j*j/(s*s));k[j+radius]=z;sum+=z;}
                for(auto &z:k)z/=sum;
                for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++)for(int j=-int(radius);j<=int(radius);j++)tmp[y*w+x]+=k[j+radius]*at(lum,int64_t(x)+j,y);
                for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++)for(int j=-int(radius);j<=int(radius);j++)out[y*w+x]+=k[j+radius]*at(tmp,x,int64_t(y)+j);
                return out;
            };
            dog=blur(sigma);auto broad=blur(2*sigma);
            for(size_t i=0;i<n;i++)dog[i]-=broad[i];
        }
        const int ringX[8]={-1,0,1,1,1,0,-1,-1},ringY[8]={-1,-1,-1,0,1,1,1,0};
        const double pi=std::acos(-1.0);
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=amount*coverage[i];if(mix==0||src.rgba[4*i+3]==0)continue;
            auto v=[&](int dx,int dy){return at(lum,int64_t(x)+dx,int64_t(y)+dy);};
            double gx=0,gy=0,response=0;
            if(kind==0)response=dog[i];
            else if(kind==2)response=(4*v(0,0)-v(-1,0)-v(1,0)-v(0,-1)-v(0,1))/4;
            else if(kind==5){
                for(int k=0;k<8;k++){
                    double r=0;
                    for(int j=0;j<8;j++){int delta=(j-k+8)%8;r+=(delta==0||delta==1||delta==7?5:-3)*v(ringX[j],ringY[j]);}
                    if(r/15>response){response=r/15;gx=ringX[k];gy=ringY[k];}
                }
            }else{
                if(kind==4){gx=v(0,0)-v(1,1);gy=v(1,0)-v(0,1);}
                else if(kind==6){gx=(v(1,0)-v(-1,0))/2;gy=(v(0,1)-v(0,-1))/2;}
                else{
                    double weight=kind==3?1:2,norm=2+weight;
                    gx=(v(1,-1)+weight*v(1,0)+v(1,1)-v(-1,-1)-weight*v(-1,0)-v(-1,1))/norm;
                    gy=(v(-1,1)+weight*v(0,1)+v(1,1)-v(-1,-1)-weight*v(0,-1)-v(1,-1))/norm;
                }
                response=std::hypot(gx,gy);
            }
            double value=output==1?std::clamp(0.5+0.5*gain*response,0.0,1.0):
                         output==2?(gx==0&&gy==0?0:(std::atan2(gy,gx)+pi)/(2*pi)):
                         std::clamp(gain*std::abs(response),0.0,1.0);
            for(int c=0;c<3;c++){
                double target=kind==7&&output==0?std::clamp(value*(c==0?0.35:c==1?1.0:0.8),0.0,1.0):value;
                next.rgba[4*i+c]=static_cast<unsigned char>(std::lround(src.rgba[4*i+c]*(1-mix)+255*target*mix));
            }
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_noise_disturbance){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS);
        double probability=GET_NEXT_FLOAT(ARGS),amount=GET_NEXT_FLOAT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>6||radius<0||radius>128||!media_color::unit(probability)||!media_color::unit(amount)||
           !params||API->object->array_float_size(params)!=3)return;
        double a[3];for(int k=0;k<3;k++){a[k]=API->object->array_float_get_idx(params,k);if(!media_color::unit(a[k]))return;}
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        std::vector<double> coverage;if(!readSelection(mask,n,coverage,API))return;
        if(amount==0||probability==0){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=amount*coverage[i];if(mix==0)continue;
            uint64_t state=media_noise::hash(int64_t(x),int64_t(y),0,uint64_t(seed));
            auto random=[&](){return double(brushRandom(state)>>11)/9007199254740992.0;};
            if(random()>=probability)continue;
            const auto *o=src.rgba.data()+4*i;auto *d=next.rgba.data()+4*i;
            if(o[3]==0)continue;
            double rgb[3]={o[0]/255.0,o[1]/255.0,o[2]/255.0},target[3]={rgb[0],rgb[1],rgb[2]};
            if(kind==0){
                for(int c=0;c<3;c++)target[c]=std::clamp(rgb[c]+a[c]*(2*random()-1),0.0,1.0);
            }else if(kind==1||kind==2){
                int space=kind==1?2:5;double v[3];
                if(!media_color::colorConvert(0,space,rgb,v))continue;
                double noise[3];for(int c=0;c<3;c++)noise[c]=a[c]*(2*random()-1);
                if(kind==1){v[0]+=360*noise[0];v[1]=std::clamp(v[1]+noise[1],0.0,1.0);v[2]=std::clamp(v[2]+noise[2],0.0,1.0);}
                else{v[0]=std::clamp(v[0]+100*noise[0],0.0,100.0);v[1]=std::max(0.0,v[1]+150*noise[1]);v[2]+=360*noise[2];}
                if(!media_color::colorConvert(space,0,v,target))continue;
            }else if(kind==3){
                for(int c=0;c<3;c++)target[c]=random();
            }else{
                int dx=int(random()*(2*radius+1))-int(radius);
                int dy=int(random()*(2*radius+1))-int(radius);
                if(kind==5)dy=-int(random()*(radius+1));
                if(kind==4){dx=int(random()*3)-1;dy=int(random()*3)-1;}
                auto q=warpSample(src,double(x)+dx,double(y)+dy,0,1);
                if(q[3]==0)continue;
                for(int c=0;c<3;c++)target[c]=q[c]/255.0;
            }
            for(int c=0;c<3;c++)d[c]=static_cast<unsigned char>(std::lround(255*std::clamp(rgb[c]*(1-mix)+target[c]*mix,0.0,1.0)));
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_luminous_effects){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           !params||API->object->array_float_size(params)!=7||kind<0||kind>6||radius<0||radius>128||
           !std::isfinite(amount)||amount<0||amount>1)return;
        double a[7];for(int i=0;i<7;i++){a[i]=API->object->array_float_get_idx(params,i);if(!std::isfinite(a[i])||std::abs(a[i])>8192)return;}
        if(a[2]<=0||a[3]<0||a[3]>1||a[4]<0||a[4]>1||a[5]<0||a[5]>1||a[6]<0||a[6]>1)return;
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        std::vector<double> coverage;
        if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        std::vector<double> blur;
        if(kind>=2&&kind<=4){
            std::vector<double> field(n),tmp(n);blur.resize(n);
            for(size_t i=0;i<n;i++){
                auto q=src.rgba.data()+4*i;
                double lum=(0.2126*q[0]+0.7152*q[1]+0.0722*q[2])/255.0,alpha=q[3]/255.0;
                field[i]=kind==4?alpha:kind==3?std::max(0.0,lum-a[6])*alpha:lum*alpha;
            }
            selectionWindow(field,tmp,w,h,int(radius),2,false);
            selectionWindow(tmp,blur,w,h,int(radius),2,true);
        }
        auto alphaAt=[&](double x,double y){return warpSample(src,x,y,0,0)[3]/255.0;};
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=amount*coverage[i];
            auto *o=src.rgba.data()+4*i;auto *d=next.rgba.data()+4*i;
            if(mix==0||o[3]==0)continue;
            double dx=(double(x)-a[0])/a[2],dy=(double(y)-a[1])/a[2],r=std::hypot(dx,dy);
            double f=0;
            if(kind==0){
                double gx=(double(x)-(double(w-1)-a[0]))/a[2],gy=(double(y)-(double(h-1)-a[1]))/a[2];
                f=std::clamp(std::exp(-r*r*4)+0.35*std::exp(-(gx*gx+gy*gy)*12),0.0,1.0);
            }else if(kind==1){
                double angle=std::atan2(dy,dx),ray=0.5+0.5*std::cos(16*angle);
                f=std::exp(-r*r)*(0.3+0.7*ray*ray);
            }else if(kind==2||kind==3)f=blur[i];
            else if(kind==4)f=std::clamp(o[3]/255.0-blur[i],0.0,1.0);
            else if(kind==5)f=std::clamp((r-a[6])/std::max(1e-6,1-a[6]),0.0,1.0);
            else{
                double step=std::max(1,int(radius));
                f=0.5+0.25*(alphaAt(double(x)+step,y)+alphaAt(x,double(y)+step)-alphaAt(double(x)-step,y)-alphaAt(x,double(y)-step));
            }
            for(int c=0;c<3;c++){
                double old=o[c]/255.0,tint=a[c+3],target;
                if(kind==5)target=old*(1-f+f*tint);
                else if(kind==6)target=std::clamp(old+(f-0.5)*tint,0.0,1.0);
                else if(kind==3)target=std::min(1.0,old+f*tint);
                else target=1-(1-old)*(1-f*tint);
                d[c]=static_cast<unsigned char>(std::lround(255*std::clamp(old*(1-mix)+target*mix,0.0,1.0)));
            }
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_lighting_shadows){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           !params||API->object->array_float_size(params)!=6||kind<0||kind>6||radius<0||radius>32||
           !std::isfinite(amount)||amount<0||amount>1)return;
        double a[6];for(int i=0;i<6;i++){a[i]=API->object->array_float_get_idx(params,i);if(!std::isfinite(a[i])||std::abs(a[i])>8192)return;}
        if(a[2]<0||a[2]>1||a[3]<0||a[3]>1||a[4]<0||a[4]>1||a[5]<0||a[5]>1)return;
        const size_t w=p->input.width,h=p->input.height,n=w*h;
        if(kind<3&&double(n)*(2*radius+1)*2>100000000.0)return;
        std::vector<double> coverage;
        if(!readSelection(mask,n,coverage,API))return;
        if(amount==0){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        if(kind<3){
            std::vector<double> alpha(n),tmp(n),blur(n);
            const int steps=std::max(1,int(radius));
            for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
                double v=0;
                for(int j=1;j<=(kind==2?steps:1);j++){
                    double t=kind==2?double(j)/steps:1;
                    v=std::max(v,warpSample(src,double(x)-a[0]*t,double(y)-a[1]*t,1,0)[3]/255.0);
                }
                alpha[y*w+x]=kind==1?1-v:v;
            }
            selectionWindow(alpha,tmp,w,h,int(radius),2,false);
            selectionWindow(tmp,blur,w,h,int(radius),2,true);
            BlendRGB rgb{{a[2],a[3],a[4]}};
            for(size_t i=0;i<n;i++){
                double mix=amount*coverage[i]*a[5]*blur[i];
                if(mix==0)continue;
                auto *d=next.rgba.data()+4*i;
                const auto *o=src.rgba.data()+4*i;
                if(kind==1){
                    if(o[3]==0)continue;
                    for(int c=0;c<3;c++)d[c]=static_cast<unsigned char>(std::lround(o[c]*(1-mix)+255*rgb[c]*mix));
                }else{
                    std::fill(d,d+4,0);
                    blendPixel(d,rgb,mix,0);
                    blendPixel(d,BlendRGB{{o[0]/255.0,o[1]/255.0,o[2]/255.0}},o[3]/255.0,0);
                }
            }
        }else{
            auto heightAt=[&](double x,double y){auto q=warpSample(src,x,y,0,1);return (0.2126*q[0]+0.7152*q[1]+0.0722*q[2])/255.0*q[3]/255.0;};
            for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
                size_t i=y*w+x;double mix=amount*coverage[i];if(mix==0)continue;
                const auto *o=src.rgba.data()+4*i;auto *d=next.rgba.data()+4*i;
                if(o[3]==0)continue;
                double gx=(heightAt(double(x)+1,y)-heightAt(double(x)-1,y))*a[5];
                double gy=(heightAt(x,double(y)+1)-heightAt(x,double(y)-1))*a[5];
                double lx=a[0],ly=a[1],lz=1,atten=1;
                if(kind==4){lx-=x;ly-=y;lz=std::max(1,int(radius));atten=1/(1+(lx*lx+ly*ly)/(lz*lz));}
                double lambert=std::max(0.0,(-gx*lx-gy*ly+lz)/(std::sqrt(1+gx*gx+gy*gy)*std::sqrt(lx*lx+ly*ly+lz*lz)));
                for(int c=0;c<3;c++){
                    double target=kind==6?std::clamp(0.5+(gx*lx+gy*ly)/std::max(1.0,std::hypot(lx,ly)),0.0,1.0):
                        o[c]/255.0*a[c+2]*(kind==5?a[5]:lambert*atten);
                    d[c]=static_cast<unsigned char>(std::lround(o[c]*(1-mix)+255*std::clamp(target,0.0,1.0)*mix));
                }
            }
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_MFUN(raster_image_aperture_blur){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto radii=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),radius=GET_NEXT_INT(ARGS);
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           !selectionArray(radii,p->input.width,p->input.height,API)||kind<0||kind>2||
           radius<1||radius>32||!std::isfinite(amount)||amount<0||amount>1)return;
        size_t w=p->input.width,h=p->input.height,n=w*h;
        std::vector<double> coverage,field;
        if(!readSelection(mask,n,coverage,API)||!readSelection(radii,n,field,API))return;
        double cost=0;
        for(size_t i=0;i<n;i++)if(coverage[i]>0&&field[i]>0){
            double r=std::ceil(field[i]*radius);cost+=(2*r+1)*(2*r+1);
            if(cost>100000000.0)return;
        }
        RasterPixels src=p->input;
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=amount*coverage[i],r=field[i]*radius;
            if(mix==0||r==0)continue;
            int extent=int(std::ceil(r));
            double sum[3]={},alpha=0,weight=0;
            for(int dy=-extent;dy<=extent;dy++)for(int dx=-extent;dx<=extent;dx++){
                double dist=std::hypot(double(dx),double(dy)),v=1;
                if(kind==1&&dist>r)continue;
                if(kind==2&&std::abs(dx)+std::abs(dy)>r)continue;
                if(kind==0){double sigma=std::max(r/2,0.01);v=std::exp(-dist*dist/(2*sigma*sigma));}
                auto q=warpSample(src,double(x)+dx,double(y)+dy,0,1);
                double qa=q[3]/255.0;weight+=v;alpha+=v*qa;
                for(int k=0;k<3;k++)sum[k]+=v*qa*q[k]/255.0;
            }
            const auto *o=src.rgba.data()+4*i;auto *d=p->input.rgba.data()+4*i;
            double oldA=o[3]/255.0,newA=alpha/weight,outA=oldA*(1-mix)+newA*mix;
            for(int k=0;k<3;k++){
                double out=outA>0?(o[k]/255.0*oldA*(1-mix)+sum[k]/weight*mix)/outA:0;
                d[k]=static_cast<unsigned char>(std::lround(255*std::clamp(out,0.0,1.0)));
            }
            d[3]=static_cast<unsigned char>(std::lround(255*std::clamp(outA,0.0,1.0)));
        }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(raster_image_detail_filter){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),stride=GET_NEXT_INT(ARGS);
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>3||stride<1||stride>32||!std::isfinite(amount)||amount<0||amount>1)return;
        size_t w=p->input.width,h=p->input.height,n=w*h;
        if(n>100000000/9)return;
        std::vector<double> coverage;
        if(!readSelection(mask,n,coverage,API))return;
        RasterPixels src=p->input;
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=amount*coverage[i];if(mix==0)continue;
            const auto *o=src.rgba.data()+4*i;if(!o[3])continue;
            auto *d=p->input.rgba.data()+4*i;
            auto sample=[&](int dx,int dy){return warpSample(src,double(x)+dx*stride,double(y)+dy*stride,0,1);};
            double total[3]={},weight=0;
            if(kind==2){
                const int pairs[4][2]={{1,0},{0,1},{1,1},{1,-1}};
                for(auto &pair:pairs){
                    auto a=sample(pair[0],pair[1]),b=sample(-pair[0],-pair[1]);
                    double da=0,db=0;
                    for(int k=0;k<3;k++){da+=std::abs(int(a[k])-int(o[k]));db+=std::abs(int(b[k])-int(o[k]));}
                    auto q=(!a[3]||(b[3]&&db<da))?b:a;
                    double v=q[3]/255.0;weight+=v;for(int k=0;k<3;k++)total[k]+=v*q[k];
                }
            }else if(kind==3){
                if(y%2==0)continue;
                auto a=sample(0,-1),b=sample(0,1);
                for(auto q:{a,b}){double v=q[3]/255.0;weight+=v;for(int k=0;k<3;k++)total[k]+=v*q[k];}
            }else{
                const int kernel[3]={1,2,1};
                for(int dy=-1;dy<=1;dy++)for(int dx=-1;dx<=1;dx++){
                    auto q=sample(dx,dy);double v=kernel[dx+1]*kernel[dy+1]*q[3]/255.0;
                    weight+=v;for(int k=0;k<3;k++)total[k]+=v*q[k];
                }
            }
            if(weight<=0)continue;
            for(int k=0;k<3;k++){
                double target=total[k]/weight;
                if(kind==1)target=128+o[k]-target;
                d[k]=static_cast<unsigned char>(std::lround(std::clamp(o[k]*(1-mix)+std::clamp(target,0.0,255.0)*mix,0.0,255.0)));
            }
        }
        RETURN->v_int=1;
    }catch(...){}
}


CK_DLL_MFUN(raster_image_transform_denoise){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),levels=GET_NEXT_INT(ARGS);
        double threshold=GET_NEXT_FLOAT(ARGS),amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>3||levels<1||levels>8||!std::isfinite(threshold)||threshold<0||threshold>1||
           !std::isfinite(amount)||amount<0||amount>1)return;
        size_t w=p->input.width,h=p->input.height,n=w*h;
        if(n>1048576 || (kind==0&&double((w+7)/8)*((h+7)/8)*6144>100000000.0))return;
        std::vector<double> coverage;
        if(!readSelection(mask,n,coverage,API))return;
        if(amount==0||(kind<=1&&threshold==0)){RETURN->v_int=1;return;}
        RasterPixels src=p->input,next=src;
        const double pi=std::acos(-1.0);
        for(int channel=0;channel<3;channel++){
            std::vector<double> plane(n),temp(n),detail(n,0);
            for(size_t i=0;i<n;i++)plane[i]=src.rgba[i*4+channel]/255.0*src.rgba[i*4+3]/255.0;
            if(kind==0){
                double basis[8][8];
                for(int u=0;u<8;u++)for(int x=0;x<8;x++)basis[u][x]=(u==0?std::sqrt(0.125):0.5)*std::cos(pi*(2*x+1)*u/16);
                for(size_t by=0;by<h;by+=8)for(size_t bx=0;bx<w;bx+=8){
                    double block[8][8]={},rows[8][8]={},coef[8][8]={},back[8][8]={};
                    for(int y=0;y<8;y++)for(int x=0;x<8;x++)block[y][x]=plane[std::min(by+y,h-1)*w+std::min(bx+x,w-1)];
                    for(int y=0;y<8;y++)for(int u=0;u<8;u++)for(int x=0;x<8;x++)rows[y][u]+=block[y][x]*basis[u][x];
                    for(int v=0;v<8;v++)for(int u=0;u<8;u++){
                        for(int y=0;y<8;y++)coef[v][u]+=rows[y][u]*basis[v][y];
                        if(u||v)coef[v][u]=std::copysign(std::max(0.0,std::abs(coef[v][u])-threshold),coef[v][u]);
                    }
                    for(int y=0;y<8;y++)for(int u=0;u<8;u++)for(int v=0;v<8;v++)back[y][u]+=coef[v][u]*basis[v][y];
                    for(int y=0;y<8&&by+y<h;y++)for(int x=0;x<8&&bx+x<w;x++){
                        double val=0;for(int u=0;u<8;u++)val+=back[y][u]*basis[u][x];
                        temp[(by+y)*w+bx+x]=val;
                    }
                }
                plane.swap(temp);
            }else{
                auto at=[&](int x,int y){return plane[size_t(std::clamp(y,0,int(h)-1))*w+std::clamp(x,0,int(w)-1)];};
                for(int lev=0;lev<levels;lev++){
                    int step=kind==1?(1<<lev):1;
                    for(int y=0;y<int(h);y++)for(int x=0;x<int(w);x++){
                        size_t i=size_t(y)*w+x;double v=plane[i],l=at(x-step,y),r=at(x+step,y),u=at(x,y-step),d=at(x,y+step);
                        if(kind==1){
                            double low=(4*v+2*(l+r+u+d)+at(x-step,y-step)+at(x+step,y-step)+at(x-step,y+step)+at(x+step,y+step))/16;
                            double delta=v-low;
                            detail[i]+=std::copysign(std::max(0.0,std::abs(delta)-threshold),delta);
                            temp[i]=low;
                        }else if(kind==2){
                            double gx=(r-l)/2,gy=(d-u)/2,gxx=r+l-2*v,gyy=d+u-2*v;
                            double gxy=(at(x+1,y+1)-at(x-1,y+1)-at(x+1,y-1)+at(x-1,y-1))/4;
                            double norm=gx*gx+gy*gy;
                            double curvature=norm>1e-12?(gy*gy*gxx-2*gx*gy*gxy+gx*gx*gyy)/norm:(gxx+gyy)/2;
                            temp[i]=std::clamp(v+0.125*curvature,0.0,1.0);
                        }else{
                            double edge=std::max({std::abs(l-v),std::abs(r-v),std::abs(u-v),std::abs(d-v)});
                            temp[i]=edge>=threshold?(4*v+l+r+u+d)/8:v;
                        }
                    }
                    plane.swap(temp);
                }
                if(kind==1)for(size_t i=0;i<n;i++)plane[i]+=detail[i];
            }
            for(size_t i=0;i<n;i++){
                double alpha=src.rgba[i*4+3]/255.0,mix=coverage[i]*amount;
                if(alpha==0||mix==0)continue;
                double target=std::clamp(plane[i]/alpha,0.0,1.0);
                next.rgba[i*4+channel]=static_cast<unsigned char>(std::lround(src.rgba[i*4+channel]*(1-mix)+255*target*mix));
            }
        }
        p->input=std::move(next);RETURN->v_int=1;
    }catch(...){}
}


CK_DLL_MFUN(raster_image_noise){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS),octaves=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           !params||API->object->array_float_size(params)!=5||kind<0||kind>4||octaves<1||octaves>8||
           !std::isfinite(amount)||amount<0||amount>1)return;
        double a[5];for(int j=0;j<5;j++){a[j]=API->object->array_float_get_idx(params,j);if(!std::isfinite(a[j])||std::abs(a[j])>10000)return;}
        if(a[0]<=0||a[1]<=0)return;
        size_t w=p->input.width,h=p->input.height,n=w*h;
        if(double(n)*(kind==2?25:kind==4?8*octaves:8)>100000000.0)return;
        std::vector<double> coverage;
        if(!readSelection(mask,n,coverage,API))return;
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=coverage[i]*amount;if(mix==0)continue;
            double v=media_noise::sample(int(kind),x*a[0]+a[2],y*a[1]+a[3],a[4],uint64_t(seed),int(octaves));
            auto *d=p->input.rgba.data()+4*i;
            for(int k=0;k<3;k++)d[k]=static_cast<unsigned char>(std::lround(std::clamp(d[k]*(1-mix)+255*v*mix,0.0,255.0)));
        }
        RETURN->v_int=1;
    }catch(...){}
}


CK_DLL_MFUN(raster_image_procedural_pattern){
    RETURN->v_int=0;
    try{
        auto *p=imageState(SELF,API);
        auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        auto kind=GET_NEXT_INT(ARGS),seed=GET_NEXT_INT(ARGS),iterations=GET_NEXT_INT(ARGS);
        auto params=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        double amount=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->input.loaded()||!selectionArray(mask,p->input.width,p->input.height,API)||
           kind<0||kind>8||iterations<1||iterations>512||!params||
           API->object->array_float_size(params)!=6||!std::isfinite(amount)||amount<0||amount>1)return;
        double a[6];
        for(int j=0;j<6;j++){a[j]=API->object->array_float_get_idx(params,j);if(!std::isfinite(a[j])||std::abs(a[j])>10000)return;}
        if(a[0]<=0||a[1]<=0)return;
        if((kind==1||kind==2)&&(a[4]<0||a[4]>0.5))return;
        if(kind==8&&(a[4]<1||a[5]<1||a[4]>256||a[5]>256||std::floor(a[4])!=a[4]||std::floor(a[5])!=a[5]))return;
        size_t w=p->input.width,h=p->input.height,n=w*h;
        if(double(n)*(kind==3||kind==4?iterations:8)>100000000.0)return;
        std::vector<double> coverage;
        if(!readSelection(mask,n,coverage,API))return;
        const double pi=std::acos(-1.0);
        auto fract=[](double v){return v-std::floor(v);};
        for(size_t y=0;y<h;y++)for(size_t x=0;x<w;x++){
            size_t i=y*w+x;double mix=coverage[i]*amount;if(mix==0)continue;
            double u=x*a[0]+a[2],v=y*a[1]+a[3],val=0;
            switch(kind){
                case 0:val=(int64_t(std::floor(u))+int64_t(std::floor(v)))%2!=0?1:0;break;
                case 1:val=std::min(fract(u),fract(v))<a[4]?1:0;break;
                case 2:{
                    // Seeded diagonal Truchet tiles; decorative maze, not a DFS maze.
                    bool flip=media_noise::hash(int64_t(std::floor(u)),int64_t(std::floor(v)),0,uint64_t(seed))&1;
                    double t=fract(v);if(flip)t=1-t;
                    val=std::abs(fract(u)-t)<=a[4]?1:0;break;
                }
                case 3:case 4:{
                    double zr=kind==3?0:u,zi=kind==3?0:v,cr=kind==3?u:a[4],ci=kind==3?v:a[5];
                    int j=0;while(j<iterations&&zr*zr+zi*zi<=4){double r=zr*zr-zi*zi+cr;zi=2*zr*zi+ci;zr=r;++j;}
                    val=j==iterations?0:double(j)/iterations;break;
                }
                case 5:{double r=std::hypot(u,v)*a[4];double s=std::abs(r)<1e-12?1:std::sin(r)/r;val=s*s;break;}
                case 6:val=0.5+0.5*std::sin(2*pi*(u+v)+a[4]);break;
                case 7:val=0.5+0.5*std::sin(2*pi*a[4]*std::hypot(u,v)+a[5]*std::atan2(v,u));break;
                case 8:{
                    // Smooth periodic blend of four translated noise samples.
                    double px=a[4],py=a[5],sx=fract(u/px)*px,sy=fract(v/py)*py;
                    double tx=media_noise::fade(sx/px),ty=media_noise::fade(sy/py);
                    double aa=media_noise::perlin(sx,sy,0,uint64_t(seed)),bb=media_noise::perlin(sx-px,sy,0,uint64_t(seed));
                    double cc=media_noise::perlin(sx,sy-py,0,uint64_t(seed)),dd=media_noise::perlin(sx-px,sy-py,0,uint64_t(seed));
                    val=media_noise::lerp(media_noise::lerp(aa,bb,tx),media_noise::lerp(cc,dd,tx),ty);break;
                }
            }
            auto *d=p->input.rgba.data()+4*i;
            for(int k=0;k<3;k++)d[k]=static_cast<unsigned char>(std::lround(std::clamp(d[k]*(1-mix)+255*val*mix,0.0,255.0)));
        }
        RETURN->v_int=1;
    }catch(...){}
}

#include "RasterLut.inc"

namespace {
struct RasterPage {
    RasterPixels pixels;
    int delay=0;
};
struct RasterSequenceState {
    std::vector<RasterPage> pages;
    size_t pixelCount=0;
};
constexpr size_t sequencePixelLimit=16777216;
t_CKUINT rasterSequenceOffset=0;
RasterSequenceState *sequenceState(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<RasterSequenceState *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,rasterSequenceOffset)));
}
}

CK_DLL_CTOR(raster_sequence_ctor) {
    OBJ_MEMBER_UINT(SELF,rasterSequenceOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,rasterSequenceOffset)=reinterpret_cast<uintptr_t>(new RasterSequenceState); }
    catch(...) {}
}
CK_DLL_DTOR(raster_sequence_dtor) { delete sequenceState(SELF,API); }
CK_DLL_MFUN(raster_sequence_count) {
    auto *s=sequenceState(SELF,API);
    RETURN->v_int=s?s->pages.size():0;
}
CK_DLL_MFUN(raster_sequence_delay) {
    auto *s=sequenceState(SELF,API);
    const auto index=GET_NEXT_INT(ARGS);
    RETURN->v_int=s && index>=0 && static_cast<size_t>(index)<s->pages.size()?s->pages[index].delay:-1;
}
CK_DLL_MFUN(raster_sequence_clear) {
    auto *s=sequenceState(SELF,API);
    if(s) *s=RasterSequenceState{};
}
CK_DLL_MFUN(raster_sequence_append) {
    RETURN->v_int=0;
    try {
        auto *s=sequenceState(SELF,API);
        auto *object=GET_NEXT_OBJECT(ARGS);
        const auto delay=GET_NEXT_INT(ARGS);
        if(!s || !object || delay<0 || delay>655350 || s->pages.size()>=256) return;
        auto *image=imageState(object,API);
        if(!image || !image->input.loaded()) return;
        const auto count=image->input.rgba.size()/4;
        if(count>sequencePixelLimit-s->pixelCount) return;
        s->pages.push_back({image->input,static_cast<int>(delay)});
        s->pixelCount+=count;
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_sequence_page) {
    RETURN->v_int=0;
    try {
        auto *s=sequenceState(SELF,API);
        const auto index=GET_NEXT_INT(ARGS);
        auto *object=GET_NEXT_OBJECT(ARGS);
        if(!s || !object || index<0 || static_cast<size_t>(index)>=s->pages.size()) return;
        auto *image=imageState(object,API);
        if(!image) return;
        image->input=s->pages[index].pixels;
        image->reset();
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_sequence_load) {
    RETURN->v_int=0;
    try {
        auto *s=sequenceState(SELF,API);
        const auto path=GET_NEXT_STRING_SAFE(ARGS);
        const auto codec=format(path);
        if(!s || (codec!="TIFF" && codec!="GIF")) return;
        auto images=makeWand();
        if(!read(images.get(),path)) return;
        const auto count=MagickGetNumberImages(images.get());
        if(count==0 || count>256) return;
        if(codec=="GIF") {
            size_t width=0,height=0;
            ssize_t x=0,y=0;
            if(MagickGetImagePage(images.get(),&width,&height,&x,&y)==MagickFalse ||
               !rasterDimensions(width,height) || width*height>sequencePixelLimit/count) return;
            images.reset(MagickCoalesceImages(images.get()));
            if(!images) return;
        }
        RasterSequenceState staged;
        MagickResetIterator(images.get());
        while(MagickNextImage(images.get())!=MagickFalse) {
            const auto width=MagickGetImageWidth(images.get()), height=MagickGetImageHeight(images.get());
            if(!rasterDimensions(width,height) || width*height>sequencePixelLimit-staged.pixelCount) return;
            RasterPage page;
            page.pixels.width=width;
            page.pixels.height=height;
            page.pixels.rgba.resize(width*height*4);
            if(MagickTransformImageColorspace(images.get(),sRGBColorspace)==MagickFalse ||
               MagickExportImagePixels(images.get(),0,0,width,height,"RGBA",CharPixel,page.pixels.rgba.data())==MagickFalse)
                return;
            if(codec=="GIF") {
                const auto ticks=MagickGetImageTicksPerSecond(images.get());
                if(!ticks) return;
                const double ms=1000.0*MagickGetImageDelay(images.get())/ticks;
                if(ms>655350) return;
                page.delay=static_cast<int>(std::lround(ms));
            }
            staged.pages.push_back(std::move(page));
            staged.pixelCount+=width*height;
        }
        if(staged.pages.size()!=count) return;
        *s=std::move(staged);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_sequence_save) {
    RETURN->v_int=0;
    try {
        auto *s=sequenceState(SELF,API);
        const auto path=GET_NEXT_STRING_SAFE(ARGS);
        const auto compression=GET_NEXT_INT(ARGS);
        const auto codec=format(path);
        if(!s || s->pages.empty() || (codec!="TIFF" && codec!="GIF") ||
           compression<0 || compression>1 || (codec=="GIF" && compression!=0)) return;
        auto images=makeWand();
        if(!images || MagickSetFormat(images.get(),codec.c_str())==MagickFalse) return;
        for(const auto &page:s->pages) {
            const auto &p=page.pixels;
            if(codec=="GIF" && (page.delay%10 || p.width!=s->pages[0].pixels.width ||
                                p.height!=s->pages[0].pixels.height)) return;
            auto image=makeWand();
            if(!image || MagickConstituteImage(image.get(),p.width,p.height,"RGBA",CharPixel,p.rgba.data())==MagickFalse ||
               MagickSetImageDepth(image.get(),8)==MagickFalse ||
               MagickSetImageFormat(image.get(),codec.c_str())==MagickFalse) return;
            if(codec=="TIFF" &&
               MagickSetImageCompression(image.get(),compression?ZipCompression:NoCompression)==MagickFalse) return;
            if(codec=="GIF" && (MagickSetImageTicksPerSecond(image.get(),100)==MagickFalse ||
               MagickSetImageDelay(image.get(),page.delay/10)==MagickFalse ||
               MagickSetImageDispose(image.get(),BackgroundDispose)==MagickFalse)) return;
            if(MagickAddImage(images.get(),image.get())==MagickFalse) return;
        }
        MagickResetIterator(images.get());
        size_t size=0;
        std::unique_ptr<unsigned char,decltype(&MagickRelinquishMemory)> data(
            MagickGetImagesBlob(images.get(),&size),MagickRelinquishMemory);
        SequenceOutput output;
        if(data && size && output.write(path,data.get(),size)) {
            output.committed=true;
            RETURN->v_int=1;
        }
    } catch(...) {}
}

namespace {
Wand metadataImage(const std::string &path) {
    auto image=makeWand();
    const auto codec=format(path);
    if((codec!="TIFF" && codec!="JPEG" && codec!="PNG") ||
       !read(image.get(),path) || MagickGetNumberImages(image.get())!=1) image.reset();
    return image;
}
bool saveMetadataImage(MagickWand *image,const std::string &path,const std::string &source) {
    const auto codec=format(source);
    if(codec!=format(path) || MagickSetFormat(image,codec.c_str())==MagickFalse ||
       MagickSetImageFormat(image,codec.c_str())==MagickFalse) return false;
    size_t size=0;
    std::unique_ptr<unsigned char,decltype(&MagickRelinquishMemory)> bytes(
        MagickGetImageBlob(image,&size),MagickRelinquishMemory);
    SequenceOutput output;
    if(!bytes || !size || !output.write(path,bytes.get(),size)) return false;
    output.committed=true;
    return true;
}
const char *metadataProfile(t_CKINT kind) {
    static constexpr const char *names[]={"exif","iptc","xmp"};
    return kind>=0 && kind<3?names[kind]:nullptr;
}
}

CK_DLL_SFUN(raster_file_profile_read) {
    RETURN->v_int=-1;
    try {
        const auto path=GET_NEXT_STRING_SAFE(ARGS);
        const auto *name=metadataProfile(GET_NEXT_INT(ARGS));
        auto out=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!name || !out) return;
        auto image=metadataImage(path);
        if(!image) return;
        size_t size=0;
        std::unique_ptr<unsigned char,decltype(&MagickRelinquishMemory)> profile(
            MagickGetImageProfile(image.get(),name,&size),MagickRelinquishMemory);
        if(size>1048576) return;
        const auto length=API->object->array_int_size(out);
        if(length!=0 && static_cast<size_t>(length)!=size) return;
        if(length)
            for(size_t i=0;i<size;++i) API->object->array_int_set_idx(out,i,profile.get()[i]);
        RETURN->v_int=size;
    } catch(...) {}
}
CK_DLL_SFUN(raster_file_profile_write) {
    RETURN->v_int=0;
    try {
        const auto source=GET_NEXT_STRING_SAFE(ARGS);
        const auto dest=GET_NEXT_STRING_SAFE(ARGS);
        const auto *name=metadataProfile(GET_NEXT_INT(ARGS));
        auto input=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        // JPEG supports the three selected profile containers.
        if(!name || !input || format(source)!="JPEG" || format(dest)!="JPEG") return;
        const auto length=API->object->array_int_size(input);
        if(length>65000) return;
        auto image=metadataImage(source);
        if(!image) return;
        if(length) {
            std::vector<unsigned char> bytes(length);
            for(int i=0;i<length;++i) {
                const auto value=API->object->array_int_get_idx(input,i);
                if(value<0 || value>255) return;
                bytes[i]=static_cast<unsigned char>(value);
            }
            if(MagickSetImageProfile(image.get(),name,bytes.data(),bytes.size())==MagickFalse) return;
        } else {
            size_t size=0;
            std::unique_ptr<unsigned char,decltype(&MagickRelinquishMemory)> removed(
                MagickRemoveImageProfile(image.get(),name,&size),MagickRelinquishMemory);
        }
        RETURN->v_int=saveMetadataImage(image.get(),dest,source);
    } catch(...) {}
}
CK_DLL_SFUN(raster_file_resolution) {
    RETURN->v_int=0;
    try {
        const auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto result=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
        if(!result || API->object->array_float_size(result)!=3) return;
        auto image=metadataImage(path);
        double x=0,y=0;
        if(!image || MagickGetImageResolution(image.get(),&x,&y)==MagickFalse) return;
        API->object->array_float_set_idx(result,0,x);
        API->object->array_float_set_idx(result,1,y);
        API->object->array_float_set_idx(result,2,MagickGetImageUnits(image.get()));
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_SFUN(raster_file_set_resolution) {
    RETURN->v_int=0;
    try {
        const auto source=GET_NEXT_STRING_SAFE(ARGS);
        const auto dest=GET_NEXT_STRING_SAFE(ARGS);
        const auto x=GET_NEXT_FLOAT(ARGS), y=GET_NEXT_FLOAT(ARGS);
        const auto units=GET_NEXT_INT(ARGS);
        if(!(x>0 && x<=65535 && y>0 && y<=65535) || units<1 || units>2) return;
        auto image=metadataImage(source);
        if(!image || MagickSetImageResolution(image.get(),x,y)==MagickFalse ||
           MagickSetImageUnits(image.get(),static_cast<ResolutionType>(units))==MagickFalse) return;
        RETURN->v_int=saveMetadataImage(image.get(),dest,source);
    } catch(...) {}
}
CK_DLL_SFUN(raster_file_orientation) {
    RETURN->v_int=-1;
    try {
        const auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto image=metadataImage(path);
        if(image) RETURN->v_int=MagickGetImageOrientation(image.get());
    } catch(...) {}
}
CK_DLL_SFUN(raster_file_orient) {
    RETURN->v_int=0;
    try {
        const auto source=GET_NEXT_STRING_SAFE(ARGS);
        const auto dest=GET_NEXT_STRING_SAFE(ARGS);
        auto image=metadataImage(source);
        if(!image || MagickAutoOrientImage(image.get())==MagickFalse ||
           MagickSetImageOrientation(image.get(),TopLeftOrientation)==MagickFalse) return;
        RETURN->v_int=saveMetadataImage(image.get(),dest,source);
    } catch(...) {}
}

CK_DLL_MFUN(raster_layers_load_psd) {
    RETURN->v_int=0;
    try {
        auto *state=layerState(SELF,API);
        const auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto image=makeWand();
        if(!state || !read(image.get(),path,"PSD")) return;
        const auto count=MagickGetNumberImages(image.get());
        if(count<2 || count>layerCountLimit+1) return;
        RasterLayerState staged;
        size_t bytes=0;
        // Index zero is the merged preview. The layer records are top-to-bottom.
        for(size_t index=count-1;index>0;--index) {
            if(MagickSetIteratorIndex(image.get(),index)==MagickFalse) return;
            const auto width=MagickGetImageWidth(image.get()),height=MagickGetImageHeight(image.get());
            size_t canvasWidth=0,canvasHeight=0;
            ssize_t x=0,y=0;
            if(!rasterDimensions(width,height) || width*height>(layerByteLimit-bytes)/4 ||
               MagickGetImagePage(image.get(),&canvasWidth,&canvasHeight,&x,&y)==MagickFalse ||
               !layerPosition(x) || !layerPosition(y)) return;
            RasterLayerEntry entry;
            entry.id=staged.nextId++;
            entry.x=x;
            entry.y=y;
            switch(MagickGetImageCompose(image.get())) {
                case OverCompositeOp: case SrcOverCompositeOp: entry.blendMode=0; break;
                case MultiplyCompositeOp: entry.blendMode=1; break;
                case ScreenCompositeOp: entry.blendMode=2; break;
                case OverlayCompositeOp: entry.blendMode=3; break;
                case SoftLightCompositeOp: entry.blendMode=4; break;
                case HardLightCompositeOp: entry.blendMode=5; break;
                case DifferenceCompositeOp: entry.blendMode=6; break;
                case LightenCompositeOp: entry.blendMode=9; break;
                case DarkenCompositeOp: entry.blendMode=10; break;
                case NoCompositeOp: entry.visible=false; break;
                default: return;
            }
            std::unique_ptr<char,decltype(&MagickRelinquishMemory)> label(
                MagickGetImageProperty(image.get(),"label"),MagickRelinquishMemory);
            entry.name=label?label.get():"Layer "+std::to_string(index);
            auto &pixels=entry.image.input;
            pixels.width=width;
            pixels.height=height;
            pixels.rgba.resize(width*height*4);
            if(MagickTransformImageColorspace(image.get(),sRGBColorspace)==MagickFalse ||
               MagickExportImagePixels(image.get(),0,0,width,height,"RGBA",CharPixel,pixels.rgba.data())==MagickFalse)
                return;
            bytes+=pixels.rgba.size();
            staged.layers.push_back(std::move(entry));
        }
        *state=std::move(staged);
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(raster_image_save_jpeg) {
    RETURN->v_int=0;
    try {
        auto *image=imageState(SELF,API);
        const auto dest=GET_NEXT_STRING_SAFE(ARGS);
        const auto quality=GET_NEXT_INT(ARGS),background=GET_NEXT_INT(ARGS);
        if(!image || format(dest)!="JPEG" || quality<1 || quality>100 ||
           background<0 || background>0xffffff) return;
        SequenceOutput output;
        if(image->input.render(image->controls,"JPEG",output,dest,quality,background)) {
            output.committed=true;
            RETURN->v_int=1;
        }
    } catch(...) {}
}

CK_DLL_MFUN(raster_layers_save_selection) {
    RETURN->v_int=0;
    try {
        auto *state=layerState(SELF,API);
        auto indices=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        const auto dest=GET_NEXT_STRING_SAFE(ARGS);
        if(!state || !indices || format(dest)!="PNG") return;
        const auto count=API->object->array_int_size(indices);
        if(!count || static_cast<size_t>(count)>state->layers.size()) return;
        std::vector<bool> selected(state->layers.size());
        for(int i=0;i<count;++i) {
            const auto idx=API->object->array_int_get_idx(indices,i);
            if(!layerIndex(state,idx) || state->layers[idx].group || selected[idx]) return;
            selected[idx]=true;
        }
        std::vector<LayerPlacement> leaves;
        collectLayerLeaves(*state,0,0,0,leaves,true);
        leaves.erase(std::remove_if(leaves.begin(),leaves.end(),[&](const auto &leaf){
            return !selected[leaf.index];
        }),leaves.end());
        LayerBounds bounds;
        RasterImageState image;
        if(!layerBounds(*state,leaves,bounds) ||
           !renderLayerLeaves(*state,leaves,bounds.x,bounds.y,bounds.w,bounds.h,image)) return;
        SequenceOutput output;
        if(image.input.render(image.controls,"PNG",output,dest)) {
            output.committed=true;
            RETURN->v_int=1;
        }
    } catch(...) {}
}

namespace {
const char *rasterSignature(const std::string &path) {
    std::unique_ptr<FILE,decltype(&fclose)> file(fopen(path.c_str(),"rb"),fclose);
    if(!file) return "";
    unsigned char head[12]{};
    const auto size=fread(head,1,sizeof(head),file.get());
    if(size>=8 && !memcmp(head,"\x89PNG\r\n\x1a\n",8)) return "PNG";
    if(size>=3 && !memcmp(head,"\xff\xd8\xff",3)) return "JPEG";
    if(size>=6 && (!memcmp(head,"GIF87a",6)||!memcmp(head,"GIF89a",6))) return "GIF";
    if(size>=4 && (!memcmp(head,"II\x2a\0",4)||!memcmp(head,"MM\0\x2a",4))) return "TIFF";
    if(size>=2 && !memcmp(head,"BM",2)) return "BMP";
    if(size>=12 && !memcmp(head,"RIFF",4) && !memcmp(head+8,"WEBP",4)) return "WEBP";
    if(size>=6 && !memcmp(head,"8BPS\0\1",6)) return "PSD";
    return "";
}
}
CK_DLL_SFUN(raster_file_detect) {
    const char *codec="";
    try { codec=rasterSignature(GET_NEXT_STRING_SAFE(ARGS)); } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,codec,FALSE);
}
CK_DLL_SFUN(raster_file_validate) {
    RETURN->v_int=0;
    try {
        const auto path=GET_NEXT_STRING_SAFE(ARGS);
        const auto *codec=rasterSignature(path);
        if(!*codec) return;
        auto image=makeWand();
        if(!read(image.get(),path,codec) || MagickGetExceptionType(image.get())>=WarningException ||
           MagickGetNumberImages(image.get())>1024) return;
        size_t pixels=0;
        MagickResetIterator(image.get());
        while(MagickNextImage(image.get())!=MagickFalse) {
            const auto width=MagickGetImageWidth(image.get()),height=MagickGetImageHeight(image.get());
            if(!rasterDimensions(width,height) || width*height>67108864-pixels) return;
            pixels+=width*height;
        }
        RETURN->v_int=pixels>0;
    } catch(...) {}
}

CK_DLL_QUERY(RasterIO) {
    QUERY->setname(QUERY, "RasterIO");
    QUERY->begin_class(QUERY, "RasterIO", "Object");
    QUERY->add_sfun(QUERY,raster_file_detect,"string","detectFileFormat");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_sfun(QUERY,raster_file_validate,"int","validateFile");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_sfun(QUERY,raster_file_profile_read,"int","readProfile");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","profileKind");
    QUERY->add_arg(QUERY,"int[]","bytes");
    QUERY->add_sfun(QUERY,raster_file_profile_write,"int","writeProfile");
    QUERY->add_arg(QUERY,"string","source");
    QUERY->add_arg(QUERY,"string","destination");
    QUERY->add_arg(QUERY,"int","profileKind");
    QUERY->add_arg(QUERY,"int[]","bytes");
    QUERY->add_sfun(QUERY,raster_file_resolution,"int","fileResolution");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float[]","resolution");
    QUERY->add_sfun(QUERY,raster_file_set_resolution,"int","writeFileResolution");
    QUERY->add_arg(QUERY,"string","source");
    QUERY->add_arg(QUERY,"string","destination");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"int","units");
    QUERY->add_sfun(QUERY,raster_file_orientation,"int","fileOrientation");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_sfun(QUERY,raster_file_orient,"int","autoOrientFile");
    QUERY->add_arg(QUERY,"string","source");
    QUERY->add_arg(QUERY,"string","destination");
    QUERY->add_sfun(QUERY,raster_selection_to_bytes,"int","selectionToBytes");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","source");
    QUERY->add_arg(QUERY,"int[]","destination");
    QUERY->add_sfun(QUERY,raster_selection_from_bytes,"int","selectionFromBytes");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","source");
    QUERY->add_arg(QUERY,"float[]","destination");
    QUERY->add_sfun(QUERY,raster_selection_filter,"int","filterSelection");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","source");
    QUERY->add_arg(QUERY,"float[]","destination");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_sfun(QUERY,raster_selection_copy,"int","copySelection");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","source");
    QUERY->add_arg(QUERY,"float[]","destination");
    QUERY->add_sfun(QUERY,raster_selection_shape,"int","selectShape");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","shapeWidth");
    QUERY->add_arg(QUERY,"float","shapeHeight");
    QUERY->add_arg(QUERY,"int","ellipse");
    QUERY->add_arg(QUERY,"float[]","selection");
    QUERY->add_sfun(QUERY,raster_selection_polygon,"int","selectPolygon");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","vertices");
    QUERY->add_arg(QUERY,"float[]","selection");
    QUERY->add_sfun(QUERY,raster_selection_fill,"int","fillSelection");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_arg(QUERY,"float[]","selection");
    QUERY->add_sfun(QUERY,raster_selection_boolean,"int","combineSelections");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","selectionA");
    QUERY->add_arg(QUERY,"float[]","selectionB");
    QUERY->add_arg(QUERY,"float[]","destination");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_sfun(QUERY, raster_width, "int", "width");
    QUERY->add_arg(QUERY, "string", "path");
    QUERY->add_sfun(QUERY, raster_height, "int", "height");
    QUERY->add_arg(QUERY, "string", "path");
    QUERY->add_sfun(QUERY, raster_convert, "int", "convert");
    QUERY->add_arg(QUERY, "string", "source");
    QUERY->add_arg(QUERY, "string", "destination");
    QUERY->add_sfun(QUERY,raster_animate,"int","animate");
    QUERY->add_arg(QUERY,"string","source");
    QUERY->add_arg(QUERY,"string","animationFile");
    QUERY->add_arg(QUERY,"string","outputPrefix");
    QUERY->add_arg(QUERY,"int","frameCount");
    QUERY->add_arg(QUERY,"int","fps");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"RasterCapture","Object");
    rasterCaptureOffset=QUERY->add_mvar(QUERY,"int","@rasterCaptureNative",FALSE);
    if(rasterCaptureOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,raster_capture_ctor);
    QUERY->add_dtor(QUERY,raster_capture_dtor);
    QUERY->add_mfun(QUERY,raster_capture_platform,"int","platform");
    QUERY->add_mfun(QUERY,raster_capture_supported,"int","supported");
    QUERY->add_arg(QUERY,"int","source");
    QUERY->add_mfun(QUERY,raster_capture_devices,"int","deviceCount");
    QUERY->add_arg(QUERY,"int","source");
    QUERY->add_mfun(QUERY,raster_capture_device_name,"string","deviceName");
    QUERY->add_arg(QUERY,"int","source");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_capture_camera,"int","captureCamera");
    QUERY->add_arg(QUERY,"string","name");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,raster_capture_screen_width,"int","screenWidth");
    QUERY->add_mfun(QUERY,raster_capture_screen_height,"int","screenHeight");
    QUERY->add_mfun(QUERY,raster_capture_screen,"int","captureScreen");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,raster_capture_ingest,"int","ingestFrame");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float","seconds");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,raster_capture_ready,"int","ready");
    QUERY->add_mfun(QUERY,raster_capture_width,"int","width");
    QUERY->add_mfun(QUERY,raster_capture_height,"int","height");
    QUERY->add_mfun(QUERY,raster_capture_seconds,"float","timestamp");
    QUERY->add_mfun(QUERY,raster_capture_export,"int","exportPixels");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,raster_capture_save,"int","save");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,raster_capture_clear,"void","clear");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"RasterImage","Object");
    rasterImageOffset=QUERY->add_mvar(QUERY,"int","@rasterImageNative",FALSE);
    if(rasterImageOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,raster_image_ctor);
    QUERY->add_dtor(QUERY,raster_image_dtor);
    QUERY->add_mfun(QUERY,raster_image_load,"int","load");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,raster_image_save,"int","save");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,raster_image_save_jpeg,"int","saveJPEG");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","quality");
    QUERY->add_arg(QUERY,"int","backgroundRGB");
    QUERY->add_mfun(QUERY,raster_image_loaded,"int","loaded");
    QUERY->add_mfun(QUERY,raster_image_width,"int","width");
    QUERY->add_mfun(QUERY,raster_image_height,"int","height");
    QUERY->add_mfun(QUERY,raster_image_copy,"int","copyFrom");
    QUERY->add_arg(QUERY,"RasterImage","sourceImage");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_image_clear,"void","clear");
    QUERY->add_mfun(QUERY,raster_image_reset,"void","reset");
    QUERY->add_mfun(QUERY,raster_image_get_red,"float","red");
    QUERY->add_mfun(QUERY,raster_image_set_red,"float","red");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,raster_image_get_green,"float","green");
    QUERY->add_mfun(QUERY,raster_image_set_green,"float","green");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,raster_image_get_blue,"float","blue");
    QUERY->add_mfun(QUERY,raster_image_set_blue,"float","blue");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,raster_image_get_opacity,"float","opacity");
    QUERY->add_mfun(QUERY,raster_image_set_opacity,"float","opacity");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,raster_image_get_brightness,"float","brightness");
    QUERY->add_mfun(QUERY,raster_image_set_brightness,"float","brightness");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,raster_image_create,"int","create");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,raster_image_import_capture,"int","importCapture");
    QUERY->add_arg(QUERY,"RasterCapture","capture");
    QUERY->add_mfun(QUERY,raster_image_import_pixels,"int","importPixels");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,raster_image_export_blend,"int","exportBlend");
    QUERY->add_arg(QUERY,"int[]","targetPixels");
    QUERY->add_arg(QUERY,"float","mix");
    QUERY->add_arg(QUERY,"int","backgroundRGB");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,raster_image_export_pitches,"int","exportPitches");
    QUERY->add_arg(QUERY,"int","lowPitch");
    QUERY->add_arg(QUERY,"int","highPitch");
    QUERY->add_arg(QUERY,"int","alphaThreshold");
    QUERY->add_arg(QUERY,"int","scan");
    QUERY->add_arg(QUERY,"int[]","pitches");
    QUERY->add_mfun(QUERY,raster_image_heightmap,"int","exportHeightmap");
    QUERY->add_arg(QUERY,"float[]","heights");
    QUERY->add_mfun(QUERY,raster_image_audio_samples,"int","exportAudioSamples");
    QUERY->add_arg(QUERY,"int","channels");
    QUERY->add_arg(QUERY,"float[]","samples");
    QUERY->add_mfun(QUERY,raster_image_apply_lut,"int","applyColorLUT");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"float[]","table");
    QUERY->add_mfun(QUERY,raster_image_procedural_pattern,"int","paintProcedural");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"int","iterations");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_noise,"int","paintNoise");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"int","octaves");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_transform_denoise,"int","filterTransform");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","levels");
    QUERY->add_arg(QUERY,"float","threshold");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_decorative_effect,"int","decorativeEffect");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_stylization,"int","stylizeRaster");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","step");
    QUERY->add_arg(QUERY,"int","iterations");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_artistic_effect,"int","artisticEffect");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_pixel_arithmetic,"int","pixelArithmetic");
    QUERY->add_arg(QUERY,"RasterImage","source");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","zeroPolicy");
    QUERY->add_arg(QUERY,"int","channels");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_propagate_values,"int","propagateValues");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"int","channel");
    QUERY->add_arg(QUERY,"float","threshold");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_convolve,"int","convolveRaster");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kernelWidth");
    QUERY->add_arg(QUERY,"int","kernelHeight");
    QUERY->add_arg(QUERY,"int","anchorX");
    QUERY->add_arg(QUERY,"int","anchorY");
    QUERY->add_arg(QUERY,"float[]","kernel");
    QUERY->add_arg(QUERY,"float","divisor");
    QUERY->add_arg(QUERY,"float","bias");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_arg(QUERY,"int","output");
    QUERY->add_mfun(QUERY,raster_image_morphology,"int","morphologyRaster");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"int","channel");
    QUERY->add_arg(QUERY,"float","threshold");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_edge_detection,"int","detectEdges");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"float","sigma");
    QUERY->add_arg(QUERY,"float","gain");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_arg(QUERY,"int","output");
    QUERY->add_mfun(QUERY,raster_image_noise_disturbance,"int","disturbNoise");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"float","probability");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_mfun(QUERY,raster_image_luminous_effects,"int","luminousEffect");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_lighting_shadows,"int","lightAndShadow");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_aperture_blur,"int","blurRadiusMap");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"float[]","radii");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_detail_filter,"int","filterDetail");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","stride");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_spatial_filter,"int","filterSpatial");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_mfun(QUERY,raster_image_auto_tone,"int","adjustAutoTone");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_mfun(QUERY,raster_image_chromatic,"int","adjustChroma");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_mfun(QUERY,raster_image_tonal,"int","adjustTone");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_mfun(QUERY,raster_image_retouch,"int","retouchSelection");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_arg(QUERY,"float","threshold");
    QUERY->add_mfun(QUERY,raster_image_heal,"int","healSelection");
    QUERY->add_arg(QUERY,"RasterImage","source");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","offsetX");
    QUERY->add_arg(QUERY,"int","offsetY");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"float","amount");
    QUERY->add_mfun(QUERY,raster_image_clone_selection,"int","cloneSelection");
    QUERY->add_arg(QUERY,"RasterImage","source");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_mfun(QUERY,raster_image_gradient_fill,"int","paintGradient");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"float[]","stops");
    QUERY->add_arg(QUERY,"float[]","field");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","repeatMode");
    QUERY->add_arg(QUERY,"int","reverseRamp");
    QUERY->add_arg(QUERY,"int","interpolation");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_mfun(QUERY,raster_image_pattern_fill,"int","paintPattern");
    QUERY->add_arg(QUERY,"RasterImage","tile");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_mfun(QUERY,raster_image_smudge,"int","smudgeStroke");
    QUERY->add_arg(QUERY,"float[]","coordinates");
    QUERY->add_arg(QUERY,"float","radius");
    QUERY->add_arg(QUERY,"float","strength");
    QUERY->add_arg(QUERY,"float","pickup");
    QUERY->add_mfun(QUERY,raster_image_ink_tip,"int","createInkTip");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_image_brush_dynamics,"int","brushDynamics");
    QUERY->add_arg(QUERY,"RasterImage","brush");
    QUERY->add_arg(QUERY,"float[]","stamps");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_mfun(QUERY,raster_image_brush_stroke,"int","brushStroke");
    QUERY->add_arg(QUERY,"RasterImage","brush");
    QUERY->add_arg(QUERY,"float[]","coordinates");
    QUERY->add_arg(QUERY,"float","scale");
    QUERY->add_arg(QUERY,"float","angle");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"float","spacing");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_mfun(QUERY,raster_image_paint_selection,"int","paintSelection");
    QUERY->add_arg(QUERY,"float[]","coverage");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_mfun(QUERY,raster_image_select_color,"int","selectColor");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_arg(QUERY,"int","alpha");
    QUERY->add_arg(QUERY,"int","tolerance");
    QUERY->add_arg(QUERY,"float[]","selection");
    QUERY->add_mfun(QUERY,raster_image_select_contiguous,"int","selectContiguous");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","tolerance");
    QUERY->add_arg(QUERY,"int","diagonal");
    QUERY->add_arg(QUERY,"float[]","selection");
    QUERY->add_mfun(QUERY,raster_image_extract_channel,"int","extractChannel");
    QUERY->add_arg(QUERY,"int","channel");
    QUERY->add_arg(QUERY,"int[]","values");
    QUERY->add_arg(QUERY,"int","controlled");
    QUERY->add_mfun(QUERY,raster_image_write_channel,"int","writeChannel");
    QUERY->add_arg(QUERY,"int","channel");
    QUERY->add_arg(QUERY,"int[]","values");
    QUERY->add_mfun(QUERY,raster_image_fill_channel,"int","fillChannel");
    QUERY->add_arg(QUERY,"int","channel");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,raster_image_invert_channel,"int","invertChannel");
    QUERY->add_arg(QUERY,"int","channel");
    QUERY->add_mfun(QUERY,raster_image_copy_channel,"int","copyChannel");
    QUERY->add_arg(QUERY,"int","sourceChannel");
    QUERY->add_arg(QUERY,"int","destinationChannel");
    QUERY->add_mfun(QUERY,raster_image_combine_channels,"int","combineChannels");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","redValues");
    QUERY->add_arg(QUERY,"int[]","greenValues");
    QUERY->add_arg(QUERY,"int[]","blueValues");
    QUERY->add_arg(QUERY,"int[]","alphaValues");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_image_opaque,"int","makeOpaque");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_mfun(QUERY,raster_image_color_to_alpha,"int","colorToAlpha");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_mfun(QUERY,raster_image_analysis_samples,"int","analysisSamples");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","channel");
    QUERY->add_arg(QUERY,"int","controlled");
    QUERY->add_arg(QUERY,"float[]","samples");
    QUERY->add_mfun(QUERY,raster_image_export_pixels,"int","exportPixels");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,raster_image_set_pixel,"int","setPixel");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_arg(QUERY,"int","alpha");
    QUERY->add_mfun(QUERY,raster_image_pixel,"int","pixelAt");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","channel");
    QUERY->add_mfun(QUERY,raster_image_fill,"int","fill");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_arg(QUERY,"int","alpha");
    QUERY->add_mfun(QUERY,raster_image_rect,"int","fillRect");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_arg(QUERY,"int","alpha");
    QUERY->add_mfun(QUERY,raster_image_line,"int","line");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","x2");
    QUERY->add_arg(QUERY,"int","y2");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_arg(QUERY,"int","alpha");
    QUERY->add_mfun(QUERY,raster_image_circle,"int","fillCircle");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","radius");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_arg(QUERY,"int","alpha");
    QUERY->add_mfun(QUERY,raster_image_canvas,"int","resizeCanvas");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","offsetX");
    QUERY->add_arg(QUERY,"int","offsetY");
    QUERY->add_mfun(QUERY,raster_image_trim_alpha,"int","trimAlpha");
    QUERY->add_arg(QUERY,"int","threshold");
    QUERY->add_mfun(QUERY,raster_image_trim_color,"int","trimColor");
    QUERY->add_arg(QUERY,"int","red");
    QUERY->add_arg(QUERY,"int","green");
    QUERY->add_arg(QUERY,"int","blue");
    QUERY->add_arg(QUERY,"int","alpha");
    QUERY->add_arg(QUERY,"int","tolerance");
    QUERY->add_mfun(QUERY,raster_image_thumbnail,"int","thumbnail");
    QUERY->add_arg(QUERY,"RasterImage","destination");
    QUERY->add_arg(QUERY,"int","maxWidth");
    QUERY->add_arg(QUERY,"int","maxHeight");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_image_crop,"int","crop");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,raster_image_resize,"int","resize");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,raster_image_warp_matrix,"int","warpMatrix");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","inverseMatrix");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_mfun(QUERY,raster_image_optical_distortion,"int","distortOptics");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_mfun(QUERY,raster_image_geometric_distortion,"int","distortGeometry");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_mfun(QUERY,raster_image_recursive_composite,"int","recursiveComposite");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","iterations");
    QUERY->add_arg(QUERY,"float[]","matrix");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_mfun(QUERY,raster_image_paper_composite,"int","paperComposite");
    QUERY->add_arg(QUERY,"int","tile");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"float","shift");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_mfun(QUERY,raster_image_advanced_remap,"int","advancedRemap");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"int","iterations");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_mfun(QUERY,raster_image_coordinate_map,"int","mapCoordinates");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","coordinates");
    QUERY->add_arg(QUERY,"int","relative");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_mfun(QUERY,raster_image_project_texture,"int","projectTexture");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","kind");
    QUERY->add_arg(QUERY,"float[]","parameters");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_mfun(QUERY,raster_image_warp_displacement,"int","warpDisplacement");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"float[]","displacements");
    QUERY->add_arg(QUERY,"int","filter");
    QUERY->add_arg(QUERY,"int","border");
    QUERY->add_mfun(QUERY,raster_image_dissolve,"int","compositeDissolve");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_mfun(QUERY,raster_image_composite_mode,"int","compositeMode");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_mfun(QUERY,raster_image_composite,"int","composite");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_arg(QUERY,"float","opacity");
    if(!QUERY->end_class(QUERY))return FALSE;
    QUERY->begin_class(QUERY,"RasterLUT","Object");
    rasterLutOffset=QUERY->add_mvar(QUERY,"int","@rasterLutNative",FALSE);
    if(rasterLutOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,raster_lut_ctor);
    QUERY->add_dtor(QUERY,raster_lut_dtor);
    QUERY->add_mfun(QUERY,raster_lut_load,"int","load");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,raster_lut_set,"int","set");
    QUERY->add_arg(QUERY,"int","dimension");
    QUERY->add_arg(QUERY,"int","size");
    QUERY->add_arg(QUERY,"float[]","rgb");
    QUERY->add_mfun(QUERY,raster_lut_apply,"int","apply");
    QUERY->add_arg(QUERY,"RasterImage","image");
    QUERY->add_arg(QUERY,"float[]","coverage");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"RasterLayers","Object");
    rasterLayerOffset=QUERY->add_mvar(QUERY,"int","@rasterLayerNative",FALSE);
    if(rasterLayerOffset==CK_INVALID_OFFSET)return FALSE;
    QUERY->add_mfun(QUERY,raster_layers_load_psd,"int","loadPSD");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,raster_layers_save_selection,"int","saveSelectionPNG");
    QUERY->add_arg(QUERY,"int[]","indices");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_ctor(QUERY,raster_layers_ctor);
    QUERY->add_dtor(QUERY,raster_layers_dtor);
    QUERY->add_mfun(QUERY,raster_layers_count,"int","layerCount");
    QUERY->add_mfun(QUERY,raster_layers_add,"int","addLayer");
    QUERY->add_arg(QUERY,"RasterImage","sourceImage");
    QUERY->add_arg(QUERY,"string","layerName");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_mfun(QUERY,raster_layers_duplicate,"int","duplicateLayer");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_remove,"int","removeLayer");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_move,"int","moveLayer");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","targetIndex");
    QUERY->add_mfun(QUERY,raster_layers_name,"string","layerName");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_rename,"int","setLayerName");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_mfun(QUERY,raster_layers_visible,"int","layerVisible");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_set_visible,"int","setLayerVisible");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,raster_layers_locked,"int","layerLocked");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_set_locked,"int","setLayerLocked");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,raster_layers_position,"int","layerPosition");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int[]","coordinates");
    QUERY->add_mfun(QUERY,raster_layers_set_position,"int","setLayerPosition");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_mfun(QUERY,raster_layers_get_image,"int","getLayerImage");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"RasterImage","destination");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_set_image,"int","setLayerImage");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"RasterImage","sourceImage");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_configure_effect,"int","configureLayerEffect");
    QUERY->add_arg(QUERY,"int","layer");
    QUERY->add_arg(QUERY,"int","effect");
    QUERY->add_arg(QUERY,"float","gain");
    QUERY->add_arg(QUERY,"float","offset");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_mfun(QUERY,raster_layers_enable_effect,"int","enableLayerEffect");
    QUERY->add_arg(QUERY,"int","layer");
    QUERY->add_arg(QUERY,"int","effect");
    QUERY->add_arg(QUERY,"int","enabled");
    QUERY->add_mfun(QUERY,raster_layers_move_effect,"int","moveLayerEffect");
    QUERY->add_arg(QUERY,"int","layer");
    QUERY->add_arg(QUERY,"int","fromIndex");
    QUERY->add_arg(QUERY,"int","toIndex");
    QUERY->add_mfun(QUERY,raster_layers_remove_effect,"int","removeLayerEffect");
    QUERY->add_arg(QUERY,"int","layer");
    QUERY->add_arg(QUERY,"int","effect");
    QUERY->add_mfun(QUERY,raster_layers_mask_effect,"int","maskLayerEffect");
    QUERY->add_arg(QUERY,"int","layer");
    QUERY->add_arg(QUERY,"int","effect");
    QUERY->add_arg(QUERY,"float[]","mask");
    QUERY->add_mfun(QUERY,raster_layers_apply_effects,"int","applyLayerEffects");
    QUERY->add_arg(QUERY,"int","layer");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_add_group,"int","addGroup");
    QUERY->add_arg(QUERY,"string","groupName");
    QUERY->add_arg(QUERY,"int","parentIndex");
    QUERY->add_mfun(QUERY,raster_layers_is_group,"int","isGroup");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_parent,"int","layerParent");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_set_parent,"int","setLayerParent");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","parentIndex");
    QUERY->add_mfun(QUERY,raster_layers_child_count,"int","childCount");
    QUERY->add_arg(QUERY,"int","parentIndex");
    QUERY->add_mfun(QUERY,raster_layers_child_at,"int","childAt");
    QUERY->add_arg(QUERY,"int","parentIndex");
    QUERY->add_arg(QUERY,"int","ordinal");
    QUERY->add_mfun(QUERY,raster_layers_effective_visible,"int","effectiveVisible");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_effective_locked,"int","effectiveLocked");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_world_position,"int","worldPosition");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int[]","coordinates");
    QUERY->add_mfun(QUERY,raster_layers_bounds,"int","layerBounds");
    QUERY->add_arg(QUERY,"int","visibleOnly");
    QUERY->add_arg(QUERY,"int[]","bounds");
    QUERY->add_mfun(QUERY,raster_layers_render,"int","render");
    QUERY->add_arg(QUERY,"RasterImage","destination");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_render_fit,"int","renderFit");
    QUERY->add_arg(QUERY,"RasterImage","destination");
    QUERY->add_arg(QUERY,"int[]","origin");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_merge_group,"int","mergeGroup");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_flatten,"int","flatten");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_duplicate_group,"int","duplicateGroup");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_merge_visible,"int","mergeVisible");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_blend_mode,"int","layerBlendMode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_set_blend_mode,"int","setLayerBlendMode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_mfun(QUERY,raster_layers_opacity,"float","layerOpacity");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_set_opacity,"int","setLayerOpacity");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_mfun(QUERY,raster_layers_seed,"int","layerDissolveSeed");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_set_seed,"int","setLayerDissolveSeed");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","seed");
    QUERY->add_mfun(QUERY,raster_layers_mask_create,"int","createMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_mask_import,"int","importMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_mask_export,"int","exportMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_mfun(QUERY,raster_layers_mask_from_alpha,"int","maskFromAlpha");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_mask_copy,"int","copyMask");
    QUERY->add_arg(QUERY,"int","sourceIndex");
    QUERY->add_arg(QUERY,"int","destinationIndex");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,raster_layers_mask_invert,"int","invertMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_mask_remove,"int","removeMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_mask_enabled,"int","maskEnabled");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_layers_mask_set_enabled,"int","setMaskEnabled");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","enabled");
    QUERY->add_mfun(QUERY,raster_layers_mask_apply,"int","applyMask");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","overwrite");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"RasterSequence","Object");
    rasterSequenceOffset=QUERY->add_mvar(QUERY,"int","@rasterSequenceNative",FALSE);
    if(rasterSequenceOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,raster_sequence_ctor);
    QUERY->add_dtor(QUERY,raster_sequence_dtor);
    QUERY->add_mfun(QUERY,raster_sequence_count,"int","count");
    QUERY->add_mfun(QUERY,raster_sequence_delay,"int","delayMs");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,raster_sequence_clear,"void","clear");
    QUERY->add_mfun(QUERY,raster_sequence_append,"int","append");
    QUERY->add_arg(QUERY,"RasterImage","image");
    QUERY->add_arg(QUERY,"int","delayMs");
    QUERY->add_mfun(QUERY,raster_sequence_page,"int","page");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"RasterImage","result");
    QUERY->add_mfun(QUERY,raster_sequence_load,"int","load");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,raster_sequence_save,"int","save");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","compression");
    return QUERY->end_class(QUERY);
}
