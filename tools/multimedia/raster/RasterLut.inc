namespace {
using LutColor=std::array<double,3>;
struct RasterLut {
    int size=0;
    bool oneDimensional=false;
    LutColor minimum{0,0,0},maximum{1,1,1};
    std::vector<LutColor> colors;
    std::vector<double> knots;

    double position(double value,int channel) const {
        const double normalized=std::clamp((value-minimum[channel])/
            (maximum[channel]-minimum[channel]),0.0,1.0);
        if(knots.empty()) return normalized*(size-1);
        auto high=std::upper_bound(knots.begin(),knots.end(),normalized);
        if(high==knots.end()) return size-1;
        auto low=std::prev(high);
        return (low-knots.begin())+(normalized-*low)/(*high-*low);
    }

    LutColor sample(const LutColor &rgb) const {
        std::array<int,3> low{},high{};
        LutColor fraction{}, result{};
        for(int channel=0;channel<3;++channel) {
            double index=position(rgb[channel],channel);
            low[channel]=static_cast<int>(index);
            high[channel]=std::min(low[channel]+1,size-1);
            fraction[channel]=index-low[channel];
        }
        if(oneDimensional) {
            for(int c=0;c<3;++c)
                result[c]=colors[low[c]][c]*(1-fraction[c])+colors[high[c]][c]*fraction[c];
            return result;
        }
        for(int corner=0;corner<8;++corner) {
            double weight=1;
            int index=0, stride=1;
            for(int c=0;c<3;++c) {
                bool upper=(corner&(1<<c))!=0;
                index+=stride*(upper?high[c]:low[c]);
                stride*=size;
                weight*=upper?fraction[c]:1-fraction[c];
            }
            for(int c=0;c<3;++c) result[c]+=weight*colors[index][c];
        }
        return result;
    }
};
t_CKUINT rasterLutOffset=0;
RasterLut *lutState(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<RasterLut *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,rasterLutOffset)));
}
bool lutNumber(const std::string &word,double &value) {
    std::istringstream input(word);
    input.imbue(std::locale::classic());
    return (input>>value)&&input.eof()&&std::isfinite(value)&&std::abs(value)<=1000000;
}
bool lutTriple(std::istream &input,LutColor &value) {
    std::string word;
    for(auto &channel:value) if(!(input>>word)||!lutNumber(word,channel)) return false;
    return !(input>>word)&&input.eof();
}
bool lutInteger(std::istream &input,int low,int high,int &value) {
    std::string word, extra;
    double parsed=0;
    if(!(input>>word)||!lutNumber(word,parsed)||parsed<low||parsed>high||
       parsed!=std::floor(parsed)||(input>>extra)) return false;
    value=static_cast<int>(parsed);
    return true;
}
bool loadRasterLut(const std::string &path,RasterLut &lut) {
    auto dot=path.rfind('.');
    if(dot==std::string::npos) return false;
    const auto ext=path.substr(dot);
    const bool cube=ext==".cube",dat=ext==".dat",legacy=ext==".3dl",pandora=ext==".m3d";
    if(!cube&&!dat&&!legacy&&!pandora) return false;
    std::ifstream file(path,std::ios::binary);
    if(!file) return false;
    file.seekg(0,std::ios::end);
    auto bytes=file.tellg();
    if(bytes<=0||bytes>16*1024*1024) return false;
    file.seekg(0);
    int inputCount=0,outputCount=0;
    std::array<int,3> channelMap{0,1,2};
    std::string line;
    while(std::getline(file,line)) {
        auto comment=line.find('#');
        if(comment!=std::string::npos) line.resize(comment);
        std::istringstream fields(line);
        fields.imbue(std::locale::classic());
        std::string key;
        if(!(fields>>key)) continue;
        if(lut.colors.empty()) {
            if(cube&&key=="TITLE") continue;
            if(cube&&(key=="LUT_1D_SIZE"||key=="LUT_3D_SIZE")) {
                if(lut.size||!lutInteger(fields,2,key=="LUT_1D_SIZE"?65536:65,lut.size)) return false;
                lut.oneDimensional=key=="LUT_1D_SIZE";
                continue;
            }
            if(cube&&(key=="DOMAIN_MIN"||key=="DOMAIN_MAX")) {
                if(!lutTriple(fields,key=="DOMAIN_MIN"?lut.minimum:lut.maximum)) return false;
                continue;
            }
            if(dat&&key=="3DLUTSIZE") {
                if(lut.size||!lutInteger(fields,2,65,lut.size)) return false;
                continue;
            }
            if(legacy&&lut.knots.empty()) {
                double value=0;
                do {
                    if(!lutNumber(key,value)||value<0||value!=std::floor(value)||
                       (!lut.knots.empty()&&value<=lut.knots.back())||lut.knots.size()>=65) return false;
                    lut.knots.push_back(value);
                } while(fields>>key);
                if(lut.knots.size()<2) return false;
                double start=lut.knots.front(),span=lut.knots.back()-start;
                for(auto &k:lut.knots) k=(k-start)/span;
                lut.size=static_cast<int>(lut.knots.size());
                continue;
            }
            if(pandora&&(key=="in"||key=="out")) {
                auto &count=key=="in"?inputCount:outputCount;
                if(count||!lutInteger(fields,2,1000000,count)) return false;
                continue;
            }
            if(pandora&&key=="values") {
                std::string label,extra;
                std::string names="rgb";
                unsigned used=0;
                for(auto &channel:channelMap) {
                    if(!(fields>>label)||label.size()!=1) return false;
                    auto index=names.find(label[0]);
                    if(index==std::string::npos||(used&(1u<<index))) return false;
                    used|=1u<<index;
                    channel=static_cast<int>(index);
                }
                if(fields>>extra) return false;
                continue;
            }
            if(dat&&!lut.size) lut.size=33;
            if(pandora) {
                for(lut.size=2;lut.size<=65&&lut.size*lut.size*lut.size<inputCount;++lut.size) {}
                if(lut.size>65||lut.size*lut.size*lut.size!=inputCount||outputCount<2) return false;
            }
        }
        if(!lut.size) return false;
        size_t expected=lut.oneDimensional?lut.size:lut.size*lut.size*lut.size;
        if(lut.colors.size()>=expected) return false;
        std::istringstream row(line);
        row.imbue(std::locale::classic());
        LutColor values{};
        if(!lutTriple(row,values)) return false;
        if(legacy||pandora) {
            const double scale=legacy?4096.0:outputCount-1.0;
            LutColor normalized{};
            for(int c=0;c<3;++c) {
                if(values[c]<0||values[c]!=std::floor(values[c])) return false;
                normalized[channelMap[c]]=values[c]/scale;
            }
            values=normalized;
        }
        lut.colors.push_back(values);
    }
    const size_t size=lut.size;
    if(!file.eof()||file.bad()||size<2||lut.colors.size()!=(lut.oneDimensional?size:size*size*size))
        return false;
    for(int c=0;c<3;++c) if(lut.minimum[c]>=lut.maximum[c]) return false;
    // Internal order has red as the fastest-changing coordinate.
    if(!cube) for(size_t r=0;r<size;++r) for(size_t g=0;g<size;++g) for(size_t b=0;b<r;++b)
        std::swap(lut.colors[(r*size+g)*size+b],lut.colors[(b*size+g)*size+r]);
    return true;
}
}
CK_DLL_CTOR(raster_lut_ctor) {
    OBJ_MEMBER_UINT(SELF,rasterLutOffset)=reinterpret_cast<uintptr_t>(new(std::nothrow) RasterLut);
}
CK_DLL_DTOR(raster_lut_dtor) { delete lutState(SELF,API); }
CK_DLL_MFUN(raster_lut_load) {
    RETURN->v_int=0;
    try {
        auto *state=lutState(SELF,API);
        auto path=GET_NEXT_STRING_SAFE(ARGS);
        RasterLut next;
        if(state&&loadRasterLut(path,next)) { *state=std::move(next); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(raster_lut_set) {
    auto *state=lutState(SELF,API);
    auto dimension=GET_NEXT_INT(ARGS),size=GET_NEXT_INT(ARGS);
    auto samples=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    RETURN->v_int=0;
    if(!state||!samples||(dimension!=1&&dimension!=3)||size<2||size>(dimension==1?65536:65))
        return;
    auto count=dimension==1?size:size*size*size;
    if(API->object->array_float_size(samples)!=count*3) return;
    try {
        RasterLut next;
        next.size=static_cast<int>(size);
        next.oneDimensional=dimension==1;
        next.colors.resize(count);
        for(t_CKINT i=0;i<count;++i) for(int c=0;c<3;++c) {
            double value=API->object->array_float_get_idx(samples,i*3+c);
            if(!std::isfinite(value)||std::abs(value)>1000000) return;
            next.colors[i][c]=value;
        }
        *state=std::move(next);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(raster_lut_apply) {
    auto *state=lutState(SELF,API);
    auto *object=GET_NEXT_OBJECT(ARGS);
    auto mask=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    RETURN->v_int=0;
    if(!state||!state->size||!object) return;
    auto *image=imageState(object,API);
    if(!image||image->input.rgba.empty()) return;
    try {
        size_t count=static_cast<size_t>(image->input.width)*image->input.height;
        std::vector<double> coverage;
        if(mask&&(API->object->array_float_size(mask)!=count||!readSelection(mask,count,coverage,API))) return;
        for(size_t i=0;i<count;++i) {
            auto *p=image->input.rgba.data()+i*4;
            double weight=mask?coverage[i]:1;
            if(weight==0) continue;
            LutColor original{p[0]/255.0,p[1]/255.0,p[2]/255.0};
            auto mapped=state->sample(original);
            for(int c=0;c<3;++c)
                p[c]=static_cast<unsigned char>(std::lround(255*(original[c]*(1-weight)+
                     std::clamp(mapped[c],0.0,1.0)*weight)));
        }
        RETURN->v_int=1;
    } catch(...) {}
}
