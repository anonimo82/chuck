namespace {
struct FolioLayer {
    int x=0,y=0,w=1,h=1,contentWidth=0,contentHeight=0;
    int visible=1,printable=1,blend=0,shape=0,fit=0;
    double opacity=1,rotation=0,left=0,right=0,top=0,bottom=0;
    Document text;
    std::vector<unsigned char> rgba;
};
struct FolioPage {
    Document body;
    PageStyle style;
    std::vector<FolioLayer> layers;
    int number=0;
    std::string prefix;
};
struct Folio {
    std::vector<FolioPage> pages;
    FolioPage *at(t_CKINT i) {
        return i>=0&&static_cast<uint64_t>(i)<pages.size()?&pages[i]:nullptr;
    }
};
t_CKUINT folioOffset=0;
Folio *folio(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<Folio *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,folioOffset))):nullptr;
}
FolioLayer *layer(FolioPage *page,t_CKINT i) {
    return page&&i>=0&&static_cast<uint64_t>(i)<page->layers.size()?&page->layers[i]:nullptr;
}
bool flag(t_CKINT v) { return v==0||v==1; }
bool folioGeometry(t_CKINT x,t_CKINT y,t_CKINT w,t_CKINT h) {
    return x>=0&&x<=4095&&y>=0&&y<=4095&&validCanvas(w,h,-1);
}
bool folioEffects(const FolioLayer &v) {
    return flag(v.visible)&&flag(v.printable)&&v.blend>=0&&v.blend<=3&&flag(v.shape)&&
        v.opacity>=0&&v.opacity<=1&&v.rotation>=-360&&v.rotation<=360&&
        v.left>=0&&v.left<=512&&v.right>=0&&v.right<=512&&
        v.top>=0&&v.top<=512&&v.bottom>=0&&v.bottom<=512&&
        v.left+v.right<=v.w-1&&v.top+v.bottom<=v.h-1;
}
bool drawLayer(cairo_t *cr,const FolioLayer &v) {
    const cairo_operator_t mode[]={CAIRO_OPERATOR_OVER,CAIRO_OPERATOR_MULTIPLY,
        CAIRO_OPERATOR_SCREEN,CAIRO_OPERATOR_OVERLAY};
    if(!folioEffects(v)) return false;
    cairo_save(cr);
    cairo_translate(cr,v.x+v.w*0.5,v.y+v.h*0.5);
    cairo_rotate(cr,v.rotation*3.14159265358979323846/180);
    cairo_translate(cr,-v.w*0.5,-v.h*0.5);
    if(v.shape) {
        cairo_save(cr);
        cairo_translate(cr,v.w*0.5,v.h*0.5);
        cairo_scale(cr,v.w*0.5,v.h*0.5);
        cairo_arc(cr,0,0,1,0,6.28318530717958647692);
        cairo_restore(cr);
    } else cairo_rectangle(cr,0,0,v.w,v.h);
    cairo_clip(cr);
    cairo_push_group(cr);
    cairo_set_operator(cr,CAIRO_OPERATOR_OVER);
    cairo_translate(cr,v.left,v.top);
    int w=static_cast<int>(v.w-v.left-v.right),h=static_cast<int>(v.h-v.top-v.bottom);
    bool ok=w>0&&h>0;
    if(ok&&v.rgba.empty()) ok=drawDocument(cr,v.text,w,h);
    else if(ok) {
        SurfacePtr source(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,v.contentWidth,v.contentHeight),cairo_surface_destroy);
        if(cairo_surface_status(source.get())!=CAIRO_STATUS_SUCCESS) ok=false;
        else {
            auto *data=cairo_image_surface_get_data(source.get());
            int stride=cairo_image_surface_get_stride(source.get());
            for(int y=0;y<v.contentHeight;++y) for(int x=0;x<v.contentWidth;++x) {
                size_t i=(static_cast<size_t>(y)*v.contentWidth+x)*4;
                unsigned a=v.rgba[i+3];
                uint32_t color=a<<24;
                for(int c=0;c<3;++c) color|=((v.rgba[i+c]*a+127)/255)<<(16-8*c);
                std::memcpy(data+static_cast<size_t>(y)*stride+x*4,&color,4);
            }
            cairo_surface_mark_dirty(source.get());
            cairo_rectangle(cr,0,0,w,h);
            cairo_clip(cr);
            double sx=double(w)/v.contentWidth,sy=double(h)/v.contentHeight;
            if(v.fit) {
                sx=sy=v.fit==1?std::min(sx,sy):std::max(sx,sy);
                cairo_translate(cr,(w-v.contentWidth*sx)/2,(h-v.contentHeight*sy)/2);
            }
            cairo_scale(cr,sx,sy);
            cairo_set_source_surface(cr,source.get(),0,0);
            cairo_pattern_set_filter(cairo_get_source(cr),CAIRO_FILTER_NEAREST);
            cairo_paint(cr);
        }
    }
    cairo_pop_group_to_source(cr);
    cairo_set_operator(cr,mode[v.blend]);
    cairo_paint_with_alpha(cr,v.opacity);
    cairo_restore(cr);
    return ok&&cairo_status(cr)==CAIRO_STATUS_SUCCESS;
}
bool drawFolioPage(cairo_t *cr,const FolioPage &p,int index,int total,bool print) {
    PageStyle style=p.style;
    if(p.number) { style.firstNumber=p.number; style.numberPrefix=p.prefix; style.numbering=1; }
    else style.firstNumber=std::min<t_CKINT>(999999,style.firstNumber+index);
    // Expand against the folio before using the single-page body planner.
    Paragraph header,footer;
    if((style.headerHeight&&!expandPageBand(style.header,style,0,total,header))||
       (style.footerHeight&&!expandPageBand(style.footer,style,0,total,footer))) return false;
    if(style.headerHeight) style.header=std::move(header);
    if(style.footerHeight) style.footer=std::move(footer);
    style.numbering=0;
    std::vector<PageEntry> entries;
    int count=0;
    if(!planPages(p.body,style,entries,count)||count!=1) return false;
    cairo_save(cr);
    cairo_rectangle(cr,0,0,style.width,style.height);
    cairo_clip(cr);
    if(style.backgroundColor>=0) {
        nodeColor(cr,style.backgroundColor);
        cairo_paint(cr);
    }
    bool ok=drawPageContent(cr,p.body,entries,style,0,1);
    for(const auto &item:p.layers)
        if(ok&&(print?item.printable:item.visible)) ok=drawLayer(cr,item);
    cairo_restore(cr);
    return ok&&cairo_status(cr)==CAIRO_STATUS_SUCCESS;
}
bool suffix(const std::string &path,const char *ending) {
    size_t n=std::strlen(ending);
    return path.size()>=n&&path.compare(path.size()-n,n,ending)==0&&path.find(char(0))==std::string::npos;
}
bool folioDoc(NativeWriter &w,const Document &d) {
    NativeWriter part;
    if(!encodeNative(d,part)||part.data.size()>nativeLimit-w.data.size()) return false;
    w.u32(part.data.size());
    w.data.insert(w.data.end(),part.data.begin(),part.data.end());
    return w.data.size()<=nativeLimit;
}
bool folioDoc(NativeReader &r,Document &d) {
    auto bytes=r.bounded(1,nativeLimit);
    if(!r.ok||bytes>r.data.size()-r.pos) return false;
    std::vector<unsigned char> data(r.data.begin()+r.pos,r.data.begin()+r.pos+bytes);
    r.pos+=bytes;
    return decodeNative(data,d);
}
bool encodeFolio(const Folio &f,NativeWriter &w) {
    w.data={'C','K','F','O','L','I','O',0};
    w.u32(3);
    w.u32(f.pages.size());
    for(const auto &p:f.pages) {
        if(!folioDoc(w,p.body)) return false;
        const auto &s=p.style;
        for(auto v:{s.width,s.height,s.marginLeft,s.marginRight,s.marginTop,s.marginBottom,
            s.backgroundColor,s.numbering,s.firstNumber,s.splitParagraphs,s.splitTables}) w.u32(v);
        w.u32(s.breaks.size());
        for(auto v:s.breaks) w.u32(v);
        w.u32(s.headerHeight); w.u32(s.footerHeight);
        w.paragraph(s.header); w.paragraph(s.footer);
        w.u32(p.number); w.str(p.prefix);
        w.u32(p.layers.size());
        for(const auto &v:p.layers) {
            for(auto n:{v.x,v.y,v.w,v.h,v.contentWidth,v.contentHeight,v.visible,v.printable,v.blend,v.shape})
                w.u32(n);
            w.u32(v.fit);
            w.real(v.opacity); w.real(v.rotation);
            for(auto padding:{v.left,v.right,v.top,v.bottom}) w.real(padding);
            if(w.data.size()>nativeLimit||v.rgba.size()>nativeLimit-w.data.size()) return false;
            w.u32(v.rgba.size());
            w.data.insert(w.data.end(),v.rgba.begin(),v.rgba.end());
            if(v.rgba.empty()&&!folioDoc(w,v.text)) return false;
        }
        if(w.data.size()>nativeLimit) return false;
    }
    return true;
}
bool decodeFolio(const std::vector<unsigned char> &data,Folio &f) {
    if(data.size()<16||std::memcmp(data.data(),"CKFOLIO",8)!=0) return false;
    NativeReader r{data,8};
    auto version=r.u32();
    if(version<1||version>3) return false;
    r.typography=version>=2;
    r.paragraphSettings=version>=3;
    auto pages=r.bounded(0,128);
    for(uint32_t i=0;i<pages;++i) {
        FolioPage p;
        if(!folioDoc(r,p.body)) return false;
        auto &s=p.style;
        s.width=r.bounded(1,4096); s.height=r.bounded(1,4096);
        s.marginLeft=r.bounded(0,4095); s.marginRight=r.bounded(0,4095);
        s.marginTop=r.bounded(0,4095); s.marginBottom=r.bounded(0,4095);
        s.backgroundColor=r.color(true); s.numbering=r.bounded(0,1); s.firstNumber=r.bounded(1,999999);
        s.splitParagraphs=r.bounded(0,1); s.splitTables=r.bounded(0,1);
        auto breaks=r.bounded(0,4607);
        for(uint32_t j=0;j<breaks;++j) {
            auto v=r.bounded(1,4607);
            if(!s.breaks.empty()&&v<=s.breaks.back()) return false;
            s.breaks.push_back(v);
        }
        s.headerHeight=r.bounded(0,2048); s.footerHeight=r.bounded(0,2048);
        size_t bytes=0,runs=0;
        if(!r.paragraph(s.header,bytes,runs,false)||!r.paragraph(s.footer,bytes,runs,false)) return false;
        p.number=r.bounded(0,999999); p.prefix=r.str(128);
        auto layers=r.bounded(0,256);
        for(uint32_t j=0;j<layers;++j) {
            FolioLayer v;
            v.x=r.bounded(0,4095); v.y=r.bounded(0,4095);
            v.w=r.bounded(1,4096); v.h=r.bounded(1,4096);
            v.contentWidth=r.bounded(0,4096); v.contentHeight=r.bounded(0,4096);
            v.visible=r.bounded(0,1); v.printable=r.bounded(0,1);
            v.blend=r.bounded(0,3); v.shape=r.bounded(0,1);
            if(version>=2) v.fit=r.bounded(0,2);
            v.opacity=r.real(0,1); v.rotation=r.real(-360,360);
            v.left=r.real(0,512); v.right=r.real(0,512);
            v.top=r.real(0,512); v.bottom=r.real(0,512);
            auto count=r.bounded(0,nativeLimit);
            if(!r.ok||!folioGeometry(v.x,v.y,v.w,v.h)||!folioEffects(v)||
               count!=static_cast<size_t>(v.contentWidth)*v.contentHeight*4||count>data.size()-r.pos) return false;
            v.rgba.assign(data.begin()+r.pos,data.begin()+r.pos+count);
            r.pos+=count;
            if(v.rgba.empty()&&!folioDoc(r,v.text)) return false;
            p.layers.push_back(std::move(v));
        }
        if(!r.ok||!validPage(s)) return false;
        f.pages.push_back(std::move(p));
    }
    return r.ok&&r.pos==data.size();
}
}

