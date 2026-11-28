#pragma once
#include <algorithm>
#include <cmath>
#include <cstdint>
namespace media_noise {
inline uint64_t mix(uint64_t x){x+=0x9e3779b97f4a7c15ULL;x=(x^(x>>30))*0xbf58476d1ce4e5b9ULL;x=(x^(x>>27))*0x94d049bb133111ebULL;return x^(x>>31);}
inline uint64_t hash(int64_t x,int64_t y,int64_t z,uint64_t seed){return mix(seed^mix(uint64_t(x))^mix(uint64_t(y)+0x12345678ULL)^mix(uint64_t(z)+0x87654321ULL));}
inline double unit(uint64_t h){return double(h>>11)*0x1.0p-53;}
inline double fade(double t){return t*t*t*(t*(t*6-15)+10);}
inline double lerp(double a,double b,double t){return a+(b-a)*t;}
inline double grad(uint64_t h,double x,double y,double z){
    static constexpr int g[12][3]={{1,1,0},{-1,1,0},{1,-1,0},{-1,-1,0},{1,0,1},{-1,0,1},{1,0,-1},{-1,0,-1},{0,1,1},{0,-1,1},{0,1,-1},{0,-1,-1}};
    const auto &v=g[h%12];return (v[0]*x+v[1]*y+v[2]*z)*0.7071067811865475;
}
inline double perlin(double x,double y,double z,uint64_t seed){
    auto ix=int64_t(std::floor(x)),iy=int64_t(std::floor(y)),iz=int64_t(std::floor(z));
    double a=x-ix,b=y-iy,c=z-iz,r[2];
    for(int k=0;k<2;k++){
        double q[2];for(int j=0;j<2;j++)q[j]=lerp(grad(hash(ix,iy+j,iz+k,seed),a,b-j,c-k),grad(hash(ix+1,iy+j,iz+k,seed),a-1,b-j,c-k),fade(a));
        r[k]=lerp(q[0],q[1],fade(b));
    }
    return std::clamp(0.5+0.5*lerp(r[0],r[1],fade(c)),0.0,1.0);
}
inline double simplex(double x,double y,uint64_t seed){
    constexpr double F=0.36602540378443864676,G=0.21132486540518711775;
    double s=(x+y)*F;auto i=int64_t(std::floor(x+s)),j=int64_t(std::floor(y+s));
    double t=(i+j)*G,x0=x-i+t,y0=y-j+t;
    int i1=x0>y0?1:0,j1=1-i1;
    auto contribution=[&](int64_t a,int64_t b,double u,double v){
        double q=0.5-u*u-v*v;if(q<=0)return 0.0;
        double ang=unit(hash(a,b,0,seed))*6.283185307179586;
        return q*q*q*q*(std::cos(ang)*u+std::sin(ang)*v);
    };
    double n=contribution(i,j,x0,y0)+contribution(i+i1,j+j1,x0-i1+G,y0-j1+G)+contribution(i+1,j+1,x0-1+2*G,y0-1+2*G);
    return std::clamp(0.5+35*n,0.0,1.0);
}
inline double cellular(double x,double y,uint64_t seed){
    auto ix=int64_t(std::floor(x)),iy=int64_t(std::floor(y));double best=10;
    for(int j=-2;j<=2;j++)for(int i=-2;i<=2;i++){
        auto h=hash(ix+i,iy+j,0,seed);
        double dx=ix+i+unit(h)-x,dy=iy+j+unit(mix(h))-y;
        best=std::min(best,dx*dx+dy*dy);
    }
    return std::clamp(std::sqrt(best)/1.414213562373095,0.0,1.0);
}
inline double sample(int kind,double x,double y,double z,uint64_t seed,int octaves){
    if(kind==0)return perlin(x,y,0,seed);
    if(kind==1)return simplex(x,y,seed);
    if(kind==2)return cellular(x,y,seed);
    if(kind==3)return perlin(x,y,z,seed);
    double sum=0,w=1,total=0;
    for(int i=0;i<octaves;i++){sum+=w*perlin(x,y,z,seed+uint64_t(i));total+=w;x*=2;y*=2;z*=2;w*=0.5;}
    return sum/total;
}
}
