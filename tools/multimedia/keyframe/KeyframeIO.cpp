#include "chuck_dl.h"
#include "keyframe.h"
#include <limits>
#include <cstdint>
#include <new>
CK_DLL_SFUN(kf_valid) {
    RETURN->v_int=0;
    try { keyframes::Curve c; RETURN->v_int=keyframes::load(GET_NEXT_STRING_SAFE(ARGS),c); } catch(...) {}
}
CK_DLL_SFUN(kf_count) {
    RETURN->v_int=-1;
    try { keyframes::Curve c; if(keyframes::load(GET_NEXT_STRING_SAFE(ARGS),c)) RETURN->v_int=c.keys.size(); } catch(...) {}
}
CK_DLL_SFUN(kf_value) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    try {
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto t=GET_NEXT_FLOAT(ARGS);
        keyframes::Curve c;
        double v;
        if(keyframes::load(path,c)&&c.sample(t,v)) RETURN->v_float=v;
    } catch(...) {}
}
CK_DLL_SFUN(kf_interpolate) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    try {
        auto a=GET_NEXT_FLOAT(ARGS), b=GET_NEXT_FLOAT(ARGS), u=GET_NEXT_FLOAT(ARGS);
        auto name=GET_NEXT_STRING_SAFE(ARGS);
        keyframes::Mode m;
        double v;
        if(keyframes::mode(name,m)&&keyframes::interpolate(a,b,u,m,v)) RETURN->v_float=v;
    } catch(...) {}
}

