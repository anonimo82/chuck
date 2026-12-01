#pragma once

#include <OpenEXR/ImfChannelList.h>
#include <OpenEXR/ImfFrameBuffer.h>
#include <OpenEXR/ImfHeader.h>
#include <OpenEXR/ImfIDManifest.h>
#include <OpenEXR/ImfOutputFile.h>
#include <OpenEXR/ImfStringAttribute.h>
#include <cstring>

namespace model_cryptomatte {
namespace exr = OPENEXR_IMF_NAMESPACE;

inline uint32_t hash(const std::string &name) {
    return exr::IDManifest::MurmurHash32(name);
}

inline float encode(uint32_t hash) {
    const auto exponent=(hash>>23)&255;
    if(exponent==0 || exponent==255) hash^=1u<<23;
    float result;
    std::memcpy(&result,&hash,sizeof(result));
    return result;
}

inline void write(const std::filesystem::path &path,const std::string &layer,
                  int width,int height,const std::vector<std::array<float,12>> &pixels) {
    std::ostringstream key;
    key << "cryptomatte/" << std::hex << std::setw(8) << std::setfill('0') << hash(layer);
    const auto prefix=key.str().substr(0,19)+"/";
    exr::Header header(width,height);
    header.insert(prefix+"name",exr::StringAttribute(layer));
    header.insert(prefix+"hash",exr::StringAttribute("MurmurHash3_32"));
    header.insert(prefix+"conversion",exr::StringAttribute("uint32_to_float32"));
    exr::FrameBuffer frame;
    const auto stride=sizeof(pixels.front());
    for(size_t channel=0;channel<12;++channel) {
        const auto name=layer+"0"+std::to_string(channel/4)+"."+"RGBA"[channel%4];
        header.channels().insert(name,exr::Channel(exr::FLOAT));
        auto *base=reinterpret_cast<char *>(const_cast<float *>(&pixels.front()[channel]));
        frame.insert(name,exr::Slice(exr::FLOAT,base,stride,stride*width));
    }
    exr::OutputFile output(path.string().c_str(),header);
    output.setFrameBuffer(frame);
    output.writePixels(height);
}
}
