#pragma once
// Shared, dependency-free scalar automation engine for offline multimedia.
#include <algorithm>
#include <cmath>
#include <fstream>
#include <sstream>
#include <locale>
#include <string>
#include <vector>
namespace keyframes {
enum class Mode { Step, Linear, Smooth, EaseIn, EaseOut };
inline bool mode(const std::string &s,Mode &m) {
    if(s=="step") m=Mode::Step;
    else if(s=="linear") m=Mode::Linear;
    else if(s=="smooth") m=Mode::Smooth;
    else if(s=="easeIn") m=Mode::EaseIn;
    else if(s=="easeOut") m=Mode::EaseOut;
    else return false;
    return true;
}
inline double weight(double u,Mode m) {
    u=std::max(0.0,std::min(1.0,u));
    if(m==Mode::Step) return u>=1?1:0;
    if(m==Mode::Smooth) return u*u*(3-2*u);
    if(m==Mode::EaseIn) return u*u;
    if(m==Mode::EaseOut) return u*(2-u);
    return u;
}
inline bool interpolate(double a,double b,double u,Mode m,double &result) {
    if(!std::isfinite(a)||!std::isfinite(b)||!std::isfinite(u)) return false;
    double t=weight(u,m);
    result=t==0?a:t==1?b:(1-t)*a+t*b;
    return std::isfinite(result);
}
// Cubic temporal easing with independent normalized endpoint handles.
// Time controls must be in [0,1]; value controls may overshoot.
struct Handle { double x=0,y=0; bool active=false; };
inline bool validHandle(double x,double y) {
    return std::isfinite(x)&&x>=0&&x<=1&&std::isfinite(y)&&std::abs(y)<=1e6;
}
inline double cubic(double t,double a,double b) {
    double q=1-t;
    return 3*q*q*t*a+3*q*t*t*b+t*t*t;
}
inline bool bezier(double a,double b,double u,double x1,double y1,double x2,double y2,double &result) {
    if(!std::isfinite(a)||!std::isfinite(b)||!std::isfinite(u)||
       !validHandle(x1,y1)||!validHandle(x2,y2)) return false;
    if(u<=0){result=a;return true;}
    if(u>=1){result=b;return true;}
    double low=0,high=1;
    for(int i=0;i<56;i++){
        double mid=(low+high)*0.5;
        if(cubic(mid,x1,x2)<u) low=mid; else high=mid;
    }
    double w=cubic((low+high)*0.5,y1,y2);
    result=(1-w)*a+w*b;
    return std::isfinite(result);
}
struct Key { double time=0,value=0; Mode outgoing=Mode::Linear; Handle enter{},exit{}; };
struct Curve {
    std::vector<Key> keys;
    bool append(double time,double value,Mode outgoing) {
        if(keys.size()>=100000 || !std::isfinite(time)||time<0||time>1e12||
           !std::isfinite(value)||(!keys.empty()&&time<=keys.back().time)) return false;
        keys.push_back({time,value,outgoing});
        return true;
    }
    bool sample(double time,double &result) const {
        if(keys.empty()||!std::isfinite(time)) return false;
        if(time<=keys.front().time) { result=keys.front().value; return true; }
        if(time>=keys.back().time) { result=keys.back().value; return true; }
        auto b=std::upper_bound(keys.begin(),keys.end(),time,
            [](double t,const Key &k){return t<k.time;});
        auto a=b-1;
        double u=(time-a->time)/(b->time-a->time);
        if(a->exit.active||b->enter.active) {
            auto h=a->exit.active?a->exit:Handle{1.0/3,1.0/3,true};
            auto k=b->enter.active?b->enter:Handle{2.0/3,2.0/3,true};
            return bezier(a->value,b->value,u,h.x,h.y,k.x,k.y,result);
        }
        return interpolate(a->value,b->value,u,a->outgoing,result);
    }
};
// Numeric SVG records retain the legacy triple for plain keys. Modes 5–9
// mark a triple followed by enter/exit flags and normalized handle coordinates.
inline bool readHandles(std::istream &in,Key &key) {
    int a,b;double ax,ay,bx,by;
    if(!(in>>a>>ax>>ay>>b>>bx>>by)||(a!=0&&a!=1)||(b!=0&&b!=1)||
       !validHandle(ax,ay)||!validHandle(bx,by))return false;
    key.enter={ax,ay,a==1};key.exit={bx,by,b==1};return true;
}
inline bool readNumericKey(std::istream &in,Curve &curve) {
    double t,v;int m;
    if(!(in>>t>>v>>m)||m<0||m>9||!curve.append(t,v,static_cast<Mode>(m%5)))return false;
    if(m>=5&&!readHandles(in,curve.keys.back())){curve.keys.pop_back();return false;}
    return true;
}
inline void writeNumericKey(std::ostream &out,const Key &k) {
    bool handles=k.enter.active||k.exit.active;
    out<<k.time<<' '<<k.value<<' '<<(static_cast<int>(k.outgoing)+(handles?5:0))<<' ';
    if(handles)out<<int(k.enter.active)<<' '<<k.enter.x<<' '<<k.enter.y<<' '
                  <<int(k.exit.active)<<' '<<k.exit.x<<' '<<k.exit.y<<' ';
}
inline bool load(const std::string &path,Curve &curve) {
    std::ifstream in(path,std::ios::binary);
    if(!in) return false;
    in.seekg(0,std::ios::end);
    auto length=in.tellg();
    if(length<=0||length>8*1024*1024) return false;
    in.seekg(0,std::ios::beg);
    Curve candidate;
    std::string line;
    while(std::getline(in,line)) {
        if(!line.empty()&&line.back()=='\r') line.pop_back();
        if(line.empty()||line[0]=='#') continue;
        std::istringstream fields(line);
        fields.imbue(std::locale::classic());
        double t,v;
        std::string name;
        Mode m;
        if(!(fields>>t>>v>>name)||!mode(name,m)||!candidate.append(t,v,m)) return false;
        fields>>std::ws;
        if(!fields.eof()){
            if(!readHandles(fields,candidate.keys.back()))return false;
            fields>>std::ws;if(!fields.eof())return false;
        }
    }
    if(!in.eof()||in.bad()||candidate.keys.empty()) return false;
    curve=std::move(candidate);
    return true;
}
}
