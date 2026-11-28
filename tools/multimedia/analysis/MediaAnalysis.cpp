#include "chuck_dl.h"
#include <algorithm>
#include <array>
#include <cmath>
#include <limits>
#include <vector>
#include <filesystem>
#include <chrono>
#include <string>
#include <cstdint>
#include <new>
#include <map>
namespace {
using Arr=Chuck_DL_Api::ArrayFloat;
using IntArr=Chuck_DL_Api::ArrayInt;
double nanValue(){return std::numeric_limits<double>::quiet_NaN();}
bool readValues(CK_DL_API API,Arr a,std::vector<double>&v){
    if(!a)return false;
    auto n=API->object->array_float_size(a);
    if(n<=0||n>4194304)return false;
    v.resize(n);
    for(t_CKINT i=0;i<n;i++){v[i]=API->object->array_float_get_idx(a,i);if(!std::isfinite(v[i]))return false;}
    return true;
}
}
CK_DLL_SFUN(stats_summary){
    RETURN->v_int=0;
    try{
        auto a=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto sample=GET_NEXT_INT(ARGS);
        auto out=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        std::vector<double> v;
        if(!out||API->object->array_float_size(out)!=4||(sample!=0&&sample!=1)||!readValues(API,a,v)||(sample&&v.size()<2))return;
        long double mean=0,m2=0;size_t n=0;
        for(double x:v){long double d=x-mean;mean+=d/++n;m2+=d*(x-mean);}
        auto mm=std::minmax_element(v.begin(),v.end());
        double r[4]={static_cast<double>(mean),static_cast<double>(std::sqrt(std::max(0.0L,m2/(n-sample)))),*mm.first,*mm.second};
        for(double x:r)if(!std::isfinite(x))return;
        for(int i=0;i<4;i++)API->object->array_float_set_idx(out,i,r[i]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(stats_percentile){
    RETURN->v_float=nanValue();
    try{
        auto a=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto p=GET_NEXT_FLOAT(ARGS);
        std::vector<double> v;
        if(!std::isfinite(p)||p<0||p>100||!readValues(API,a,v))return;
        std::sort(v.begin(),v.end());
        double k=(v.size()-1)*(p/100.0);size_t i=static_cast<size_t>(k),j=std::min(i+1,v.size()-1);
        double u=k-i;RETURN->v_float=v[i]*(1-u)+v[j]*u;
    }catch(...){}
}
CK_DLL_SFUN(stats_count){
    RETURN->v_int=-1;
    try{
        auto a=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto lo=GET_NEXT_FLOAT(ARGS),hi=GET_NEXT_FLOAT(ARGS);
        std::vector<double> v;
        if(!std::isfinite(lo)||!std::isfinite(hi)||lo>hi||!readValues(API,a,v))return;
        RETURN->v_int=std::count_if(v.begin(),v.end(),[&](double x){return x>=lo&&x<=hi;});
    }catch(...){}
}
CK_DLL_SFUN(stats_histogram){
    RETURN->v_int=0;
    try{
        auto a=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto lo=GET_NEXT_FLOAT(ARGS),hi=GET_NEXT_FLOAT(ARGS);
        auto out=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        std::vector<double> v;
        if(!out||!std::isfinite(lo)||!std::isfinite(hi)||lo>=hi||!std::isfinite(hi-lo)||!readValues(API,a,v))return;
        auto bins=API->object->array_int_size(out);if(bins<1||bins>65536)return;
        std::vector<t_CKINT> counts(bins,0);
        for(double x:v)if(x>=lo&&x<=hi){
            size_t i=x==hi?bins-1:std::min(static_cast<size_t>((x-lo)/(hi-lo)*bins),static_cast<size_t>(bins-1));
            counts[i]++;
        }
        for(t_CKINT i=0;i<bins;i++)API->object->array_int_set_idx(out,i,counts[i]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(stats_compare){
    RETURN->v_int=0;
    try{
        auto a=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto b=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto out=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        std::vector<double> x,y;
        if(!out||API->object->array_float_size(out)!=2||!readValues(API,a,x)||!readValues(API,b,y)||x.size()!=y.size())return;
        long double mae=0,mse=0;
        for(size_t i=0;i<x.size();i++){long double d=static_cast<long double>(x[i])-y[i];mae+=std::abs(d)/x.size();mse+=d*d/x.size();}
        double a1=mae,a2=mse;if(!std::isfinite(a1)||!std::isfinite(a2))return;
        API->object->array_float_set_idx(out,0,a1);API->object->array_float_set_idx(out,1,a2);RETURN->v_int=1;
    }catch(...){}
}
namespace {
double srgbDecode(double v){return v<=0.04045?v/12.92:std::pow((v+0.055)/1.055,2.4);}
double srgbEncode(double v){return v<=0.0031308?12.92*v:1.055*std::pow(v,1.0/2.4)-0.055;}
bool unit(double v){return std::isfinite(v)&&v>=0&&v<=1;}
double hueWrap(double v){v=std::fmod(v,360.0);return v<0?v+360:v;}
double labF(double v){constexpr double d=6.0/29;return v>d*d*d?std::cbrt(v):v/(3*d*d)+4.0/29;}
double labInv(double v){constexpr double d=6.0/29;return v>d?v*v*v:3*d*d*(v-4.0/29);}
bool colorConvert(int source,int dest,const double in[3],double out[3]){
    for(int i=0;i<3;i++)if(!std::isfinite(in[i]))return false;
    double r=0,g=0,b=0;
    if(source==0||source==1){
        if(!unit(in[0])||!unit(in[1])||!unit(in[2]))return false;
        r=in[0];g=in[1];b=in[2];
        if(source==1){r=srgbEncode(r);g=srgbEncode(g);b=srgbEncode(b);}
    }else if(source==2||source==3){
        if(!unit(in[1])||!unit(in[2]))return false;
        double h=hueWrap(in[0])/60,s=in[1],v=in[2];
        double c=source==2?v*s:(1-std::abs(2*v-1))*s;
        double x=c*(1-std::abs(std::fmod(h,2.0)-1)),m=source==2?v-c:v-c/2;
        if(h<1){r=c;g=x;}else if(h<2){r=x;g=c;}else if(h<3){g=c;b=x;}
        else if(h<4){g=x;b=c;}else if(h<5){r=x;b=c;}else{r=c;b=x;}
        r+=m;g+=m;b+=m;
    }else if(source==4||source==5){
        double L=in[0],a=in[1],bb=in[2];
        if(L<0||L>100)return false;
        if(source==5){if(a<0)return false;double h=hueWrap(bb)*std::acos(-1.0)/180;bb=a*std::sin(h);a*=std::cos(h);}
        // Direct Lab/LCH conversion preserves out-of-sRGB colors.
        if(dest==4||dest==5){
            out[0]=L;out[1]=dest==4?a:std::hypot(a,bb);
            out[2]=dest==4?bb:(out[1]==0?0:hueWrap(std::atan2(bb,a)*180/std::acos(-1.0)));
            return std::isfinite(out[1])&&std::isfinite(out[2]);
        }
        double fy=(L+16)/116,xx=0.95047*labInv(fy+a/500),yy=labInv(fy),zz=1.08883*labInv(fy-bb/200);
        double lr=3.2404542*xx-1.5371385*yy-0.4985314*zz;
        double lg=-0.9692660*xx+1.8760108*yy+0.0415560*zz;
        double lb=0.0556434*xx-0.2040259*yy+1.0572252*zz;
        if(!std::isfinite(lr)||!std::isfinite(lg)||!std::isfinite(lb))return false;
        r=srgbEncode(std::clamp(lr,0.0,1.0));g=srgbEncode(std::clamp(lg,0.0,1.0));b=srgbEncode(std::clamp(lb,0.0,1.0));
    }else return false;
    r=std::clamp(r,0.0,1.0);g=std::clamp(g,0.0,1.0);b=std::clamp(b,0.0,1.0);
    if(dest==0){out[0]=r;out[1]=g;out[2]=b;}
    else if(dest==1){out[0]=srgbDecode(r);out[1]=srgbDecode(g);out[2]=srgbDecode(b);}
    else if(dest==2||dest==3){
        double maxv=std::max({r,g,b}),minv=std::min({r,g,b}),d=maxv-minv,h=0,l=(maxv+minv)/2;
        if(d>0){if(maxv==r)h=(g-b)/d;else if(maxv==g)h=(b-r)/d+2;else h=(r-g)/d+4;}
        out[0]=hueWrap(h*60);out[1]=d==0?0:(dest==2?d/maxv:d/(1-std::abs(2*l-1)));out[2]=dest==2?maxv:l;
        out[1]=std::clamp(out[1],0.0,1.0);
    }else if(dest==4||dest==5){
        double lr=srgbDecode(r),lg=srgbDecode(g),lb=srgbDecode(b);
        double fx=labF((0.4124564*lr+0.3575761*lg+0.1804375*lb)/0.95047);
        double fy=labF(0.2126729*lr+0.7151522*lg+0.0721750*lb);
        double fz=labF((0.0193339*lr+0.1191920*lg+0.9503041*lb)/1.08883);
        double a=500*(fx-fy),bb=200*(fy-fz);
        out[0]=std::clamp(116*fy-16,0.0,100.0);out[1]=dest==4?a:std::hypot(a,bb);
        out[2]=dest==4?bb:(out[1]==0?0:hueWrap(std::atan2(bb,a)*180/std::acos(-1.0)));
    }else if(dest==6){out[0]=out[1]=out[2]=srgbEncode(std::clamp(0.2126*srgbDecode(r)+0.7152*srgbDecode(g)+0.0722*srgbDecode(b),0.0,1.0));}
    else return false;
    return std::isfinite(out[0])&&std::isfinite(out[1])&&std::isfinite(out[2]);
}
}
CK_DLL_SFUN(color_convert){
    RETURN->v_int=0;
    auto source=GET_NEXT_INT(ARGS),dest=GET_NEXT_INT(ARGS);
    auto input=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
    auto output=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
    if(!input||!output||source<0||source>5||dest<0||dest>6||
       API->object->array_float_size(input)!=3||API->object->array_float_size(output)!=3)return;
    double in[3],out[3];for(int i=0;i<3;i++)in[i]=API->object->array_float_get_idx(input,i);
    if(!colorConvert(static_cast<int>(source),static_cast<int>(dest),in,out))return;
    for(int i=0;i<3;i++)API->object->array_float_set_idx(output,i,out[i]);
    RETURN->v_int=1;
}

namespace {
bool indexedDimensions(t_CKINT w,t_CKINT h){return w>0&&h>0&&w<=4096&&h<=4096&&w*h<=4194304;}
using PaletteEntry=std::array<int,4>;
bool readPalette(CK_DL_API API,IntArr input,std::vector<PaletteEntry>&p){
    if(!input)return false;
    auto n=API->object->array_int_size(input);
    if(n<4||n>1024||n%4)return false;
    p.resize(n/4);
    for(t_CKINT i=0;i<n;i++){
        auto v=API->object->array_int_get_idx(input,i);
        if(v<0||v>255)return false;
        p[i/4][i%4]=static_cast<int>(v);
    }
    return true;
}
size_t nearestColor(const std::vector<PaletteEntry>&p,const double rgba[4]){
    double best=std::numeric_limits<double>::infinity();size_t idx=0;
    for(size_t i=0;i<p.size();i++){
        double d=0;
        for(int c=0;c<4;c++){double e=rgba[c]-p[i][c];d+=e*e;}
        if(d<best){best=d;idx=i;}
    }
    return idx;
}
}
CK_DLL_SFUN(palette_encode){
    RETURN->v_int=0;
    try{
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto pixels=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        auto colors=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        auto mode=GET_NEXT_INT(ARGS);
        auto output=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        std::vector<PaletteEntry> p;
        if(!indexedDimensions(w,h)||!pixels||!output||mode<0||mode>1||!readPalette(API,colors,p))return;
        size_t n=static_cast<size_t>(w)*h;
        if(API->object->array_int_size(pixels)!=static_cast<t_CKINT>(4*n)||
           API->object->array_int_size(output)!=static_cast<t_CKINT>(n))return;
        std::vector<PaletteEntry> input(n);
        for(size_t i=0;i<n;i++)for(int c=0;c<4;c++){
            auto v=API->object->array_int_get_idx(pixels,i*4+c);
            if(v<0||v>255)return;
            input[i][c]=static_cast<int>(v);
        }
        std::vector<t_CKINT> result(n);
        // Floyd-Steinberg, left-to-right, RGB error only; alpha remains categorical input.
        std::vector<std::array<double,3>> row(static_cast<size_t>(w)+2),next(row.size());
        for(size_t y=0;y<static_cast<size_t>(h);y++){
            for(size_t x=0;x<static_cast<size_t>(w);x++){
                size_t i=y*w+x;double rgba[4];
                for(int c=0;c<4;c++)rgba[c]=std::clamp(static_cast<double>(input[i][c])+(mode&&c<3?row[x+1][c]:0.0),0.0,255.0);
                size_t k=nearestColor(p,rgba);result[i]=static_cast<t_CKINT>(k);
                if(mode)for(int c=0;c<3;c++){
                    double e=rgba[c]-p[k][c];
                    row[x+2][c]+=e*7/16;next[x][c]+=e*3/16;
                    next[x+1][c]+=e*5/16;next[x+2][c]+=e/16;
                }
            }
            row.swap(next);std::fill(next.begin(),next.end(),std::array<double,3>{});
        }
        for(size_t i=0;i<n;i++)API->object->array_int_set_idx(output,i,result[i]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(palette_decode){
    RETURN->v_int=0;
    try{
        auto indices=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        auto colors=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        auto output=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        std::vector<PaletteEntry> p;
        if(!indices||!output||!readPalette(API,colors,p))return;
        auto n=API->object->array_int_size(indices);
        if(n<1||n>4194304||API->object->array_int_size(output)!=n*4)return;
        std::vector<t_CKINT> result(static_cast<size_t>(n)*4);
        for(t_CKINT i=0;i<n;i++){
            auto k=API->object->array_int_get_idx(indices,i);
            if(k<0||static_cast<size_t>(k)>=p.size())return;
            for(int c=0;c<4;c++)result[i*4+c]=p[k][c];
        }
        for(size_t i=0;i<result.size();i++)API->object->array_int_set_idx(output,i,result[i]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(palette_reorder){
    RETURN->v_int=0;
    try{
        auto indices=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        auto colors=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        auto order=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        std::vector<PaletteEntry> p;
        if(!indices||!colors||!order||indices==colors||order==colors||order==indices||
           !readPalette(API,colors,p)||API->object->array_int_size(order)!=static_cast<t_CKINT>(p.size()))return;
        auto n=API->object->array_int_size(indices);
        if(n<1||n>4194304)return;
        std::vector<int> inverse(p.size(),-1);std::vector<PaletteEntry> reordered(p.size());
        for(size_t i=0;i<p.size();i++){
            auto k=API->object->array_int_get_idx(order,i);
            if(k<0||static_cast<size_t>(k)>=p.size()||inverse[k]>=0)return;
            inverse[k]=static_cast<int>(i);reordered[i]=p[k];
        }
        std::vector<t_CKINT> remapped(n);
        for(t_CKINT i=0;i<n;i++){
            auto k=API->object->array_int_get_idx(indices,i);
            if(k<0||static_cast<size_t>(k)>=p.size())return;
            remapped[i]=inverse[k];
        }
        for(size_t i=0;i<p.size();i++)for(int c=0;c<4;c++)API->object->array_int_set_idx(colors,i*4+c,reordered[i][c]);
        for(t_CKINT i=0;i<n;i++)API->object->array_int_set_idx(indices,i,remapped[i]);
        RETURN->v_int=1;
    }catch(...){}
}

namespace {
bool curveRead(CK_DL_API API,Arr knots,Arr ordinates,t_CKINT mode,std::vector<double>&xs,std::vector<double>&ys){
    if(mode<0||mode>2||!knots||!ordinates)return false;
    auto n=API->object->array_float_size(knots);
    if(n<2||n>65536||API->object->array_float_size(ordinates)!=n)return false;
    if(!readValues(API,knots,xs)||!readValues(API,ordinates,ys))return false;
    for(size_t i=1;i<xs.size();i++)
        if(xs[i]<=xs[i-1]||!std::isfinite(xs[i]-xs[i-1]))return false;
    return true;
}
double curveEvaluate(const std::vector<double>&xs,const std::vector<double>&ys,double v,t_CKINT mode){
    if(!std::isfinite(v))return nanValue();
    if(v<=xs.front())return ys.front();
    if(v>=xs.back())return ys.back();
    size_t j=static_cast<size_t>(std::upper_bound(xs.begin(),xs.end(),v)-xs.begin());
    size_t i=j-1;
    if(mode==0)return ys[i];
    double t=(v-xs[i])/(xs[j]-xs[i]);
    if(mode==2)t=t*t*(3-2*t);
    return ys[i]*(1-t)+ys[j]*t;
}
}
CK_DLL_SFUN(curve_evaluate){
    RETURN->v_float=nanValue();
    try{
        auto knots=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto ordinates=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto v=GET_NEXT_FLOAT(ARGS);
        auto mode=GET_NEXT_INT(ARGS);
        std::vector<double> xs,ys;
        if(!curveRead(API,knots,ordinates,mode,xs,ys))return;
        RETURN->v_float=curveEvaluate(xs,ys,v,mode);
    }catch(...){}
}
CK_DLL_SFUN(curve_apply){
    RETURN->v_int=0;
    try{
        auto knots=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto ordinates=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto values=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto mode=GET_NEXT_INT(ARGS);
        auto output=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        std::vector<double> xs,ys,v;
        if(!output||!curveRead(API,knots,ordinates,mode,xs,ys)||!readValues(API,values,v)||
           API->object->array_float_size(output)!=static_cast<t_CKINT>(v.size()))return;
        for(auto &sampleValue:v){sampleValue=curveEvaluate(xs,ys,sampleValue,mode);if(!std::isfinite(sampleValue))return;}
        for(size_t i=0;i<v.size();i++)API->object->array_float_set_idx(output,i,v[i]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(curve_lut){
    RETURN->v_int=0;
    try{
        auto knots=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto ordinates=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto lo=GET_NEXT_FLOAT(ARGS),hi=GET_NEXT_FLOAT(ARGS);
        auto mode=GET_NEXT_INT(ARGS);
        auto output=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        std::vector<double> xs,ys;
        if(!output||!std::isfinite(lo)||!std::isfinite(hi)||lo>=hi||!std::isfinite(hi-lo)||
           !curveRead(API,knots,ordinates,mode,xs,ys))return;
        auto n=API->object->array_float_size(output);
        if(n<2||n>4194304)return;
        std::vector<double> v(n);
        for(t_CKINT i=0;i<n;i++){
            double t=static_cast<double>(i)/(n-1);
            v[i]=curveEvaluate(xs,ys,i==n-1?hi:lo+(hi-lo)*t,mode);
            if(!std::isfinite(v[i]))return;
        }
        for(t_CKINT i=0;i<n;i++)API->object->array_float_set_idx(output,i,v[i]);
        RETURN->v_int=1;
    }catch(...){}
}

CK_DLL_SFUN(gradient_sample){
    RETURN->v_int=0;
    try{
        auto knots=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto colors=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto position=GET_NEXT_FLOAT(ARGS);
        auto mode=GET_NEXT_INT(ARGS);
        auto output=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        std::vector<double> xs,rgba;
        if(!output||API->object->array_float_size(output)!=4||!std::isfinite(position)||
           mode<0||mode>2||!readValues(API,knots,xs)||xs.size()<2||xs.size()>65536||
           !readValues(API,colors,rgba)||rgba.size()!=4*xs.size())return;
        for(size_t i=0;i<xs.size();i++)
            if(!unit(xs[i])||(i&&xs[i]<=xs[i-1]))return;
        for(double v:rgba)if(!unit(v))return;
        size_t a=0,b=0;double t=0;
        if(position>=xs.back())a=b=xs.size()-1;
        else if(position>xs.front()){
            b=static_cast<size_t>(std::upper_bound(xs.begin(),xs.end(),position)-xs.begin());a=b-1;
            if(mode)t=(position-xs[a])/(xs[b]-xs[a]);
            if(mode==2)t=t*t*(3-2*t);
        }
        double alpha=rgba[4*a+3]*(1-t)+rgba[4*b+3]*t;
        double result[4]={0,0,0,alpha};
        for(int c=0;c<3;c++)if(alpha>0)
            result[c]=std::clamp((rgba[4*a+c]*rgba[4*a+3]*(1-t)+rgba[4*b+c]*rgba[4*b+3]*t)/alpha,0.0,1.0);
        for(int c=0;c<4;c++)API->object->array_float_set_idx(output,c,result[c]);
        RETURN->v_int=1;
    }catch(...){}
}
namespace {
namespace fs=std::filesystem;
// Explicit file-level backup/restore, not session serialization.
// Refuse symlinks and non-regular files; stage on the destination filesystem.
bool copyMediaFile(const std::string &source,const std::string &destination,t_CKINT overwrite){
    if(source.empty()||destination.empty()||(overwrite!=0&&overwrite!=1))return false;
    fs::path src=fs::u8path(source),dst=fs::u8path(destination);
    std::error_code ec;
    if(!fs::is_regular_file(fs::symlink_status(src,ec))||ec)return false;
    auto dstStatus=fs::symlink_status(dst,ec);
    if(ec&&ec!=std::errc::no_such_file_or_directory)return false;
    ec.clear();
    if(fs::exists(dstStatus)){
        if(!overwrite||!fs::is_regular_file(dstStatus)||fs::equivalent(src,dst,ec)||ec)return false;
    }else if(dstStatus.type()!=fs::file_type::not_found)return false;
    auto parent=dst.parent_path();if(parent.empty())parent=".";
    // A private staging directory prevents accidental truncation of an existing file.
    fs::path staging;
    for(unsigned attempt=0;attempt<128;attempt++){
        auto id=std::chrono::steady_clock::now().time_since_epoch().count();
        staging=parent/(".media-copy-"+std::to_string(id)+"-"+std::to_string(attempt));
        ec.clear();
        if(fs::create_directory(staging,ec))break;
        if(ec&&ec!=std::errc::file_exists)return false;
        staging.clear();
    }
    if(staging.empty())return false;
    struct Cleanup{fs::path p;~Cleanup(){std::error_code e;fs::remove_all(p,e);}} cleanup{staging};
    auto staged=staging/"payload";
    if(!fs::copy_file(src,staged,fs::copy_options::none,ec)||ec)return false;
    // For no-overwrite use atomic exclusive hard-link creation, not a check-then-rename.
    if(!overwrite){fs::create_hard_link(staged,dst,ec);return !ec;}
    // C++17 rename replaces a regular destination where supported; failure preserves it.
    auto current=fs::symlink_status(dst,ec);
    if(ec&&ec!=std::errc::no_such_file_or_directory)return false;
    if(fs::exists(current)&&!fs::is_regular_file(current))return false;
    ec.clear();fs::rename(staged,dst,ec);return !ec;
}
}
CK_DLL_SFUN(media_file_copy){
    RETURN->v_int=0;
    try{
        auto source=GET_NEXT_STRING_SAFE(ARGS);
        auto destination=GET_NEXT_STRING_SAFE(ARGS);
        auto overwrite=GET_NEXT_INT(ARGS);
        RETURN->v_int=copyMediaFile(source,destination,overwrite)?1:0;
    }catch(...){}
}
CK_DLL_SFUN(media_file_exists){
    RETURN->v_int=0;
    try{
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(path.empty())return;
        std::error_code ec;
        RETURN->v_int=fs::is_regular_file(fs::symlink_status(fs::u8path(path),ec))&&!ec;
    }catch(...){}
}

namespace {
struct CachedValues{t_CKINT revision;std::vector<double> values;};
struct MediaCacheState{
    size_t limit=1048576,used=0;
    std::map<std::string,CachedValues> entries;
};
t_CKUINT cacheOffset=0;
MediaCacheState *cacheState(Chuck_Object *self,CK_DL_API API){
    return reinterpret_cast<MediaCacheState*>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,cacheOffset)));
}
}
CK_DLL_CTOR(cache_ctor){
    OBJ_MEMBER_UINT(SELF,cacheOffset)=reinterpret_cast<uintptr_t>(new(std::nothrow) MediaCacheState);
}
CK_DLL_DTOR(cache_dtor){
    delete cacheState(SELF,API);OBJ_MEMBER_UINT(SELF,cacheOffset)=0;
}
CK_DLL_MFUN(cache_limit){
    RETURN->v_int=0;
    auto *p=cacheState(SELF,API);auto limit=GET_NEXT_INT(ARGS);
    if(!p||limit<1||limit>4194304||static_cast<size_t>(limit)<p->used)return;
    p->limit=static_cast<size_t>(limit);RETURN->v_int=1;
}
CK_DLL_MFUN(cache_put){
    RETURN->v_int=0;
    try{
        auto *p=cacheState(SELF,API);auto key=GET_NEXT_STRING_SAFE(ARGS);
        auto revision=GET_NEXT_INT(ARGS);
        auto values=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto overwrite=GET_NEXT_INT(ARGS);
        if(!p||key.empty()||key.size()>256||revision<0||(overwrite!=0&&overwrite!=1)||!values)return;
        auto it=p->entries.find(key);
        if(it!=p->entries.end()&&!overwrite)return;
        if(it==p->entries.end()&&p->entries.size()>=4096)return;
        size_t previous=it==p->entries.end()?0:it->second.values.size();
        auto n=API->object->array_float_size(values);
        if(n<1||static_cast<size_t>(n)>p->limit-(p->used-previous))return;
        std::vector<double> data;
        if(!readValues(API,values,data))return;
        p->entries.insert_or_assign(key,CachedValues{revision,std::move(data)});
        p->used=p->used-previous+static_cast<size_t>(n);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(cache_size){
    RETURN->v_int=-1;
    try{
        auto *p=cacheState(SELF,API);auto key=GET_NEXT_STRING_SAFE(ARGS);auto revision=GET_NEXT_INT(ARGS);
        if(!p)return;
        auto it=p->entries.find(key);
        if(it!=p->entries.end()&&it->second.revision==revision)RETURN->v_int=static_cast<t_CKINT>(it->second.values.size());
    }catch(...){}
}
CK_DLL_MFUN(cache_get){
    RETURN->v_int=0;
    try{
        auto *p=cacheState(SELF,API);auto key=GET_NEXT_STRING_SAFE(ARGS);auto revision=GET_NEXT_INT(ARGS);
        auto output=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        if(!p||!output)return;
        auto it=p->entries.find(key);
        if(it==p->entries.end()||it->second.revision!=revision||
           API->object->array_float_size(output)!=static_cast<t_CKINT>(it->second.values.size()))return;
        for(size_t i=0;i<it->second.values.size();i++)API->object->array_float_set_idx(output,i,it->second.values[i]);
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(cache_remove){
    RETURN->v_int=0;
    try{
        auto *p=cacheState(SELF,API);auto key=GET_NEXT_STRING_SAFE(ARGS);if(!p)return;
        auto it=p->entries.find(key);if(it==p->entries.end())return;
        p->used-=it->second.values.size();p->entries.erase(it);RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(cache_used){auto *p=cacheState(SELF,API);RETURN->v_int=p?static_cast<t_CKINT>(p->used):-1;}
CK_DLL_MFUN(cache_count){auto *p=cacheState(SELF,API);RETURN->v_int=p?static_cast<t_CKINT>(p->entries.size()):-1;}
CK_DLL_MFUN(cache_clear){if(auto *p=cacheState(SELF,API)){p->entries.clear();p->used=0;}}
// Validation of caller-owned buffers and indexed relationships.
CK_DLL_SFUN(validate_samples){
    RETURN->v_int=0;
    try{
        auto a=reinterpret_cast<Arr>(GET_NEXT_OBJECT(ARGS));
        auto low=GET_NEXT_FLOAT(ARGS),high=GET_NEXT_FLOAT(ARGS);
        if(!a||!std::isfinite(low)||!std::isfinite(high)||low>high)return;
        auto n=API->object->array_float_size(a);
        if(n<1||n>4194304)return;
        for(t_CKINT i=0;i<n;i++){
            auto v=API->object->array_float_get_idx(a,i);
            if(!std::isfinite(v)||v<low||v>high)return;
        }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(validate_indices){
    RETURN->v_int=0;
    try{
        auto a=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        auto bound=GET_NEXT_INT(ARGS);
        if(!a||bound<1)return;
        auto n=API->object->array_int_size(a);
        if(n<0||n>4194304)return;
        for(t_CKINT i=0;i<n;i++){
            auto v=API->object->array_int_get_idx(a,i);
            if(v<0||v>=bound)return;
        }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_SFUN(validate_layout){
    RETURN->v_int=0;
    auto count=GET_NEXT_INT(ARGS),stride=GET_NEXT_INT(ARGS),length=GET_NEXT_INT(ARGS);
    if(count<0||stride<=0||length<0||length%stride!=0)return;
    RETURN->v_int=(length/stride==count);
}
CK_DLL_SFUN(validate_parents){
    RETURN->v_int=0;
    try{
        auto a=reinterpret_cast<IntArr>(GET_NEXT_OBJECT(ARGS));
        if(!a)return;
        auto n=API->object->array_int_size(a);
        if(n<0||n>4194304)return;
        std::vector<t_CKINT> parents(n);
        std::vector<unsigned char> marks(n,0);
        for(t_CKINT i=0;i<n;i++){
            auto p=API->object->array_int_get_idx(a,i);
            if(p< -1||p>=n||p==i)return;
            parents[i]=p;
        }
        for(t_CKINT i=0;i<n;i++){
            t_CKINT k=i;
            while(k!=-1&&marks[k]==0){marks[k]=1;k=parents[k];}
            if(k!=-1&&marks[k]==1)return;
            k=i;
            while(k!=-1&&marks[k]==1){marks[k]=2;k=parents[k];}
        }
        RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_QUERY(MediaAnalysis){
    QUERY->setname(QUERY,"MediaAnalysis");
    QUERY->begin_class(QUERY,"MediaAnalysis","Object");
    QUERY->add_sfun(QUERY,stats_summary,"int","summary");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_arg(QUERY,"int","sample");
    QUERY->add_arg(QUERY,"float[]","result");
    QUERY->add_sfun(QUERY,stats_percentile,"float","percentile");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_arg(QUERY,"float","percent");
    QUERY->add_sfun(QUERY,stats_count,"int","countRange");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_arg(QUERY,"float","low");
    QUERY->add_arg(QUERY,"float","high");
    QUERY->add_sfun(QUERY,stats_histogram,"int","histogram");
    QUERY->add_arg(QUERY,"float[]","values");
    QUERY->add_arg(QUERY,"float","low");
    QUERY->add_arg(QUERY,"float","high");
    QUERY->add_arg(QUERY,"int[]","bins");
    QUERY->add_sfun(QUERY,stats_compare,"int","compare");
    QUERY->add_arg(QUERY,"float[]","first");
    QUERY->add_arg(QUERY,"float[]","other");
    QUERY->add_arg(QUERY,"float[]","result");
    if(!QUERY->end_class(QUERY))return FALSE;
    QUERY->begin_class(QUERY,"MediaColor","Object");
    QUERY->add_sfun(QUERY,color_convert,"int","convertColor");
    QUERY->add_arg(QUERY,"int","sourceSpace");
    QUERY->add_arg(QUERY,"int","destinationSpace");
    QUERY->add_arg(QUERY,"float[]","inputColor");
    QUERY->add_arg(QUERY,"float[]","outputColor");
    if(!QUERY->end_class(QUERY))return FALSE;
    QUERY->begin_class(QUERY,"MediaPalette","Object");
    QUERY->add_sfun(QUERY,palette_encode,"int","encodeIndexed");
    QUERY->add_arg(QUERY,"int","imageWidth");
    QUERY->add_arg(QUERY,"int","imageHeight");
    QUERY->add_arg(QUERY,"int[]","rgbaPixels");
    QUERY->add_arg(QUERY,"int[]","paletteColors");
    QUERY->add_arg(QUERY,"int","ditherMode");
    QUERY->add_arg(QUERY,"int[]","outputIndices");
    QUERY->add_sfun(QUERY,palette_decode,"int","decodeIndexed");
    QUERY->add_arg(QUERY,"int[]","inputIndices");
    QUERY->add_arg(QUERY,"int[]","paletteColors");
    QUERY->add_arg(QUERY,"int[]","outputPixels");
    QUERY->add_sfun(QUERY,palette_reorder,"int","reorderPalette");
    QUERY->add_arg(QUERY,"int[]","imageIndices");
    QUERY->add_arg(QUERY,"int[]","paletteColors");
    QUERY->add_arg(QUERY,"int[]","newOrder");
    if(!QUERY->end_class(QUERY))return FALSE;
    QUERY->begin_class(QUERY,"MediaCurve","Object");
    QUERY->add_sfun(QUERY,curve_evaluate,"float","evaluate");
    QUERY->add_arg(QUERY,"float[]","inputKnots");
    QUERY->add_arg(QUERY,"float[]","outputKnots");
    QUERY->add_arg(QUERY,"float","inputValue");
    QUERY->add_arg(QUERY,"int","interpolationMode");
    QUERY->add_sfun(QUERY,curve_apply,"int","apply");
    QUERY->add_arg(QUERY,"float[]","inputKnots");
    QUERY->add_arg(QUERY,"float[]","outputKnots");
    QUERY->add_arg(QUERY,"float[]","inputValues");
    QUERY->add_arg(QUERY,"int","interpolationMode");
    QUERY->add_arg(QUERY,"float[]","outputValues");
    QUERY->add_sfun(QUERY,curve_lut,"int","buildLUT");
    QUERY->add_arg(QUERY,"float[]","inputKnots");
    QUERY->add_arg(QUERY,"float[]","outputKnots");
    QUERY->add_arg(QUERY,"float","rangeLow");
    QUERY->add_arg(QUERY,"float","rangeHigh");
    QUERY->add_arg(QUERY,"int","interpolationMode");
    QUERY->add_arg(QUERY,"float[]","outputValues");
    if(!QUERY->end_class(QUERY))return FALSE;
    QUERY->begin_class(QUERY,"MediaGradient","Object");
    QUERY->add_sfun(QUERY,gradient_sample,"int","sampleColor");
    QUERY->add_arg(QUERY,"float[]","stopPositions");
    QUERY->add_arg(QUERY,"float[]","stopColors");
    QUERY->add_arg(QUERY,"float","samplePosition");
    QUERY->add_arg(QUERY,"int","interpolationMode");
    QUERY->add_arg(QUERY,"float[]","outputColor");
    if(!QUERY->end_class(QUERY))return FALSE;
    QUERY->begin_class(QUERY,"MediaFileState","Object");
    QUERY->add_sfun(QUERY,media_file_copy,"int","backup");
    QUERY->add_arg(QUERY,"string","sourcePath");
    QUERY->add_arg(QUERY,"string","backupPath");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_sfun(QUERY,media_file_copy,"int","restore");
    QUERY->add_arg(QUERY,"string","backupPath");
    QUERY->add_arg(QUERY,"string","destinationPath");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_sfun(QUERY,media_file_exists,"int","regularFile");
    QUERY->add_arg(QUERY,"string","filePath");
    if(!QUERY->end_class(QUERY))return FALSE;
    QUERY->begin_class(QUERY,"MediaValueCache","Object");
    cacheOffset=QUERY->add_mvar(QUERY,"int","@mediaValueCacheNative",FALSE);
    if(cacheOffset==CK_INVALID_OFFSET)return FALSE;
    QUERY->add_ctor(QUERY,cache_ctor);
    QUERY->add_dtor(QUERY,cache_dtor);
    QUERY->add_mfun(QUERY,cache_limit,"int","setLimit");
    QUERY->add_arg(QUERY,"int","sampleLimit");
    QUERY->add_mfun(QUERY,cache_put,"int","store");
    QUERY->add_arg(QUERY,"string","cacheKey");
    QUERY->add_arg(QUERY,"int","revisionId");
    QUERY->add_arg(QUERY,"float[]","inputValues");
    QUERY->add_arg(QUERY,"int","overwrite");
    QUERY->add_mfun(QUERY,cache_size,"int","valueCount");
    QUERY->add_arg(QUERY,"string","cacheKey");
    QUERY->add_arg(QUERY,"int","revisionId");
    QUERY->add_mfun(QUERY,cache_get,"int","retrieve");
    QUERY->add_arg(QUERY,"string","cacheKey");
    QUERY->add_arg(QUERY,"int","revisionId");
    QUERY->add_arg(QUERY,"float[]","outputValues");
    QUERY->add_mfun(QUERY,cache_remove,"int","invalidate");
    QUERY->add_arg(QUERY,"string","cacheKey");
    QUERY->add_mfun(QUERY,cache_used,"int","usedSamples");
    QUERY->add_mfun(QUERY,cache_count,"int","entryCount");
    QUERY->add_mfun(QUERY,cache_clear,"void","clear");
    if(!QUERY->end_class(QUERY))return FALSE;
    QUERY->begin_class(QUERY,"MediaValidation","Object");
    QUERY->add_sfun(QUERY,validate_samples,"int","samplesInRange");
    QUERY->add_arg(QUERY,"float[]","inputValues");
    QUERY->add_arg(QUERY,"float","rangeLow");
    QUERY->add_arg(QUERY,"float","rangeHigh");
    QUERY->add_sfun(QUERY,validate_indices,"int","validIndices");
    QUERY->add_arg(QUERY,"int[]","inputIndices");
    QUERY->add_arg(QUERY,"int","elementCount");
    QUERY->add_sfun(QUERY,validate_layout,"int","validLayout");
    QUERY->add_arg(QUERY,"int","recordCount");
    QUERY->add_arg(QUERY,"int","recordStride");
    QUERY->add_arg(QUERY,"int","bufferLength");
    QUERY->add_sfun(QUERY,validate_parents,"int","validHierarchy");
    QUERY->add_arg(QUERY,"int[]","parentIndices");
    return QUERY->end_class(QUERY);
}
