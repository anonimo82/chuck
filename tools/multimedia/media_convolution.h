#pragma once
#include <cstddef>
#include <cmath>
namespace media_convolution {
// Correlation-style kernel application; reverse coefficients for mathematical convolution.
template<class Sample,class Weight>
inline double kernelSum(std::size_t width,std::size_t height,Sample sample,Weight weight){
    double sum=0;
    for(std::size_t y=0;y<height;y++)for(std::size_t x=0;x<width;x++)sum+=sample(x,y)*weight(x,y);
    return sum;
}
}