CK_DLL_CTOR(folio_ctor) { OBJ_MEMBER_UINT(SELF,folioOffset)=reinterpret_cast<uintptr_t>(new(std::nothrow) Folio); }
CK_DLL_DTOR(folio_dtor) { delete folio(SELF,API); OBJ_MEMBER_UINT(SELF,folioOffset)=0; }
CK_DLL_MFUN(folio_count) { auto *f=folio(SELF,API); RETURN->v_int=f?f->pages.size():0; }
CK_DLL_MFUN(folio_copy) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API), *from=folio(GET_NEXT_OBJECT(ARGS),API);
        if(!f||!from) return;
        auto copy=*from; *f=std::move(copy); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_insert) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API);
        auto at=GET_NEXT_INT(ARGS);
        auto *doc=docState(GET_NEXT_OBJECT(ARGS),API);
        auto *style=pageState(GET_NEXT_OBJECT(ARGS),API);
        if(!f||!doc||!style||!validPage(*style)||at<0||
           static_cast<uint64_t>(at)>f->pages.size()||f->pages.size()>=128) return;
        FolioPage page; page.body=*doc; page.style=*style;
        f->pages.insert(f->pages.begin()+at,std::move(page));
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_remove) {
    RETURN->v_int=0;
    auto *f=folio(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(f&&f->at(i)) { f->pages.erase(f->pages.begin()+i); RETURN->v_int=1; }
}
CK_DLL_MFUN(folio_duplicate) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API);
        auto from=GET_NEXT_INT(ARGS),at=GET_NEXT_INT(ARGS);
        if(!f||!f->at(from)||at<0||static_cast<uint64_t>(at)>f->pages.size()||f->pages.size()>=128) return;
        auto copy=*f->at(from);
        f->pages.insert(f->pages.begin()+at,std::move(copy)); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_move) {
    RETURN->v_int=0;
    auto *f=folio(SELF,API); auto a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
    if(!f||!f->at(a)||!f->at(b)) return;
    auto first=f->pages.begin();
    if(a<b) std::rotate(first+a,first+a+1,first+b+1);
    else if(b<a) std::rotate(first+b,first+a,first+a+1);
    RETURN->v_int=1;
}
CK_DLL_MFUN(folio_get) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API); auto index=GET_NEXT_INT(ARGS);
        auto *doc=docState(GET_NEXT_OBJECT(ARGS),API);
        auto *style=pageState(GET_NEXT_OBJECT(ARGS),API);
        if(!f||!f->at(index)||!doc||!style) return;
        auto body=f->at(index)->body;
        auto config=f->at(index)->style;
        *doc=std::move(body); *style=std::move(config); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_template) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API);
        auto start=GET_NEXT_INT(ARGS),count=GET_NEXT_INT(ARGS);
        auto *style=pageState(GET_NEXT_OBJECT(ARGS),API);
        if(!f||!f->at(start)||count<1||static_cast<uint64_t>(count)>f->pages.size()-start||
           !style||!validPage(*style)) return;
        std::vector<PageStyle> copies(count,*style);
        for(t_CKINT i=0;i<count;++i) f->pages[start+i].style=std::move(copies[i]);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_section) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API);
        auto start=GET_NEXT_INT(ARGS),count=GET_NEXT_INT(ARGS),first=GET_NEXT_INT(ARGS);
        auto prefix=GET_NEXT_STRING_SAFE(ARGS);
        if(!f||!f->at(start)||count<1||static_cast<uint64_t>(count)>f->pages.size()-start||
           first<1||first>1000000-count||!validText(prefix,128)) return;
        std::vector<std::string> copies(count,prefix);
        for(t_CKINT i=0;i<count;++i) {
            auto &page=f->pages[start+i];
            page.number=first+i; page.prefix=std::move(copies[i]);
            page.style.numbering=1;
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_label) {
    std::string value;
    try {
        auto *f=folio(SELF,API); auto i=GET_NEXT_INT(ARGS);
        if(auto *p=f?f->at(i):nullptr) value=p->prefix+std::to_string(
            p->number?p->number:std::min<t_CKINT>(999999,p->style.firstNumber+i));
    } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,value.c_str(),FALSE);
}
CK_DLL_MFUN(folio_text) {
    RETURN->v_int=-1;
    try {
        auto *f=folio(SELF,API); auto page=GET_NEXT_INT(ARGS);
        auto *frame=frameState(GET_NEXT_OBJECT(ARGS),API);
        auto *doc=docState(GET_NEXT_OBJECT(ARGS),API);
        auto *p=f?f->at(page):nullptr;
        if(!p||p->layers.size()>=256||!frame||!doc||
           !folioGeometry(frame->x,frame->y,frame->width,frame->height)) return;
        FolioLayer v; v.x=frame->x; v.y=frame->y; v.w=frame->width; v.h=frame->height;
        v.text=*doc;
        v.opacity=frame->box.opacity;
        v.left=frame->box.paddingLeft; v.right=frame->box.paddingRight;
        v.top=frame->box.paddingTop; v.bottom=frame->box.paddingBottom;
        if(!folioEffects(v)) return;
        p->layers.push_back(std::move(v)); RETURN->v_int=p->layers.size()-1;
    } catch(...) {}
}
bool readLayerPixels(Chuck_DL_Api::ArrayInt pixels,t_CKINT w,t_CKINT h,
                     std::vector<unsigned char> &output,CK_DL_API API) {
    if(!pixels||!validCanvas(w,h,-1)||API->object->array_int_size(pixels)!=w*h*4) return false;
    std::vector<unsigned char> rgba(static_cast<size_t>(w*h*4));
    for(size_t i=0;i<rgba.size();++i) {
        auto value=API->object->array_int_get_idx(pixels,i);
        if(value<0||value>255) return false;
        rgba[i]=static_cast<unsigned char>(value);
    }
    output.swap(rgba);
    return true;
}
CK_DLL_MFUN(folio_pixels) {
    RETURN->v_int=-1;
    try {
        auto *f=folio(SELF,API); auto page=GET_NEXT_INT(ARGS);
        auto *frame=frameState(GET_NEXT_OBJECT(ARGS),API);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
        auto pixels=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto *p=f?f->at(page):nullptr;
        if(!p||p->layers.size()>=256||!frame||!pixels||!validCanvas(w,h,-1)||
           !folioGeometry(frame->x,frame->y,frame->width,frame->height)||
           API->object->array_int_size(pixels)!=w*h*4) return;
        FolioLayer v; v.x=frame->x; v.y=frame->y; v.w=frame->width; v.h=frame->height;
        v.contentWidth=w; v.contentHeight=h; v.opacity=frame->box.opacity;
        v.left=frame->box.paddingLeft; v.right=frame->box.paddingRight;
        v.top=frame->box.paddingTop; v.bottom=frame->box.paddingBottom;
        if(!folioEffects(v)) return;
        if(!readLayerPixels(pixels,w,h,v.rgba,API)) return;
        p->layers.push_back(std::move(v)); RETURN->v_int=p->layers.size()-1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_replace_image) {
    auto *f=folio(SELF,API);
    auto page=GET_NEXT_INT(ARGS),index=GET_NEXT_INT(ARGS);
    auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
    auto pixels=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    auto *v=layer(f?f->at(page):nullptr,index);
    RETURN->v_int=0;
    if(!v||v->rgba.empty()) return;
    try {
        if(!readLayerPixels(pixels,w,h,v->rgba,API)) return;
        v->contentWidth=static_cast<int>(w); v->contentHeight=static_cast<int>(h);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_effects) {
    RETURN->v_int=0;
    auto *f=folio(SELF,API); auto page=GET_NEXT_INT(ARGS),i=GET_NEXT_INT(ARGS);
    auto visible=GET_NEXT_INT(ARGS),printable=GET_NEXT_INT(ARGS),blend=GET_NEXT_INT(ARGS),shape=GET_NEXT_INT(ARGS);
    auto opacity=GET_NEXT_FLOAT(ARGS),rotation=GET_NEXT_FLOAT(ARGS),inset=GET_NEXT_FLOAT(ARGS);
    auto *v=layer(f?f->at(page):nullptr,i);
    if(!v||!flag(visible)||!flag(printable)||blend<0||blend>3||!flag(shape)||
       !(opacity>=0&&opacity<=1&&rotation>=-360&&rotation<=360&&inset>=0&&inset<=512&&
         2*inset<=std::min(v->w,v->h)-1)) return;
    v->visible=visible; v->printable=printable; v->blend=blend; v->shape=shape;
    v->opacity=opacity; v->rotation=rotation; v->left=v->right=v->top=v->bottom=inset;
    RETURN->v_int=1;
}
CK_DLL_MFUN(folio_fit_image) {
    auto *f=folio(SELF,API);
    auto page=GET_NEXT_INT(ARGS),index=GET_NEXT_INT(ARGS),mode=GET_NEXT_INT(ARGS);
    auto *v=layer(f?f->at(page):nullptr,index);
    RETURN->v_int=0;
    if(!v||v->rgba.empty()||mode<0||mode>2) return;
    v->fit=static_cast<int>(mode); RETURN->v_int=1;
}
CK_DLL_MFUN(folio_fit_frame) {
    auto *f=folio(SELF,API);
    auto page=GET_NEXT_INT(ARGS),index=GET_NEXT_INT(ARGS);
    auto *v=layer(f?f->at(page):nullptr,index);
    RETURN->v_int=0;
    if(!v) return;
    try {
        double horizontal=v->left+v->right,vertical=v->top+v->bottom;
        int w=v->contentWidth,h=v->contentHeight;
        if(v->rgba.empty()) {
            SurfacePtr surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,1,1),cairo_surface_destroy);
            std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
            int inner=static_cast<int>(v->w-horizontal);
            if(!measureDocument(cr.get(),v->text,inner,w,h)) return;
        }
        w=std::max(1,w)+static_cast<int>(std::ceil(horizontal));
        h=std::max(1,h)+static_cast<int>(std::ceil(vertical));
        if(!folioGeometry(v->x,v->y,w,h)) return;
        v->w=w; v->h=h; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_layer_frame) {
    RETURN->v_int=0;
    auto *f=folio(SELF,API); auto page=GET_NEXT_INT(ARGS),index=GET_NEXT_INT(ARGS);
    auto *frame=frameState(GET_NEXT_OBJECT(ARGS),API);
    auto *v=layer(f?f->at(page):nullptr,index);
    if(!v||!frame||!folioGeometry(frame->x,frame->y,frame->width,frame->height)||
       frame->box.paddingLeft+frame->box.paddingRight>frame->width-1||
       frame->box.paddingTop+frame->box.paddingBottom>frame->height-1) return;
    v->x=frame->x; v->y=frame->y; v->w=frame->width; v->h=frame->height;
    v->left=frame->box.paddingLeft; v->right=frame->box.paddingRight;
    v->top=frame->box.paddingTop; v->bottom=frame->box.paddingBottom;
    RETURN->v_int=1;
}
CK_DLL_MFUN(folio_layer_move) {
    RETURN->v_int=0;
    auto *f=folio(SELF,API); auto page=GET_NEXT_INT(ARGS),a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
    auto *p=f?f->at(page):nullptr;
    if(!layer(p,a)||!layer(p,b)) return;
    auto first=p->layers.begin();
    if(a<b) std::rotate(first+a,first+a+1,first+b+1);
    else if(b<a) std::rotate(first+b,first+a,first+a+1);
    RETURN->v_int=1;
}
CK_DLL_MFUN(folio_export) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API);
        auto index=GET_NEXT_INT(ARGS),right=GET_NEXT_INT(ARGS),gap=GET_NEXT_INT(ARGS),print=GET_NEXT_INT(ARGS);
        auto array=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        auto *p=f?f->at(index):nullptr; auto *q=f?f->at(right):nullptr;
        if(!p||(right!=-1&&!q)||gap<0||gap>4096||!flag(print)||!array) return;
        int w=p->style.width+(q?gap+q->style.width:0),h=std::max(p->style.height,q?q->style.height:0);
        if(!validCanvas(w,h,-1)||API->object->array_int_size(array)!=w*h*4) return;
        SurfacePtr surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,w,h),cairo_surface_destroy);
        std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
        if(!drawFolioPage(cr.get(),*p,index,f->pages.size(),print)) return;
        if(q) {
            cairo_translate(cr.get(),p->style.width+gap,0);
            if(!drawFolioPage(cr.get(),*q,right,f->pages.size(),print)) return;
        }
        cairo_surface_flush(surface.get());
        auto *data=cairo_image_surface_get_data(surface.get());
        if(!data) return;
        int stride=cairo_image_surface_get_stride(surface.get());
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24; size_t i=(static_cast<size_t>(y)*w+x)*4;
            for(int c=0;c<3;++c) {
                unsigned sample=(v>>(16-8*c))&255;
                API->object->array_int_set_idx(array,i+c,alpha?std::min(255u,(sample*255+alpha/2)/alpha):0);
            }
            API->object->array_int_set_idx(array,i+3,alpha);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