namespace {
t_CKUINT curveOffset=0;
keyframes::Curve *curve(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<keyframes::Curve *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,curveOffset)));
}
}
CK_DLL_CTOR(curve_ctor) {
    static_assert(sizeof(t_CKUINT)>=sizeof(uintptr_t),"ChucK integer must hold native pointer");
    OBJ_MEMBER_UINT(SELF,curveOffset)=0;
    auto *p=new(std::nothrow) keyframes::Curve;
    OBJ_MEMBER_UINT(SELF,curveOffset)=reinterpret_cast<uintptr_t>(p);
}
CK_DLL_DTOR(curve_dtor) {
    delete curve(SELF,API);
    OBJ_MEMBER_UINT(SELF,curveOffset)=0;
}
CK_DLL_MFUN(curve_load) {
    RETURN->v_int=0;
    try {
        auto *c=curve(SELF,API);
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(c && keyframes::load(path,*c)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(curve_add) {
    RETURN->v_int=0;
    try {
        auto *c=curve(SELF,API);
        auto time=GET_NEXT_FLOAT(ARGS),value=GET_NEXT_FLOAT(ARGS);
        auto name=GET_NEXT_STRING_SAFE(ARGS);
        keyframes::Mode m;
        if(c && keyframes::mode(name,m) && c->append(time,value,m)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(curve_clear) {
    if(auto *c=curve(SELF,API)) c->keys.clear();
}
CK_DLL_MFUN(curve_count) {
    auto *c=curve(SELF,API);
    RETURN->v_int=c?static_cast<t_CKINT>(c->keys.size()):-1;
}
CK_DLL_MFUN(curve_value) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto *c=curve(SELF,API);
    double v;
    if(c && c->sample(GET_NEXT_FLOAT(ARGS),v)) RETURN->v_float=v;
}
CK_DLL_MFUN(curve_set) {
    RETURN->v_int=0;
    try {
        auto *c=curve(SELF,API);
        auto index=GET_NEXT_INT(ARGS);
        auto time=GET_NEXT_FLOAT(ARGS),value=GET_NEXT_FLOAT(ARGS);
        auto name=GET_NEXT_STRING_SAFE(ARGS);
        keyframes::Mode m;
        if(!c || index<0 || static_cast<size_t>(index)>=c->keys.size() ||
           !std::isfinite(time) || time<0 || time>1e12 || !std::isfinite(value) ||
           !keyframes::mode(name,m)) return;
        size_t i=static_cast<size_t>(index);
        if((i>0 && time<=c->keys[i-1].time) ||
           (i+1<c->keys.size() && time>=c->keys[i+1].time)) return;
        c->keys[i].time=time; c->keys[i].value=value; c->keys[i].outgoing=m;
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(curve_remove) {
    RETURN->v_int=0;
    auto *c=curve(SELF,API);
    auto i=GET_NEXT_INT(ARGS);
    if(c && i>=0 && static_cast<size_t>(i)<c->keys.size()) {
        c->keys.erase(c->keys.begin()+i);
        RETURN->v_int=1;
    }
}


namespace {
bool key_index(keyframes::Curve *c,t_CKINT i) {
    return c && i>=0 && static_cast<size_t>(i)<c->keys.size();
}
bool insert_key(keyframes::Curve &c,keyframes::Key k) {
    if(c.keys.size()>=100000 || !std::isfinite(k.time) || k.time<0 || k.time>1e12 || !std::isfinite(k.value)) return false;
    auto it=std::lower_bound(c.keys.begin(),c.keys.end(),k.time,
        [](const keyframes::Key &a,double t){return a.time<t;});
    if(it!=c.keys.end() && it->time==k.time) return false;
    c.keys.insert(it,k);
    return true;
}
}
CK_DLL_MFUN(curve_insert) {
    RETURN->v_int=0;
    try {
        auto *c=curve(SELF,API);
        auto t=GET_NEXT_FLOAT(ARGS),v=GET_NEXT_FLOAT(ARGS);
        auto name=GET_NEXT_STRING_SAFE(ARGS);
        keyframes::Mode m;
        if(c && keyframes::mode(name,m)) RETURN->v_int=insert_key(*c,{t,v,m});
    } catch(...) {}
}
CK_DLL_MFUN(curve_duplicate) {
    RETURN->v_int=0;
    try {
        auto *c=curve(SELF,API);
        auto i=GET_NEXT_INT(ARGS);
        auto t=GET_NEXT_FLOAT(ARGS);
        if(!key_index(c,i)) return;
        auto k=c->keys[i]; k.time=t;
        RETURN->v_int=insert_key(*c,k);
    } catch(...) {}
}
CK_DLL_MFUN(curve_move) {
    RETURN->v_int=0;
    auto *c=curve(SELF,API);
    auto i=GET_NEXT_INT(ARGS);
    auto t=GET_NEXT_FLOAT(ARGS);
    if(!key_index(c,i) || !std::isfinite(t) || t<0 || t>1e12) return;
    if(c->keys[i].time==t) { RETURN->v_int=1; return; }
    auto it=std::lower_bound(c->keys.begin(),c->keys.end(),t,
        [](const keyframes::Key &a,double v){return a.time<v;});
    if(it!=c->keys.end() && it->time==t) return;
    auto k=c->keys[i]; k.time=t;
    auto j=it-c->keys.begin();
    c->keys.erase(c->keys.begin()+i);
    if(j>i) --j;
    c->keys.insert(c->keys.begin()+j,k);
    RETURN->v_int=1;
}
CK_DLL_MFUN(curve_key_time) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto *c=curve(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(key_index(c,i)) RETURN->v_float=c->keys[i].time;
}
CK_DLL_MFUN(curve_key_value) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto *c=curve(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(key_index(c,i)) RETURN->v_float=c->keys[i].value;
}
CK_DLL_MFUN(curve_key_mode) {
    RETURN->v_int=-1;
    auto *c=curve(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(key_index(c,i)) RETURN->v_int=static_cast<t_CKINT>(c->keys[i].outgoing);
}
CK_DLL_MFUN(curve_copy) {
    RETURN->v_int=0;
    try {
        auto *c=curve(SELF,API);
        auto *source=GET_NEXT_OBJECT(ARGS);
        if(!c || !source) return;
        auto *other=curve(source,API);
        if(!other) return;
        if(c!=other) { auto keys=other->keys; c->keys.swap(keys); }
        RETURN->v_int=1;
    } catch(...) {}
}


CK_DLL_SFUN(kf_bezier) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto a=GET_NEXT_FLOAT(ARGS),b=GET_NEXT_FLOAT(ARGS),u=GET_NEXT_FLOAT(ARGS);
    auto x1=GET_NEXT_FLOAT(ARGS),y1=GET_NEXT_FLOAT(ARGS),x2=GET_NEXT_FLOAT(ARGS),y2=GET_NEXT_FLOAT(ARGS);
    double v;
    if(keyframes::bezier(a,b,u,x1,y1,x2,y2,v)) RETURN->v_float=v;
}
CK_DLL_MFUN(curve_handle_set) {
    RETURN->v_int=0;
    auto *c=curve(SELF,API); auto i=GET_NEXT_INT(ARGS),side=GET_NEXT_INT(ARGS);
    auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
    if(!key_index(c,i)||(side!=0&&side!=1)||!keyframes::validHandle(x,y)) return;
    auto &h=side==0?c->keys[i].enter:c->keys[i].exit;
    h={x,y,true}; RETURN->v_int=1;
}
CK_DLL_MFUN(curve_handle_clear) {
    RETURN->v_int=0;
    auto *c=curve(SELF,API); auto i=GET_NEXT_INT(ARGS),side=GET_NEXT_INT(ARGS);
    if(!key_index(c,i)||(side!=0&&side!=1)) return;
    auto &h=side==0?c->keys[i].enter:c->keys[i].exit;
    h={}; RETURN->v_int=1;
}
CK_DLL_MFUN(curve_handle_active) {
    RETURN->v_int=-1;
    auto *c=curve(SELF,API); auto i=GET_NEXT_INT(ARGS),side=GET_NEXT_INT(ARGS);
    if(!key_index(c,i)||(side!=0&&side!=1)) return;
    RETURN->v_int=(side==0?c->keys[i].enter:c->keys[i].exit).active;
}
CK_DLL_MFUN(curve_handle_coordinate) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto *c=curve(SELF,API); auto i=GET_NEXT_INT(ARGS),side=GET_NEXT_INT(ARGS),axis=GET_NEXT_INT(ARGS);
    if(!key_index(c,i)||(side!=0&&side!=1)||(axis!=0&&axis!=1)) return;
    auto h=side==0?c->keys[i].enter:c->keys[i].exit;
    if(h.active) RETURN->v_float=axis==0?h.x:h.y;
}


CK_DLL_SFUN(control_map) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto v=GET_NEXT_FLOAT(ARGS),lo=GET_NEXT_FLOAT(ARGS),hi=GET_NEXT_FLOAT(ARGS);
    auto a=GET_NEXT_FLOAT(ARGS),b=GET_NEXT_FLOAT(ARGS);
    auto clamp=GET_NEXT_INT(ARGS);
    if(!std::isfinite(v)||!std::isfinite(lo)||!std::isfinite(hi)||lo>=hi||
       !std::isfinite(a)||!std::isfinite(b)||(clamp!=0&&clamp!=1)) return;
    if(clamp) v=std::max(lo,std::min(hi,v));
    // Scale first to avoid overflowing the source interval.
    double scale=std::max(std::abs(lo),std::abs(hi));
    double span=hi/scale-lo/scale;
    double u=(v/scale-lo/scale)/span;
    if(!std::isfinite(u)) return;
    double r=u==0?a:u==1?b:(1-u)*a+u*b;
    if(std::isfinite(r)) RETURN->v_float=r;
}
CK_DLL_SFUN(control_quantize) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto v=GET_NEXT_FLOAT(ARGS),step=GET_NEXT_FLOAT(ARGS),origin=GET_NEXT_FLOAT(ARGS);
    if(!std::isfinite(v)||!std::isfinite(step)||step<=0||!std::isfinite(origin)) return;
    double r=std::round((v-origin)/step)*step+origin;
    if(std::isfinite(r)) RETURN->v_float=r;
}
CK_DLL_SFUN(control_gate) {
    RETURN->v_int=-1;
    auto v=GET_NEXT_FLOAT(ARGS),threshold=GET_NEXT_FLOAT(ARGS);
    if(std::isfinite(v)&&std::isfinite(threshold)) RETURN->v_int=v>=threshold;
}
CK_DLL_SFUN(control_select) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto flag=GET_NEXT_INT(ARGS);
    auto a=GET_NEXT_FLOAT(ARGS),b=GET_NEXT_FLOAT(ARGS);
    if((flag==0||flag==1)&&std::isfinite(a)&&std::isfinite(b)) RETURN->v_float=flag?b:a;
}


namespace {
double envelope_held(double t,double attack,double decay,double sustain) {
    if(t<attack) return t/attack;
    t-=attack;
    if(t<decay) { double u=t/decay; return (1-u)+u*sustain; }
    return sustain;
}
}
CK_DLL_SFUN(control_adsr) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto t=GET_NEXT_FLOAT(ARGS),a=GET_NEXT_FLOAT(ARGS),d=GET_NEXT_FLOAT(ARGS);
    auto s=GET_NEXT_FLOAT(ARGS),r=GET_NEXT_FLOAT(ARGS),off=GET_NEXT_FLOAT(ARGS);
    if(!std::isfinite(t)||!std::isfinite(a)||!std::isfinite(d)||
       !std::isfinite(s)||!std::isfinite(r)||!std::isfinite(off)||
       a<0||d<0||r<0||off<0||s<0||s>1) return;
    if(t<0){RETURN->v_float=0;return;}
    if(t<off){RETURN->v_float=envelope_held(t,a,d,s);return;}
    double elapsed=t-off;
    if(r==0||elapsed>=r){RETURN->v_float=0;return;}
    RETURN->v_float=envelope_held(off,a,d,s)*(1-elapsed/r);
}
CK_DLL_SFUN(control_time_transform) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto t=GET_NEXT_FLOAT(ARGS),origin=GET_NEXT_FLOAT(ARGS);
    auto rate=GET_NEXT_FLOAT(ARGS),offset=GET_NEXT_FLOAT(ARGS);
    if(!std::isfinite(t)||!std::isfinite(origin)||!std::isfinite(rate)||!std::isfinite(offset))return;
    double v=rate==0?offset:std::fma(t-origin,rate,offset);
    if(std::isfinite(v)) RETURN->v_float=v;
}


namespace {
using ControlArray=Chuck_DL_Api::ArrayFloat;
struct MultiCurve {
    std::vector<keyframes::Curve> channels;
};
t_CKUINT multiOffset=0;
MultiCurve *multi(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<MultiCurve *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,multiOffset)));
}
bool channel_index(MultiCurve *c,t_CKINT i) {
    return c&&i>=0&&static_cast<size_t>(i)<c->channels.size();
}
}
CK_DLL_CTOR(multi_ctor) {
    OBJ_MEMBER_UINT(SELF,multiOffset)=reinterpret_cast<uintptr_t>(new(std::nothrow) MultiCurve);
}
CK_DLL_DTOR(multi_dtor) {
    delete multi(SELF,API);
    OBJ_MEMBER_UINT(SELF,multiOffset)=0;
}
CK_DLL_MFUN(multi_configure) {
    RETURN->v_int=0;
    try {
        auto *c=multi(SELF,API); auto n=GET_NEXT_INT(ARGS);
        if(!c||n<1||n>64) return;
        std::vector<keyframes::Curve> candidate(static_cast<size_t>(n));
        c->channels.swap(candidate); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(multi_dimension) {
    auto *c=multi(SELF,API);
    RETURN->v_int=c?static_cast<t_CKINT>(c->channels.size()):-1;
}
CK_DLL_MFUN(multi_set) {
    RETURN->v_int=0;
    try {
        auto *c=multi(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto *source=GET_NEXT_OBJECT(ARGS);
        if(!channel_index(c,i)||!source) return;
        auto *p=curve(source,API);
        if(!p||p->keys.empty()) return;
        auto candidate=p->keys;
        c->channels[i].keys.swap(candidate); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(multi_get) {
    RETURN->v_int=0;
    try {
        auto *c=multi(SELF,API); auto i=GET_NEXT_INT(ARGS);
        auto *target=GET_NEXT_OBJECT(ARGS);
        if(!channel_index(c,i)||!target||c->channels[i].keys.empty()) return;
        auto *p=curve(target,API); if(!p) return;
        auto candidate=c->channels[i].keys;
        p->keys.swap(candidate); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(multi_clear_channel) {
    RETURN->v_int=0;
    auto *c=multi(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(!channel_index(c,i)) return;
    c->channels[i].keys.clear(); RETURN->v_int=1;
}
CK_DLL_MFUN(multi_sample) {
    RETURN->v_int=0;
    try {
        auto *c=multi(SELF,API); auto t=GET_NEXT_FLOAT(ARGS);
        auto out=reinterpret_cast<ControlArray>(GET_NEXT_OBJECT(ARGS));
        if(!c||!out||c->channels.empty()||!std::isfinite(t)||
           API->object->array_float_size(out)!=static_cast<t_CKINT>(c->channels.size())) return;
        double values[64];
        for(size_t i=0;i<c->channels.size();i++)
            if(!c->channels[i].sample(t,values[i])) return;
        for(size_t i=0;i<c->channels.size();i++)
            API->object->array_float_set_idx(out,i,values[i]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(multi_value) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto *c=multi(SELF,API); auto i=GET_NEXT_INT(ARGS); auto t=GET_NEXT_FLOAT(ARGS);
    double v;
    if(channel_index(c,i)&&c->channels[i].sample(t,v)) RETURN->v_float=v;
}


namespace {
struct MotionPath {
    size_t dim=0;
    std::vector<double> points, distances;
};
t_CKUINT pathOffset=0;
MotionPath *motion_path(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<MotionPath *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,pathOffset)));
}
}
CK_DLL_CTOR(path_ctor) {
    OBJ_MEMBER_UINT(SELF,pathOffset)=reinterpret_cast<uintptr_t>(new(std::nothrow) MotionPath);
}
CK_DLL_DTOR(path_dtor) {
    delete motion_path(SELF,API); OBJ_MEMBER_UINT(SELF,pathOffset)=0;
}
CK_DLL_MFUN(path_set) {
    RETURN->v_int=0;
    try {
        auto *p=motion_path(SELF,API);
        auto d=GET_NEXT_INT(ARGS);
        auto input=reinterpret_cast<ControlArray>(GET_NEXT_OBJECT(ARGS));
        if(!p||!input||(d!=2&&d!=3))return;
        auto n=API->object->array_float_size(input);
        if(n<2*d||n%d||n/d>100000)return;
        MotionPath next; next.dim=d; next.points.resize(n);
        next.distances.resize(n/d,0.0);
        for(t_CKINT i=0;i<n;i++){
            double x=API->object->array_float_get_idx(input,i);
            if(!std::isfinite(x))return;
            next.points[i]=x;
        }
        for(size_t i=1;i<next.distances.size();i++){
            double length=0;
            for(size_t j=0;j<next.dim;j++)
                length=std::hypot(length,next.points[i*d+j]-next.points[(i-1)*d+j]);
            double sum=next.distances[i-1]+length;
            if(!std::isfinite(sum))return;
            next.distances[i]=sum;
        }
        *p=std::move(next); RETURN->v_int=1;
    }catch(...){}
}
CK_DLL_MFUN(path_length) {
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto *p=motion_path(SELF,API);
    if(p&&!p->distances.empty())RETURN->v_float=p->distances.back();
}
CK_DLL_MFUN(path_count) {
    auto *p=motion_path(SELF,API);
    RETURN->v_int=p?static_cast<t_CKINT>(p->distances.size()):-1;
}
CK_DLL_MFUN(path_sample) {
    RETURN->v_int=0;
    auto *p=motion_path(SELF,API);
    auto u=GET_NEXT_FLOAT(ARGS);
    auto mode=GET_NEXT_INT(ARGS);
    auto out=reinterpret_cast<ControlArray>(GET_NEXT_OBJECT(ARGS));
    if(!p||p->distances.empty()||!out||!std::isfinite(u)||(mode!=0&&mode!=1)||
       API->object->array_float_size(out)!=static_cast<t_CKINT>(p->dim))return;
    size_t n=p->distances.size(), i=0;
    double w=0;
    if(u>=1){i=n-2;w=1;}
    else if(u>0){
        if(mode==0){
            double t=u*(n-1);
            i=std::min(static_cast<size_t>(t),n-2);w=t-i;
        }else if(p->distances.back()>0){
            double t=u*p->distances.back();
            auto it=std::upper_bound(p->distances.begin(),p->distances.end(),t);
            if(it==p->distances.end()){i=n-2;w=1;}
            else{
                i=static_cast<size_t>(it-p->distances.begin()-1);
                w=(t-p->distances[i])/(p->distances[i+1]-p->distances[i]);
            }
        }
    }
    double values[3];
    for(size_t j=0;j<p->dim;j++){
        if(!keyframes::interpolate(p->points[i*p->dim+j],p->points[(i+1)*p->dim+j],w,keyframes::Mode::Linear,values[j]))return;
    }
    for(size_t j=0;j<p->dim;j++)API->object->array_float_set_idx(out,j,values[j]);
    RETURN->v_int=1;
}


namespace {
struct AnimationClip {
    double start,duration,offset,rate;
};
struct AnimationSequence {
    std::vector<AnimationClip> clips;
};
t_CKUINT sequenceOffset=0;
AnimationSequence *sequence(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<AnimationSequence *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,sequenceOffset)));
}
bool valid_clip(const AnimationClip &c) {
    return std::isfinite(c.start)&&c.start>=0&&std::isfinite(c.duration)&&c.duration>0&&
        std::isfinite(c.offset)&&std::isfinite(c.rate)&&std::isfinite(c.start+c.duration)&&
        c.start+c.duration>c.start&&std::isfinite(std::fma(c.duration,c.rate,c.offset));
}
bool clip_index(AnimationSequence *s,t_CKINT i){
    return s&&i>=0&&static_cast<size_t>(i)<s->clips.size();
}
bool clip_active(const AnimationClip &c,double t){
    return std::isfinite(t)&&t>=c.start&&t<c.start+c.duration;
}
}
CK_DLL_CTOR(sequence_ctor){
    OBJ_MEMBER_UINT(SELF,sequenceOffset)=reinterpret_cast<uintptr_t>(new(std::nothrow) AnimationSequence);
}
CK_DLL_DTOR(sequence_dtor){
    delete sequence(SELF,API); OBJ_MEMBER_UINT(SELF,sequenceOffset)=0;
}
CK_DLL_MFUN(sequence_add){
    RETURN->v_int=-1;
    try{
        auto *s=sequence(SELF,API);
        AnimationClip c{GET_NEXT_FLOAT(ARGS),GET_NEXT_FLOAT(ARGS),GET_NEXT_FLOAT(ARGS),GET_NEXT_FLOAT(ARGS)};
        if(!s||s->clips.size()>=100000||!valid_clip(c))return;
        s->clips.push_back(c);RETURN->v_int=s->clips.size()-1;
    }catch(...){}
}
CK_DLL_MFUN(sequence_set){
    RETURN->v_int=0;
    auto *s=sequence(SELF,API); auto i=GET_NEXT_INT(ARGS);
    AnimationClip c{GET_NEXT_FLOAT(ARGS),GET_NEXT_FLOAT(ARGS),GET_NEXT_FLOAT(ARGS),GET_NEXT_FLOAT(ARGS)};
    if(!clip_index(s,i)||!valid_clip(c))return;
    s->clips[i]=c;RETURN->v_int=1;
}
CK_DLL_MFUN(sequence_duplicate){
    RETURN->v_int=-1;
    try{
        auto *s=sequence(SELF,API); auto i=GET_NEXT_INT(ARGS); auto start=GET_NEXT_FLOAT(ARGS);
        if(!clip_index(s,i)||s->clips.size()>=100000)return;
        auto c=s->clips[i];c.start=start;
        if(!valid_clip(c))return;
        s->clips.push_back(c);RETURN->v_int=s->clips.size()-1;
    }catch(...){}
}
CK_DLL_MFUN(sequence_remove){
    RETURN->v_int=0;auto *s=sequence(SELF,API);auto i=GET_NEXT_INT(ARGS);
    if(!clip_index(s,i))return;
    s->clips.erase(s->clips.begin()+i);RETURN->v_int=1;
}
CK_DLL_MFUN(sequence_count){
    auto *s=sequence(SELF,API);RETURN->v_int=s?static_cast<t_CKINT>(s->clips.size()):-1;
}
CK_DLL_MFUN(sequence_active){
    RETURN->v_int=0;auto *s=sequence(SELF,API);auto i=GET_NEXT_INT(ARGS);auto t=GET_NEXT_FLOAT(ARGS);
    if(clip_index(s,i))RETURN->v_int=clip_active(s->clips[i],t);
}
CK_DLL_MFUN(sequence_time){
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto *s=sequence(SELF,API);auto i=GET_NEXT_INT(ARGS);auto t=GET_NEXT_FLOAT(ARGS);
    if(!clip_index(s,i)||!clip_active(s->clips[i],t))return;
    const auto &c=s->clips[i];double v=std::fma(t-c.start,c.rate,c.offset);
    if(std::isfinite(v))RETURN->v_float=v;
}
CK_DLL_MFUN(sequence_duration){
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    auto *s=sequence(SELF,API);if(!s)return;
    double end=0;for(const auto &c:s->clips)end=std::max(end,c.start+c.duration);
    RETURN->v_float=end;
}
CK_DLL_MFUN(sequence_clear){
    if(auto *s=sequence(SELF,API))s->clips.clear();
}

CK_DLL_QUERY(KeyframeIO) {
    QUERY->setname(QUERY,"KeyframeIO");
    QUERY->begin_class(QUERY,"KeyframeIO","Object");
    QUERY->add_sfun(QUERY,kf_valid,"int","valid");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_sfun(QUERY,kf_count,"int","count");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_sfun(QUERY,kf_value,"float","valueAt");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_sfun(QUERY,kf_interpolate,"float","interpolate");
    QUERY->add_arg(QUERY,"float","fromValue");
    QUERY->add_arg(QUERY,"float","toValue");
    QUERY->add_arg(QUERY,"float","fraction");
    QUERY->add_arg(QUERY,"string","mode");
    QUERY->add_sfun(QUERY,kf_bezier,"float","interpolateBezier");
    QUERY->add_arg(QUERY,"float","fromValue");
    QUERY->add_arg(QUERY,"float","toValue");
    QUERY->add_arg(QUERY,"float","fraction");
    QUERY->add_arg(QUERY,"float","controlX1");
    QUERY->add_arg(QUERY,"float","controlY1");
    QUERY->add_arg(QUERY,"float","controlX2");
    QUERY->add_arg(QUERY,"float","controlY2");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"KeyframeCurve","Object");
    curveOffset=QUERY->add_mvar(QUERY,"int","@curveNative",FALSE);
    if(curveOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,curve_ctor);
    QUERY->add_dtor(QUERY,curve_dtor);
    QUERY->add_mfun(QUERY,curve_load,"int","load");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,curve_add,"int","add");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_arg(QUERY,"string","mode");
    QUERY->add_mfun(QUERY,curve_clear,"void","clear");
    QUERY->add_mfun(QUERY,curve_count,"int","count");
    QUERY->add_mfun(QUERY,curve_value,"float","valueAt");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_mfun(QUERY,curve_set,"int","set");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_arg(QUERY,"string","mode");
    QUERY->add_mfun(QUERY,curve_remove,"int","remove");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,curve_insert,"int","insert");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_arg(QUERY,"float","keyValue");
    QUERY->add_arg(QUERY,"string","mode");
    QUERY->add_mfun(QUERY,curve_duplicate,"int","duplicateKey");
    QUERY->add_arg(QUERY,"int","keyIndex");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_mfun(QUERY,curve_move,"int","moveKey");
    QUERY->add_arg(QUERY,"int","keyIndex");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_mfun(QUERY,curve_key_time,"float","keyTime");
    QUERY->add_arg(QUERY,"int","keyIndex");
    QUERY->add_mfun(QUERY,curve_key_value,"float","keyValue");
    QUERY->add_arg(QUERY,"int","keyIndex");
    QUERY->add_mfun(QUERY,curve_key_mode,"int","keyMode");
    QUERY->add_arg(QUERY,"int","keyIndex");
    QUERY->add_mfun(QUERY,curve_copy,"int","copyFrom");
    QUERY->add_arg(QUERY,"KeyframeCurve","sourceCurve");
    QUERY->add_mfun(QUERY,curve_handle_set,"int","setHandle");
    QUERY->add_arg(QUERY,"int","keyIndex");
    QUERY->add_arg(QUERY,"int","handleSide");
    QUERY->add_arg(QUERY,"float","controlX");
    QUERY->add_arg(QUERY,"float","controlY");
    QUERY->add_mfun(QUERY,curve_handle_clear,"int","clearHandle");
    QUERY->add_arg(QUERY,"int","keyIndex");
    QUERY->add_arg(QUERY,"int","handleSide");
    QUERY->add_mfun(QUERY,curve_handle_active,"int","handleActive");
    QUERY->add_arg(QUERY,"int","keyIndex");
    QUERY->add_arg(QUERY,"int","handleSide");
    QUERY->add_mfun(QUERY,curve_handle_coordinate,"float","handleCoordinate");
    QUERY->add_arg(QUERY,"int","keyIndex");
    QUERY->add_arg(QUERY,"int","handleSide");
    QUERY->add_arg(QUERY,"int","coordinateAxis");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"MediaControl","Object");
    QUERY->add_sfun(QUERY,control_map,"float","mapRange");
    QUERY->add_arg(QUERY,"float","inputValue");
    QUERY->add_arg(QUERY,"float","inputLow");
    QUERY->add_arg(QUERY,"float","inputHigh");
    QUERY->add_arg(QUERY,"float","outputLow");
    QUERY->add_arg(QUERY,"float","outputHigh");
    QUERY->add_arg(QUERY,"int","clampInput");
    QUERY->add_sfun(QUERY,control_quantize,"float","quantize");
    QUERY->add_arg(QUERY,"float","inputValue");
    QUERY->add_arg(QUERY,"float","stepSize");
    QUERY->add_arg(QUERY,"float","gridOrigin");
    QUERY->add_sfun(QUERY,control_gate,"int","thresholdGate");
    QUERY->add_arg(QUERY,"float","inputValue");
    QUERY->add_arg(QUERY,"float","thresholdValue");
    QUERY->add_sfun(QUERY,control_select,"float","selectValue");
    QUERY->add_arg(QUERY,"int","gateState");
    QUERY->add_arg(QUERY,"float","offValue");
    QUERY->add_arg(QUERY,"float","onValue");
    QUERY->add_sfun(QUERY,control_adsr,"float","adsrAt");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_arg(QUERY,"float","attackSeconds");
    QUERY->add_arg(QUERY,"float","decaySeconds");
    QUERY->add_arg(QUERY,"float","sustainLevel");
    QUERY->add_arg(QUERY,"float","releaseSeconds");
    QUERY->add_arg(QUERY,"float","releaseAtSeconds");
    QUERY->add_sfun(QUERY,control_time_transform,"float","localTime");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_arg(QUERY,"float","originSeconds");
    QUERY->add_arg(QUERY,"float","playbackRate");
    QUERY->add_arg(QUERY,"float","offsetSeconds");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"KeyframeMultiCurve","Object");
    multiOffset=QUERY->add_mvar(QUERY,"int","@multiNative",FALSE);
    if(multiOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,multi_ctor);
    QUERY->add_dtor(QUERY,multi_dtor);
    QUERY->add_mfun(QUERY,multi_configure,"int","configure");
    QUERY->add_arg(QUERY,"int","dimensionCount");
    QUERY->add_mfun(QUERY,multi_dimension,"int","dimensions");
    QUERY->add_mfun(QUERY,multi_set,"int","setChannel");
    QUERY->add_arg(QUERY,"int","channelIndex");
    QUERY->add_arg(QUERY,"KeyframeCurve","sourceCurve");
    QUERY->add_mfun(QUERY,multi_get,"int","getChannel");
    QUERY->add_arg(QUERY,"int","channelIndex");
    QUERY->add_arg(QUERY,"KeyframeCurve","targetCurve");
    QUERY->add_mfun(QUERY,multi_clear_channel,"int","clearChannel");
    QUERY->add_arg(QUERY,"int","channelIndex");
    QUERY->add_mfun(QUERY,multi_sample,"int","sample");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    QUERY->add_arg(QUERY,"float[]","outputValues");
    QUERY->add_mfun(QUERY,multi_value,"float","channelValueAt");
    QUERY->add_arg(QUERY,"int","channelIndex");
    QUERY->add_arg(QUERY,"float","timeSeconds");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"KeyframeMotionPath","Object");
    pathOffset=QUERY->add_mvar(QUERY,"int","@pathNative",FALSE);
    if(pathOffset==CK_INVALID_OFFSET)return FALSE;
    QUERY->add_ctor(QUERY,path_ctor);
    QUERY->add_dtor(QUERY,path_dtor);
    QUERY->add_mfun(QUERY,path_set,"int","setPoints");
    QUERY->add_arg(QUERY,"int","dimensionCount");
    QUERY->add_arg(QUERY,"float[]","points");
    QUERY->add_mfun(QUERY,path_length,"float","length");
    QUERY->add_mfun(QUERY,path_count,"int","pointCount");
    QUERY->add_mfun(QUERY,path_sample,"int","sample");
    QUERY->add_arg(QUERY,"float","progress");
    QUERY->add_arg(QUERY,"int","distanceMode");
    QUERY->add_arg(QUERY,"float[]","outputValues");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"KeyframeSequence","Object");
    sequenceOffset=QUERY->add_mvar(QUERY,"int","@sequenceNative",FALSE);
    if(sequenceOffset==CK_INVALID_OFFSET)return FALSE;
    QUERY->add_ctor(QUERY,sequence_ctor);
    QUERY->add_dtor(QUERY,sequence_dtor);
    QUERY->add_mfun(QUERY,sequence_add,"int","add");
    QUERY->add_arg(QUERY,"float","start");
    QUERY->add_arg(QUERY,"float","duration");
    QUERY->add_arg(QUERY,"float","offset");
    QUERY->add_arg(QUERY,"float","rate");
    QUERY->add_mfun(QUERY,sequence_set,"int","set");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","start");
    QUERY->add_arg(QUERY,"float","duration");
    QUERY->add_arg(QUERY,"float","offset");
    QUERY->add_arg(QUERY,"float","rate");
    QUERY->add_mfun(QUERY,sequence_duplicate,"int","duplicate");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","start");
    QUERY->add_mfun(QUERY,sequence_remove,"int","remove");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,sequence_count,"int","count");
    QUERY->add_mfun(QUERY,sequence_active,"int","active");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","time");
    QUERY->add_mfun(QUERY,sequence_time,"float","localTime");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","time");
    QUERY->add_mfun(QUERY,sequence_duration,"float","duration");
    QUERY->add_mfun(QUERY,sequence_clear,"void","clear");
    return QUERY->end_class(QUERY);
}