struct PdfNavigation {
    int page;
    double x,y,width,height;
    int target;
    std::string text;
};
struct PdfOptions {
    int first=0,end=-1;
    t_CKINT maxBytes=0;
    bool outlines=false;
    std::vector<PdfNavigation> links,bookmarks;
};
t_CKUINT pdfOptionsOffset=0;
PdfOptions *pdfOptions(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<PdfOptions *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,pdfOptionsOffset))):nullptr;
}
struct PdfOutput { FILE *file; uint64_t limit,bytes=0; };
cairo_status_t writeFolioPdf(void *closure,const unsigned char *data,unsigned int size) {
    auto &out=*static_cast<PdfOutput *>(closure);
    if(out.limit&&size>out.limit-out.bytes) return CAIRO_STATUS_WRITE_ERROR;
    if(std::fwrite(data,1,size,out.file)!=size) return CAIRO_STATUS_WRITE_ERROR;
    out.bytes+=size;
    return CAIRO_STATUS_SUCCESS;
}
std::string pdfQuote(const std::string &text) {
    std::string result="'";
    for(char c:text) {
        if(c=='\\'||c=='\'') result+='\\';
        result+=c;
    }
    return result+"'";
}
bool saveFolioPdf(const Folio &f,const std::string &path,const PdfOptions &options) {
    int first=options.first,end=options.end<0?static_cast<int>(f.pages.size()):options.end;
    if(first>=end||end>static_cast<int>(f.pages.size())||!suffix(path,".pdf")) return false;
    auto selected=[&](int page) { return page>=first&&page<end; };
    for(const auto &item:options.links) if(selected(item.page)) {
        const auto &p=f.pages[item.page].style;
        if(item.x+item.width>p.width||item.y+item.height>p.height||
           (item.target>=0&&!selected(item.target))) return false;
    }
    FILE *file=mediaio::openNew(path.c_str());
    if(!file) return false;
    bool ok=true;
    try {
        PdfOutput stream{file,static_cast<uint64_t>(options.maxBytes)};
        SurfacePtr surface(cairo_pdf_surface_create_for_stream(writeFolioPdf,&stream,1,1),cairo_surface_destroy);
        std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
        if(options.outlines) ok=cairo_set_user_data(cr.get(),&outlineTextKey,&outlineTextKey,nullptr)==CAIRO_STATUS_SUCCESS;
        for(const auto &item:options.bookmarks) if(selected(item.page)) {
            auto attributes="page="+std::to_string(item.page-first+1);
            if(!cairo_pdf_surface_add_outline(surface.get(),CAIRO_PDF_OUTLINE_ROOT,
                    item.text.c_str(),attributes.c_str(),static_cast<cairo_pdf_outline_flags_t>(0))) ok=false;
        }
        for(int i=first;i<end&&ok;++i) {
            const auto &p=f.pages[i];
            cairo_pdf_surface_set_size(surface.get(),p.style.width*0.75,p.style.height*0.75);
            cairo_save(cr.get()); cairo_scale(cr.get(),0.75,0.75);
            ok=drawFolioPage(cr.get(),p,i,f.pages.size(),true);
            for(const auto &item:options.links) if(item.page==i) {
                auto attribute=(item.target>=0?"page="+std::to_string(item.target-first+1):
                    "uri="+pdfQuote(item.text));
                char rect[160];
                g_ascii_formatd(rect,sizeof(rect),"%.12g",item.x*0.75);
                attribute+=" rect=["+std::string(rect);
                for(double value:{item.y,item.width,item.height}) {
                    g_ascii_formatd(rect,sizeof(rect),"%.12g",value*0.75);
                    attribute+=" "+std::string(rect);
                }
                attribute+="]";
                cairo_tag_begin(cr.get(),CAIRO_TAG_LINK,attribute.c_str());
                cairo_tag_end(cr.get(),CAIRO_TAG_LINK);
            }
            cairo_restore(cr.get());
            ok=ok&&cairo_status(cr.get())==CAIRO_STATUS_SUCCESS;
            if(ok) cairo_show_page(cr.get());
        }
        cairo_surface_finish(surface.get());
        ok=ok&&cairo_surface_status(surface.get())==CAIRO_STATUS_SUCCESS;
    } catch(...) { ok=false; }
    if(std::fclose(file)!=0) ok=false;
    if(!ok) std::remove(path.c_str());
    return ok;
}
}
CK_DLL_CTOR(pdf_options_ctor) {
    OBJ_MEMBER_UINT(SELF,pdfOptionsOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,pdfOptionsOffset)=reinterpret_cast<uintptr_t>(new PdfOptions); } catch(...) {}
}
CK_DLL_DTOR(pdf_options_dtor) { delete pdfOptions(SELF,API); }
CK_DLL_MFUN(pdf_range) {
    auto *p=pdfOptions(SELF,API);
    auto first=GET_NEXT_INT(ARGS),end=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!p||first<0||first>=128||(end!=-1&&(end<=first||end>128))) return;
    p->first=static_cast<int>(first); p->end=static_cast<int>(end); RETURN->v_int=1;
}
CK_DLL_MFUN(pdf_outlines) {
    auto *p=pdfOptions(SELF,API);
    auto value=GET_NEXT_INT(ARGS);
    RETURN->v_int=p&&flag(value);
    if(RETURN->v_int) p->outlines=value!=0;
}
CK_DLL_MFUN(pdf_limit) {
    auto *p=pdfOptions(SELF,API);
    auto value=GET_NEXT_INT(ARGS);
    RETURN->v_int=p&&value>=0;
    if(RETURN->v_int) p->maxBytes=value;
}
CK_DLL_MFUN(pdf_bookmark) {
    RETURN->v_int=0;
    try {
        auto *p=pdfOptions(SELF,API);
        auto page=GET_NEXT_INT(ARGS);
        auto title=GET_NEXT_STRING_SAFE(ARGS);
        if(!p||page<0||page>=128||title.empty()||!validText(title,512)||p->bookmarks.size()>=1024) return;
        p->bookmarks.push_back({int(page),0,0,0,0,-1,std::move(title)});
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(pdf_link) {
    RETURN->v_int=0;
    try {
        auto *p=pdfOptions(SELF,API);
        auto page=GET_NEXT_INT(ARGS);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
        double w=GET_NEXT_FLOAT(ARGS),h=GET_NEXT_FLOAT(ARGS);
        auto target=GET_NEXT_INT(ARGS);
        auto uri=GET_NEXT_STRING_SAFE(ARGS);
        if(!p||page<0||page>=128||target< -1||target>=128||p->links.size()>=4096||
           !(x>=0&&y>=0&&w>0&&h>0&&x+w<=4096&&y+h<=4096)) return;
        if(target<0) {
            if(uri.size()>2048||std::any_of(uri.begin(),uri.end(),
               [](unsigned char ch) { return ch<=0x20||ch>=0x7f; })||
               (uri.rfind("https://",0)!=0&&uri.rfind("http://",0)!=0&&uri.rfind("mailto:",0)!=0)) return;
        } else if(!uri.empty()) return;
        p->links.push_back({int(page),x,y,w,h,int(target),std::move(uri)});
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_pdf) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(f) RETURN->v_int=saveFolioPdf(*f,path,PdfOptions{});
    } catch(...) {}
}
CK_DLL_MFUN(folio_pdf_options) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto *p=pdfOptions(GET_NEXT_OBJECT(ARGS),API);
        if(f&&p) RETURN->v_int=saveFolioPdf(*f,path,*p);
    } catch(...) {}
}
CK_DLL_MFUN(folio_validate) {
    auto *f=folio(SELF,API);
    RETURN->v_int=0;
    if(!f||f->pages.empty()) return;
    try {
        for(size_t i=0;i<f->pages.size();++i) {
            for(bool print:{false,true}) {
                SurfacePtr surface(cairo_recording_surface_create(CAIRO_CONTENT_COLOR_ALPHA,nullptr),
                                   cairo_surface_destroy);
                std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
                if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS||
                   !drawFolioPage(cr.get(),f->pages[i],i,f->pages.size(),print)||
                   cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return;
            }
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(folio_save) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        NativeWriter w;
        if(!f||!suffix(path,".ckfolio")||!encodeFolio(*f,w)) return;
        FILE *file=mediaio::openNew(path.c_str());
        if(!file) return;
        bool ok=std::fwrite(w.data.data(),1,w.data.size(),file)==w.data.size();
        if(std::fclose(file)!=0) ok=false;
        if(!ok) std::remove(path.c_str());
        RETURN->v_int=ok;
    } catch(...) {}
}
CK_DLL_MFUN(folio_load) {
    RETURN->v_int=0;
    try {
        auto *f=folio(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!f||!suffix(path,".ckfolio")) return;
        std::unique_ptr<FILE,decltype(&std::fclose)> file(std::fopen(path.c_str(),"rb"),std::fclose);
        if(!file) return;
        std::vector<unsigned char> data;
        unsigned char block[16384];
        for(size_t n;(n=std::fread(block,1,sizeof block,file.get()))>0;) {
            if(n>nativeLimit-data.size()) return;
            data.insert(data.end(),block,block+n);
        }
        Folio staged;
        if(std::ferror(file.get())||!decodeFolio(data,staged)) return;
        *f=std::move(staged); RETURN->v_int=1;
    } catch(...) {}
}

static bool registerFolio(Chuck_DL_Query *QUERY) {
    QUERY->begin_class(QUERY,"TextPdfOptions","Object");
    pdfOptionsOffset=QUERY->add_mvar(QUERY,"int","@textPdfOptionsNative",FALSE);
    if(pdfOptionsOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,pdf_options_ctor);
    QUERY->add_dtor(QUERY,pdf_options_dtor);
    QUERY->add_mfun(QUERY,pdf_range,"int","range");
    QUERY->add_arg(QUERY,"int","first");
    QUERY->add_arg(QUERY,"int","end");
    QUERY->add_mfun(QUERY,pdf_outlines,"int","outlineText");
    QUERY->add_arg(QUERY,"int","enabled");
    QUERY->add_mfun(QUERY,pdf_limit,"int","maxBytes");
    QUERY->add_arg(QUERY,"int","limit");
    QUERY->add_mfun(QUERY,pdf_bookmark,"int","bookmark");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"string","title");
    QUERY->add_mfun(QUERY,pdf_link,"int","link");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"float","height");
    QUERY->add_arg(QUERY,"int","target");
    QUERY->add_arg(QUERY,"string","uri");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextFolio","Object");
    folioOffset=QUERY->add_mvar(QUERY,"int","@folioNative",FALSE);
    if(folioOffset==CK_INVALID_OFFSET) return false;
    QUERY->add_ctor(QUERY,folio_ctor);
    QUERY->add_dtor(QUERY,folio_dtor);
    QUERY->add_mfun(QUERY,folio_count,"int","pages");
    QUERY->add_mfun(QUERY,folio_copy,"int","copyFrom");
    QUERY->add_arg(QUERY,"TextFolio","source");
    QUERY->add_mfun(QUERY,folio_insert,"int","insertPage");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextDocument","body");
    QUERY->add_arg(QUERY,"TextPage","style");
    QUERY->add_mfun(QUERY,folio_remove,"int","removePage");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,folio_duplicate,"int","duplicatePage");
    QUERY->add_arg(QUERY,"int","source");
    QUERY->add_arg(QUERY,"int","destination");
    QUERY->add_mfun(QUERY,folio_move,"int","movePage");
    QUERY->add_arg(QUERY,"int","source");
    QUERY->add_arg(QUERY,"int","destination");
    QUERY->add_mfun(QUERY,folio_get,"int","getPage");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextDocument","body");
    QUERY->add_arg(QUERY,"TextPage","style");
    QUERY->add_mfun(QUERY,folio_template,"int","applyTemplate");
    QUERY->add_arg(QUERY,"int","first");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_arg(QUERY,"TextPage","style");
    QUERY->add_mfun(QUERY,folio_section,"int","section");
    QUERY->add_arg(QUERY,"int","start");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_arg(QUERY,"int","firstLabel");
    QUERY->add_arg(QUERY,"string","prefix");
    QUERY->add_mfun(QUERY,folio_label,"string","label");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,folio_text,"int","addText");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"TextFrame","frame");
    QUERY->add_arg(QUERY,"TextDocument","content");
    QUERY->add_mfun(QUERY,folio_pixels,"int","addImage");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"TextFrame","frame");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,folio_replace_image,"int","replaceImage");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"int","layer");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int[]","rgba");
    QUERY->add_mfun(QUERY,folio_effects,"int","layerStyle");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","visible");
    QUERY->add_arg(QUERY,"int","printable");
    QUERY->add_arg(QUERY,"int","blend");
    QUERY->add_arg(QUERY,"int","shape");
    QUERY->add_arg(QUERY,"float","opacity");
    QUERY->add_arg(QUERY,"float","rotation");
    QUERY->add_arg(QUERY,"float","inset");
    QUERY->add_mfun(QUERY,folio_fit_image,"int","fitImage");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"int","layer");
    QUERY->add_arg(QUERY,"int","mode");
    QUERY->add_mfun(QUERY,folio_fit_frame,"int","fitFrame");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"int","layer");
    QUERY->add_mfun(QUERY,folio_layer_frame,"int","setLayerFrame");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextFrame","frame");
    QUERY->add_mfun(QUERY,folio_layer_move,"int","moveLayer");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"int","source");
    QUERY->add_arg(QUERY,"int","destination");
    QUERY->add_mfun(QUERY,folio_export,"int","exportPages");
    QUERY->add_arg(QUERY,"int","left");
    QUERY->add_arg(QUERY,"int","right");
    QUERY->add_arg(QUERY,"int","gap");
    QUERY->add_arg(QUERY,"int","printing");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,folio_pdf_options,"int","savePDF");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"TextPdfOptions","options");
    QUERY->add_mfun(QUERY,folio_pdf,"int","savePDF");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,folio_validate,"int","validate");
    QUERY->add_mfun(QUERY,folio_save,"int","saveNative");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,folio_load,"int","loadNative");
    QUERY->add_arg(QUERY,"string","path");
    return QUERY->end_class(QUERY);
}
