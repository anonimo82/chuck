// Procedural text foundation; offline Pango/Cairo layout, no markup parser.
#include "chuck_dl.h"
#include "../file_compat.h"
#include <algorithm>
#include <array>
#include <cstring>
#include <cstdio>
#include <pango/pangocairo.h>
#include <cairo-svg.h>
#include <cairo-pdf.h>
#include <string>
#include <vector>
#include <memory>
#include <cmath>
#include <cstdint>
#include <new>
#include <utility>
#include <limits>

namespace {
struct Style {
    std::string font="Sans";
    double size=16;
    int weight=400,italic=0,underline=0,strikethrough=0,script=0;
    t_CKINT rgb=0,background=-1;
    std::string features;
    double wordSpacing=0, outlineWidth=0, shadowX=0, shadowY=0;
    t_CKINT outlineColor=0, shadowColor=-1;
    double spacing=0,rise=0,opacity=1;
};
struct Run { std::string text; Style style; };
struct ParagraphStyle {
    int alignment=0;
    int wrapMode=0;
    int direction=0;
    double lineSpacing=0;
    double indent=0;
    double marginLeft=0;
    double marginRight=0;
    double marginTop=0;
    double marginBottom=0;
    std::array<int,128> tabs{};
    size_t tabCount=0;
    std::array<char,65> language{};
    double initialScale=1;
};
struct Container {
    double paddingLeft=0;
    double paddingRight=0;
    double paddingTop=0;
    double paddingBottom=0;
    double borderWidth=0;
    t_CKINT borderColor=0;
    t_CKINT backgroundColor=-1;
    double opacity=1;
};
struct ListStyle {
    std::string marker="*";
    t_CKINT mode=0;
    t_CKINT number=1;
    t_CKINT level=0;
    double levelIndent=20;
    double markerWidth=32;
};
std::string listLabel(const ListStyle &p) {
    if(p.mode==1) return "\xe2\x80\xa2";
    if(p.mode==2) return std::to_string(p.number)+".";
    if(p.mode==3) return p.marker;
    return "";
}
double listSpace(const ListStyle &p) { return p.mode?p.level*p.levelIndent+p.markerWidth:0; }
struct Paragraph { std::string text; Style style; size_t baseBytes=0; std::vector<Run> runs; ParagraphStyle layout; Container box; ListStyle list; };
// Value-owned tree: children are snapshots, not references to VM objects.
struct Node {
    int kind=0; // 0 group, 1 paragraph, 2 decorated container, 3 table, 4 grid, 5 list
    Paragraph paragraph;
    double gap=0;
    int columnGap=0,rowGap=0;
    int rows=0,cols=0;
    std::vector<double> weights;
    std::vector<Node> children;
};
struct NodeStats { size_t nodes=0,bytes=0; int depth=0; };
bool nodeStats(const Node &n,NodeStats &out,int depth=1) {
    if(depth>32||++out.nodes>4096) return false;
    out.depth=std::max(out.depth,depth);
    if(n.paragraph.text.size()>1048576-out.bytes) return false;
    out.bytes+=n.paragraph.text.size();
    if(n.kind==1&&!n.children.empty()) return false;
    if((n.kind==3||n.kind==4)&&(n.rows<1||n.cols<1||n.children.size()!=static_cast<size_t>(n.rows*n.cols)||n.weights.size()!=static_cast<size_t>(n.cols))) return false;
    for(const auto &child:n.children) if(!nodeStats(child,out,depth+1)) return false;
    return true;
}
bool nodeChildOK(const Node *n,t_CKINT i) {
    return n&&i>=0&&static_cast<uint64_t>(i)<n->children.size();
}
struct CellSpan { int row,col,rows,cols; };
struct Table {
    int rows=0,cols=0;
    std::vector<Paragraph> cells;
    std::vector<double> weights;
    size_t bytes=0;
    std::vector<int> rowMinimums;
    std::vector<CellSpan> spans;
    int columnGap=0,rowGap=0;
    bool grid=false;
};
bool cellOK(Table *t,t_CKINT row,t_CKINT col) {
    return t&&row>=0&&col>=0&&row<t->rows&&col<t->cols;
}
struct TableBlock { size_t after=0; Table table; size_t order=0; };
struct NodeBlock { size_t after=0; Node node; size_t order=0; };
struct PageStyle {
    t_CKINT width=640;
    t_CKINT height=480;
    t_CKINT marginLeft=0;
    t_CKINT marginRight=0;
    t_CKINT marginTop=0;
    t_CKINT marginBottom=0;
    t_CKINT backgroundColor=16777215;
    std::vector<t_CKINT> breaks;
    Paragraph header,footer;
    int headerHeight=0,footerHeight=0;
    t_CKINT numbering=0,firstNumber=1,splitParagraphs=0,splitTables=0;
    std::string numberPrefix;
};
struct FrameStyle { t_CKINT x=0,y=0,width=320,height=240,page=0; Container box; double baselineStep=0,baselineOrigin=0; };
struct FlowSlice { size_t start=0,end=0; int bottom=0; };
struct FrameFlow { std::vector<FrameStyle> frames; Paragraph source; std::vector<FlowSlice> slices; size_t consumed=0,selectionAnchor=0,selectionFocus=0; bool planned=false; };
struct Document { std::vector<Paragraph> paragraphs; size_t bytes=0,runs=0; std::vector<TableBlock> tables; size_t tableCells=0,tableBytes=0; std::vector<NodeBlock> nodes; size_t nextOrder=0; };
t_CKUINT styleOffset=0,docOffset=0,runOffset=0,paragraphStyleOffset=0,containerOffset=0,listOffset=0,tableOffset=0,gridOffset=0,pageOffset=0,nodeOffset=0,frameOffset=0,flowOffset=0;
FrameFlow *flowState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<FrameFlow *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,flowOffset))):nullptr;
}
FrameStyle *frameState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<FrameStyle *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,frameOffset))):nullptr;
}
Node *nodeState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<Node *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,nodeOffset))):nullptr;
}
PageStyle *pageState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<PageStyle *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,pageOffset))):nullptr;
}
Table *gridState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<Table *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,gridOffset))):nullptr;
}
Table *tableState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<Table *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,tableOffset))):nullptr;
}
ListStyle *listState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<ListStyle *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,listOffset))):nullptr;
}
Container *containerState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<Container *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,containerOffset))):nullptr;
}
ParagraphStyle *paragraphStyleState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<ParagraphStyle *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,paragraphStyleOffset))):nullptr;
}
Run *runState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<Run *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,runOffset))):nullptr;
}
Style *styleState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<Style *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,styleOffset))):nullptr;
}
Document *docState(Chuck_Object *self,CK_DL_API API) {
    return self?reinterpret_cast<Document *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,docOffset))):nullptr;
}
bool validText(const std::string &s,size_t limit) {
    return s.size()<=limit && s.find('\0')==std::string::npos &&
        g_utf8_validate(s.data(),static_cast<gssize>(s.size()),nullptr);
}
bool indexOK(Document *d,t_CKINT i) {
    return d&&i>=0&&static_cast<uint64_t>(i)<d->paragraphs.size();
}
}
CK_DLL_CTOR(text_style_ctor) {
    static_assert(sizeof(t_CKUINT)>=sizeof(uintptr_t),"ChucK integer must hold pointer");
    OBJ_MEMBER_UINT(SELF,styleOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,styleOffset)=reinterpret_cast<uintptr_t>(new Style); } catch(...) {}
}
CK_DLL_DTOR(text_style_dtor) { delete styleState(SELF,API); OBJ_MEMBER_UINT(SELF,styleOffset)=0; }
CK_DLL_CTOR(text_doc_ctor) {
    OBJ_MEMBER_UINT(SELF,docOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,docOffset)=reinterpret_cast<uintptr_t>(new Document); } catch(...) {}
}
CK_DLL_DTOR(text_doc_dtor) { delete docState(SELF,API); OBJ_MEMBER_UINT(SELF,docOffset)=0; }
CK_DLL_MFUN(text_style_font_get) {
    auto *p=styleState(SELF,API);
    RETURN->v_string=API->object->create_string(VM,p?p->font.c_str():"",FALSE);
}
CK_DLL_MFUN(text_style_font_set) {
    RETURN->v_string=API->object->create_string(VM,"",FALSE);
    try {
        auto *p=styleState(SELF,API); auto v=GET_NEXT_STRING_SAFE(ARGS);
        if(p&&!v.empty()&&validText(v,256)) { p->font=v; RETURN->v_string=API->object->create_string(VM,p->font.c_str(),FALSE); }
    } catch(...) {}
}
CK_DLL_MFUN(text_style_size_get) {
    auto *p=styleState(SELF,API); RETURN->v_float=p?p->size:-1;
}
CK_DLL_MFUN(text_style_size_set) {
    auto *p=styleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS);
    RETURN->v_float=-1;
    if(p&&std::isfinite(v)&&v>=1&&v<=512) RETURN->v_float=p->size=v;
}
#define TEXT_INT_PROPERTY(NAME,MEMBER,MAXIMUM) \
CK_DLL_MFUN(text_style_##NAME##_get) { auto *p=styleState(SELF,API); RETURN->v_int=p?p->MEMBER:-1; } \
CK_DLL_MFUN(text_style_##NAME##_set) { auto *p=styleState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1; if(p&&v>=0&&v<=MAXIMUM) RETURN->v_int=p->MEMBER=v; }
TEXT_INT_PROPERTY(italic,italic,1)
TEXT_INT_PROPERTY(underline,underline,1)
TEXT_INT_PROPERTY(color,rgb,0xffffff)
CK_DLL_MFUN(text_style_bold_get) {
    auto *p=styleState(SELF,API); RETURN->v_int=p?(p->weight>=700):-1;
}
CK_DLL_MFUN(text_style_bold_set) {
    auto *p=styleState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&(v==0||v==1)) { p->weight=v?700:400; RETURN->v_int=v; }
}
CK_DLL_MFUN(text_style_weight_get) {
    auto *p=styleState(SELF,API); RETURN->v_int=p?p->weight:-1;
}
CK_DLL_MFUN(text_style_weight_set) {
    auto *p=styleState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=100&&v<=1000) RETURN->v_int=p->weight=v;
}
TEXT_INT_PROPERTY(strikethrough,strikethrough,1)
TEXT_INT_PROPERTY(script,script,2)
CK_DLL_MFUN(text_style_backgroundColor_get) {
    auto *p=styleState(SELF,API); RETURN->v_int=p?p->background:-1;
}
CK_DLL_MFUN(text_style_backgroundColor_set) {
    auto *p=styleState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-2;
    if(p&&v>=-1&&v<=0xffffff) RETURN->v_int=p->background=v;
}
CK_DLL_MFUN(text_style_letterSpacing_get) {
    auto *p=styleState(SELF,API); RETURN->v_float=p?p->spacing:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_style_letterSpacing_set) {
    auto *p=styleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS);
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=-32&&v<=128) RETURN->v_float=p->spacing=v;
}
CK_DLL_MFUN(text_style_baselineShift_get) {
    auto *p=styleState(SELF,API); RETURN->v_float=p?p->rise:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_style_baselineShift_set) {
    auto *p=styleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS);
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=-512&&v<=512) RETURN->v_float=p->rise=v;
}
CK_DLL_MFUN(text_style_opacity_get) {
    auto *p=styleState(SELF,API); RETURN->v_float=p?p->opacity:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_style_opacity_set) {
    auto *p=styleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS);
    RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=1) RETURN->v_float=p->opacity=v;
}
CK_DLL_MFUN(text_style_inherit) {
    RETURN->v_int=0;
    try {
        auto *p=styleState(SELF,API); auto *other=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(p&&other) { Style copy=*other; *p=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_add) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto s=GET_NEXT_STRING_SAFE(ARGS);
        auto *p=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(!d||!p||d->paragraphs.size()>=4096||!validText(s,65536)||d->bytes+s.size()>1048576) return;
        d->paragraphs.push_back({s,*p,s.size(),{}}); d->bytes+=s.size(); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_count) {
    auto *d=docState(SELF,API); RETURN->v_int=d?static_cast<t_CKINT>(d->paragraphs.size()):0;
}
CK_DLL_MFUN(text_doc_text) {
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS);
    RETURN->v_string=API->object->create_string(VM,indexOK(d,i)?d->paragraphs[i].text.c_str():"",FALSE);
}
CK_DLL_MFUN(text_doc_replace) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto s=GET_NEXT_STRING_SAFE(ARGS);
        if(!indexOK(d,i)||!validText(s,65536)||d->bytes-d->paragraphs[i].text.size()+s.size()>1048576) return;
        auto old=d->paragraphs[i].text.size(),next=s.size();
        auto &p=d->paragraphs[i]; p.text.swap(s); p.baseBytes=next; d->runs-=p.runs.size(); p.runs.clear(); d->bytes=d->bytes-old+next; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_style) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *p=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(indexOK(d,i)&&p) { Style copy=*p; d->paragraphs[i].style=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_remove) {
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); RETURN->v_int=0;
    if(indexOK(d,i)) { d->bytes-=d->paragraphs[i].text.size(); d->runs-=d->paragraphs[i].runs.size(); d->paragraphs.erase(d->paragraphs.begin()+i); for(auto &b:d->tables) if(b.after>static_cast<size_t>(i)) --b.after; for(auto &b:d->nodes) if(b.after>static_cast<size_t>(i)) --b.after; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_doc_clear) {
    if(auto *d=docState(SELF,API)) { d->paragraphs.clear(); d->bytes=0; d->runs=0; d->tables.clear(); d->tableCells=0; d->tableBytes=0; d->nodes.clear(); d->nextOrder=0; }
}
CK_DLL_CTOR(text_run_ctor) {
    OBJ_MEMBER_UINT(SELF,runOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,runOffset)=reinterpret_cast<uintptr_t>(new Run); } catch(...) {}
}
CK_DLL_DTOR(text_run_dtor) { delete runState(SELF,API); OBJ_MEMBER_UINT(SELF,runOffset)=0; }
CK_DLL_MFUN(text_run_set) {
    RETURN->v_int=0;
    try {
        auto *p=runState(SELF,API); auto s=GET_NEXT_STRING_SAFE(ARGS); auto *style=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(p&&style&&validText(s,65536)) { Run next{s,*style}; *p=std::move(next); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_run_text) {
    auto *p=runState(SELF,API);
    RETURN->v_string=API->object->create_string(VM,p?p->text.c_str():"",FALSE);
}
CK_DLL_MFUN(text_run_style) {
    RETURN->v_int=0;
    try {
        auto *p=runState(SELF,API); auto *s=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(p&&s) { Style copy=*s; p->style=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_run_replace) {
    RETURN->v_int=0;
    try {
        auto *p=runState(SELF,API); auto s=GET_NEXT_STRING_SAFE(ARGS);
        if(p&&validText(s,65536)) { p->text.swap(s); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_append_run) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *r=runState(GET_NEXT_OBJECT(ARGS),API);
        if(!indexOK(d,i)||!r||r->text.empty()||d->runs>=16384) return;
        auto &p=d->paragraphs[i];
        if(p.runs.size()>=1024||p.text.size()+r->text.size()>65536||d->bytes+r->text.size()>1048576) return;
        auto next=p.text+r->text;
        p.runs.push_back(*r); p.text.swap(next); d->bytes+=r->text.size(); ++d->runs; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_run_count) {
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=indexOK(d,i)?static_cast<t_CKINT>(d->paragraphs[i].runs.size()):-1;
}
CK_DLL_MFUN(text_doc_run_text) {
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS),j=GET_NEXT_INT(ARGS);
    RETURN->v_string=API->object->create_string(VM,indexOK(d,i)&&j>=0&&static_cast<size_t>(j)<d->paragraphs[i].runs.size()?d->paragraphs[i].runs[j].text.c_str():"",FALSE);
}
CK_DLL_MFUN(text_doc_set_run_style) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS),j=GET_NEXT_INT(ARGS); auto *s=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(indexOK(d,i)&&s&&j>=0&&static_cast<size_t>(j)<d->paragraphs[i].runs.size()) {
            Style copy=*s; d->paragraphs[i].runs[j].style=std::move(copy); RETURN->v_int=1;
        }
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_replace_run) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS),j=GET_NEXT_INT(ARGS); auto *r=runState(GET_NEXT_OBJECT(ARGS),API);
        if(!indexOK(d,i)||!r||r->text.empty()) return;
        auto &p=d->paragraphs[i];
        if(j<0||static_cast<size_t>(j)>=p.runs.size()) return;
        size_t old=p.runs[j].text.size(),nextSize=p.text.size()-old+r->text.size();
        if(nextSize>65536||d->bytes-old+r->text.size()>1048576) return;
        Run copy=*r; size_t offset=p.baseBytes;
        for(size_t k=0;k<static_cast<size_t>(j);++k) offset+=p.runs[k].text.size();
        auto next=p.text; next.replace(offset,old,copy.text);
        p.runs[j]=std::move(copy); p.text.swap(next); d->bytes=d->bytes-old+r->text.size(); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_remove_run) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS),j=GET_NEXT_INT(ARGS);
        if(!indexOK(d,i)) return;
        auto &p=d->paragraphs[i];
        if(j<0||static_cast<size_t>(j)>=p.runs.size()) return;
        size_t offset=p.baseBytes,old=p.runs[j].text.size();
        for(size_t k=0;k<static_cast<size_t>(j);++k) offset+=p.runs[k].text.size();
        p.text.erase(offset,old); p.runs.erase(p.runs.begin()+j); d->bytes-=old; --d->runs; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_CTOR(text_paragraph_style_ctor) {
    OBJ_MEMBER_UINT(SELF,paragraphStyleOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,paragraphStyleOffset)=reinterpret_cast<uintptr_t>(new ParagraphStyle); } catch(...) {}
}
CK_DLL_DTOR(text_paragraph_style_dtor) { delete paragraphStyleState(SELF,API); OBJ_MEMBER_UINT(SELF,paragraphStyleOffset)=0; }
CK_DLL_MFUN(text_paragraph_style_inherit) {
    RETURN->v_int=0;
    auto *p=paragraphStyleState(SELF,API); auto *s=paragraphStyleState(GET_NEXT_OBJECT(ARGS),API);
    if(p&&s) { *p=*s; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_paragraph_tabs) {
    auto *style=paragraphStyleState(SELF,API);
    auto values=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    RETURN->v_int=0;
    if(!style||!values) return;
    auto count=API->object->array_int_size(values);
    if(count>128) return;
    std::array<int,128> tabs{};
    for(t_CKINT i=0;i<count;++i) {
        auto tab=API->object->array_int_get_idx(values,i);
        if(tab<1||tab>4096||(i&&tab<=tabs[i-1])) return;
        tabs[i]=static_cast<int>(tab);
    }
    style->tabs=tabs;
    style->tabCount=count;
    RETURN->v_int=1;
}
CK_DLL_MFUN(text_paragraph_language) {
    auto *style=paragraphStyleState(SELF,API);
    auto *value=GET_NEXT_STRING(ARGS);
    RETURN->v_int=0;
    if(!style||!value) return;
    const char *tag=API->object->str(value);
    size_t size=std::strlen(tag);
    if(size>64||std::strspn(tag,"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-")!=size) return;
    std::memcpy(style->language.data(),tag,size+1);
    RETURN->v_int=1;
}
CK_DLL_MFUN(text_paragraph_initial_scale) {
    auto *style=paragraphStyleState(SELF,API);
    auto scale=GET_NEXT_FLOAT(ARGS);
    RETURN->v_int=0;
    if(style&&scale>=1&&scale<=4) { style->initialScale=scale; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_doc_apply_paragraph_layout) {
    auto *doc=docState(SELF,API);
    auto begin=GET_NEXT_INT(ARGS),end=GET_NEXT_INT(ARGS);
    auto *style=paragraphStyleState(GET_NEXT_OBJECT(ARGS),API);
    RETURN->v_int=0;
    if(!doc||!style||begin<0||end<begin||static_cast<size_t>(end)>doc->paragraphs.size()) return;
    for(t_CKINT i=begin;i<end;++i) doc->paragraphs[i].layout=*style;
    RETURN->v_int=1;
}
CK_DLL_MFUN(text_doc_set_paragraph_layout) {
    RETURN->v_int=0;
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *p=paragraphStyleState(GET_NEXT_OBJECT(ARGS),API);
    if(indexOK(d,i)&&p) { d->paragraphs[i].layout=*p; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_doc_get_paragraph_layout) {
    RETURN->v_int=0;
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *p=paragraphStyleState(GET_NEXT_OBJECT(ARGS),API);
    if(indexOK(d,i)&&p) { *p=d->paragraphs[i].layout; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_paragraph_alignment_get) {
    auto *p=paragraphStyleState(SELF,API); RETURN->v_int=p?p->alignment:-1;
}
CK_DLL_MFUN(text_paragraph_alignment_set) {
    auto *p=paragraphStyleState(SELF,API); t_CKINT v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=3) RETURN->v_int=p->alignment=v;
}
CK_DLL_MFUN(text_paragraph_wrapMode_get) {
    auto *p=paragraphStyleState(SELF,API); RETURN->v_int=p?p->wrapMode:-1;
}
CK_DLL_MFUN(text_paragraph_wrapMode_set) {
    auto *p=paragraphStyleState(SELF,API); t_CKINT v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=2) RETURN->v_int=p->wrapMode=v;
}
CK_DLL_MFUN(text_paragraph_direction_get) {
    auto *p=paragraphStyleState(SELF,API); RETURN->v_int=p?p->direction:-1;
}
CK_DLL_MFUN(text_paragraph_direction_set) {
    auto *p=paragraphStyleState(SELF,API); t_CKINT v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=2) RETURN->v_int=p->direction=v;
}
CK_DLL_MFUN(text_paragraph_lineSpacing_get) {
    auto *p=paragraphStyleState(SELF,API); RETURN->v_float=p?p->lineSpacing:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_paragraph_lineSpacing_set) {
    auto *p=paragraphStyleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=512) RETURN->v_float=p->lineSpacing=v;
}
CK_DLL_MFUN(text_paragraph_indent_get) {
    auto *p=paragraphStyleState(SELF,API); RETURN->v_float=p?p->indent:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_paragraph_indent_set) {
    auto *p=paragraphStyleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=-1024&&v<=1024) RETURN->v_float=p->indent=v;
}
CK_DLL_MFUN(text_paragraph_marginLeft_get) {
    auto *p=paragraphStyleState(SELF,API); RETURN->v_float=p?p->marginLeft:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_paragraph_marginLeft_set) {
    auto *p=paragraphStyleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=2048) RETURN->v_float=p->marginLeft=v;
}
CK_DLL_MFUN(text_paragraph_marginRight_get) {
    auto *p=paragraphStyleState(SELF,API); RETURN->v_float=p?p->marginRight:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_paragraph_marginRight_set) {
    auto *p=paragraphStyleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=2048) RETURN->v_float=p->marginRight=v;
}
CK_DLL_MFUN(text_paragraph_marginTop_get) {
    auto *p=paragraphStyleState(SELF,API); RETURN->v_float=p?p->marginTop:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_paragraph_marginTop_set) {
    auto *p=paragraphStyleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=2048) RETURN->v_float=p->marginTop=v;
}
CK_DLL_MFUN(text_paragraph_marginBottom_get) {
    auto *p=paragraphStyleState(SELF,API); RETURN->v_float=p?p->marginBottom:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_paragraph_marginBottom_set) {
    auto *p=paragraphStyleState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=2048) RETURN->v_float=p->marginBottom=v;
}
CK_DLL_CTOR(text_container_ctor) {
    OBJ_MEMBER_UINT(SELF,containerOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,containerOffset)=reinterpret_cast<uintptr_t>(new Container); } catch(...) {}
}
CK_DLL_DTOR(text_container_dtor) { delete containerState(SELF,API); OBJ_MEMBER_UINT(SELF,containerOffset)=0; }
CK_DLL_MFUN(text_container_inherit) {
    RETURN->v_int=0;
    auto *p=containerState(SELF,API); auto *s=containerState(GET_NEXT_OBJECT(ARGS),API);
    if(p&&s) { *p=*s; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_doc_set_container) {
    RETURN->v_int=0;
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *p=containerState(GET_NEXT_OBJECT(ARGS),API);
    if(indexOK(d,i)&&p) { d->paragraphs[i].box=*p; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_doc_get_container) {
    RETURN->v_int=0;
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *p=containerState(GET_NEXT_OBJECT(ARGS),API);
    if(indexOK(d,i)&&p) { *p=d->paragraphs[i].box; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_container_paddingLeft_get) {
    auto *p=containerState(SELF,API); RETURN->v_float=p?p->paddingLeft:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_container_paddingLeft_set) {
    auto *p=containerState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=512) RETURN->v_float=p->paddingLeft=v;
}
CK_DLL_MFUN(text_container_paddingRight_get) {
    auto *p=containerState(SELF,API); RETURN->v_float=p?p->paddingRight:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_container_paddingRight_set) {
    auto *p=containerState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=512) RETURN->v_float=p->paddingRight=v;
}
CK_DLL_MFUN(text_container_paddingTop_get) {
    auto *p=containerState(SELF,API); RETURN->v_float=p?p->paddingTop:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_container_paddingTop_set) {
    auto *p=containerState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=512) RETURN->v_float=p->paddingTop=v;
}
CK_DLL_MFUN(text_container_paddingBottom_get) {
    auto *p=containerState(SELF,API); RETURN->v_float=p?p->paddingBottom:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_container_paddingBottom_set) {
    auto *p=containerState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=512) RETURN->v_float=p->paddingBottom=v;
}
CK_DLL_MFUN(text_container_borderWidth_get) {
    auto *p=containerState(SELF,API); RETURN->v_float=p?p->borderWidth:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_container_borderWidth_set) {
    auto *p=containerState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=128) RETURN->v_float=p->borderWidth=v;
}
CK_DLL_MFUN(text_container_borderColor_get) {
    auto *p=containerState(SELF,API); RETURN->v_int=p?p->borderColor:-1;
}
CK_DLL_MFUN(text_container_borderColor_set) {
    auto *p=containerState(SELF,API); t_CKINT v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=16777215) RETURN->v_int=p->borderColor=v;
}
CK_DLL_MFUN(text_container_backgroundColor_get) {
    auto *p=containerState(SELF,API); RETURN->v_int=p?p->backgroundColor:-2;
}
CK_DLL_MFUN(text_container_backgroundColor_set) {
    auto *p=containerState(SELF,API); t_CKINT v=GET_NEXT_INT(ARGS); RETURN->v_int=-2;
    if(p&&v>=-1&&v<=16777215) RETURN->v_int=p->backgroundColor=v;
}
CK_DLL_MFUN(text_container_opacity_get) {
    auto *p=containerState(SELF,API); RETURN->v_float=p?p->opacity:std::numeric_limits<double>::quiet_NaN();
}
CK_DLL_MFUN(text_container_opacity_set) {
    auto *p=containerState(SELF,API); double v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=1) RETURN->v_float=p->opacity=v;
}
CK_DLL_CTOR(text_list_ctor) {
    OBJ_MEMBER_UINT(SELF,listOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,listOffset)=reinterpret_cast<uintptr_t>(new ListStyle); } catch(...) {}
}
CK_DLL_DTOR(text_list_dtor) { delete listState(SELF,API); OBJ_MEMBER_UINT(SELF,listOffset)=0; }
CK_DLL_MFUN(text_list_marker_get) {
    auto *p=listState(SELF,API);
    RETURN->v_string=API->object->create_string(VM,p?p->marker.c_str():"",FALSE);
}
CK_DLL_MFUN(text_list_marker_set) {
    RETURN->v_string=API->object->create_string(VM,"",FALSE);
    try {
        auto *p=listState(SELF,API); auto v=GET_NEXT_STRING_SAFE(ARGS);
        if(p&&!v.empty()&&validText(v,64)&&v.find_first_of("\r\n\t")==std::string::npos) {
            p->marker=v; RETURN->v_string=API->object->create_string(VM,v.c_str(),FALSE);
        }
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_set_list) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *p=listState(GET_NEXT_OBJECT(ARGS),API);
        if(indexOK(d,i)&&p) { ListStyle copy=*p; d->paragraphs[i].list=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_get_list) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *p=listState(GET_NEXT_OBJECT(ARGS),API);
        if(indexOK(d,i)&&p) { ListStyle copy=d->paragraphs[i].list; *p=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_list_label) {
    std::string label;
    try { auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); if(indexOK(d,i)) label=listLabel(d->paragraphs[i].list); } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,label.c_str(),FALSE);
}
CK_DLL_MFUN(text_list_mode_get) { auto *p=listState(SELF,API); RETURN->v_int=p?p->mode:-1; }
CK_DLL_MFUN(text_list_mode_set) {
    auto *p=listState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=3) RETURN->v_int=p->mode=v;
}
CK_DLL_MFUN(text_list_number_get) { auto *p=listState(SELF,API); RETURN->v_int=p?p->number:-1; }
CK_DLL_MFUN(text_list_number_set) {
    auto *p=listState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=1&&v<=999999) RETURN->v_int=p->number=v;
}
CK_DLL_MFUN(text_list_level_get) { auto *p=listState(SELF,API); RETURN->v_int=p?p->level:-1; }
CK_DLL_MFUN(text_list_level_set) {
    auto *p=listState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=16) RETURN->v_int=p->level=v;
}
CK_DLL_MFUN(text_list_levelIndent_get) { auto *p=listState(SELF,API); RETURN->v_float=p?p->levelIndent:std::numeric_limits<double>::quiet_NaN(); }
CK_DLL_MFUN(text_list_levelIndent_set) {
    auto *p=listState(SELF,API); auto v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=0&&v<=128) RETURN->v_float=p->levelIndent=v;
}
CK_DLL_MFUN(text_list_markerWidth_get) { auto *p=listState(SELF,API); RETURN->v_float=p?p->markerWidth:std::numeric_limits<double>::quiet_NaN(); }
CK_DLL_MFUN(text_list_markerWidth_set) {
    auto *p=listState(SELF,API); auto v=GET_NEXT_FLOAT(ARGS); RETURN->v_float=std::numeric_limits<double>::quiet_NaN();
    if(p&&std::isfinite(v)&&v>=1&&v<=512) RETURN->v_float=p->markerWidth=v;
}
CK_DLL_CTOR(text_table_ctor) {
    OBJ_MEMBER_UINT(SELF,tableOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,tableOffset)=reinterpret_cast<uintptr_t>(new Table); } catch(...) {}
}
CK_DLL_DTOR(text_table_dtor) { delete tableState(SELF,API); OBJ_MEMBER_UINT(SELF,tableOffset)=0; }
CK_DLL_MFUN(text_table_create) {
    RETURN->v_int=0;
    try {
        auto *t=tableState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
        if(!t||r<1||r>256||c<1||c>32||r*c>1024) return;
        Table next; next.rows=r; next.cols=c;
        next.cells.resize(r*c); next.weights.assign(c,1.0);
        for(auto &p:next.cells) { p.box.borderWidth=1; p.box.paddingLeft=4; p.box.paddingRight=4; p.box.paddingTop=4; p.box.paddingBottom=4; }
        *t=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_table_rows) { auto *t=tableState(SELF,API); RETURN->v_int=t?t->rows:0; }
CK_DLL_MFUN(text_table_cols) { auto *t=tableState(SELF,API); RETURN->v_int=t?t->cols:0; }
CK_DLL_MFUN(text_table_set_cell) {
    RETURN->v_int=0;
    try {
        auto *t=tableState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
        auto text=GET_NEXT_STRING_SAFE(ARGS); auto *st=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(!cellOK(t,r,c)||!st||!validText(text,65536)) return;
        auto &p=t->cells[r*t->cols+c]; size_t next=t->bytes-p.text.size()+text.size();
        if(next>1048576) return;
        Paragraph copy=p; copy.text=std::move(text); copy.baseBytes=copy.text.size(); copy.runs.clear(); copy.style=*st;
        p=std::move(copy); t->bytes=next; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_table_cell_text) {
    auto *t=tableState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
    RETURN->v_string=API->object->create_string(VM,cellOK(t,r,c)?t->cells[r*t->cols+c].text.c_str():"",FALSE);
}
CK_DLL_MFUN(text_table_layout) {
    RETURN->v_int=0;
    auto *t=tableState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS); auto *p=paragraphStyleState(GET_NEXT_OBJECT(ARGS),API);
    if(cellOK(t,r,c)&&p) { t->cells[r*t->cols+c].layout=*p; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_table_box) {
    RETURN->v_int=0;
    auto *t=tableState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS); auto *p=containerState(GET_NEXT_OBJECT(ARGS),API);
    if(cellOK(t,r,c)&&p) { t->cells[r*t->cols+c].box=*p; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_table_weight_get) {
    auto *t=tableState(SELF,API); auto c=GET_NEXT_INT(ARGS);
    RETURN->v_float=t&&c>=0&&c<t->cols?t->weights[c]:-1;
}
CK_DLL_MFUN(text_table_weight_set) {
    auto *t=tableState(SELF,API); auto c=GET_NEXT_INT(ARGS); double w=GET_NEXT_FLOAT(ARGS);
    RETURN->v_float=-1;
    if(t&&c>=0&&c<t->cols&&std::isfinite(w)&&w>=0.01&&w<=100) RETURN->v_float=t->weights[c]=w;
}
namespace {
bool addCellSpan(Table &table,CellSpan span) {
    if(span.rows==1&&span.cols==1) return false;
    for(const auto &other:table.spans) {
        if(span.row<other.row+other.rows&&other.row<span.row+span.rows&&
           span.col<other.col+other.cols&&other.col<span.col+span.cols) return false;
    }
    table.spans.push_back(span);
    return true;
}
bool editTableAxis(Table &table,int axis,t_CKINT position,bool insert) {
    int length=axis==0?table.rows:table.cols;
    if(position<0||position>=length+(insert?1:0)||(!insert&&length==1)) return false;
    int rows=table.rows+(axis==0?(insert?1:-1):0);
    int cols=table.cols+(axis==1?(insert?1:-1):0);
    if(rows>256||cols>32||rows*cols>1024) return false;
    Table next=table;
    next.rows=rows; next.cols=cols; next.bytes=0;
    next.cells.clear(); next.cells.resize(rows*cols);
    for(int r=0;r<rows;++r) for(int c=0;c<cols;++c) {
        auto &cell=next.cells[r*cols+c];
        int index=axis==0?r:c;
        if(insert&&index==position) {
            cell.box.borderWidth=1;
            cell.box.paddingLeft=cell.box.paddingRight=cell.box.paddingTop=cell.box.paddingBottom=4;
        } else {
            int offset=index>=position?(insert?-1:1):0;
            int oldRow=r+(axis==0?offset:0),oldCol=c+(axis==1?offset:0);
            cell=table.cells[oldRow*table.cols+oldCol];
            next.bytes+=cell.text.size();
        }
    }
    if(axis==0&&!next.rowMinimums.empty()) {
        auto at=next.rowMinimums.begin()+position;
        if(insert) next.rowMinimums.insert(at,0); else next.rowMinimums.erase(at);
    }
    if(axis==1) {
        auto at=next.weights.begin()+position;
        if(insert) next.weights.insert(at,1); else next.weights.erase(at);
    }
    for(auto &span:next.spans) {
        auto &start=axis==0?span.row:span.col;
        auto &count=axis==0?span.rows:span.cols;
        if(insert) {
            if(position<=start) ++start;
            else if(position<start+count) ++count;
        } else if(position<start) --start;
        else if(position<start+count) --count;
    }
    next.spans.erase(std::remove_if(next.spans.begin(),next.spans.end(),
        [](const CellSpan &span) { return !span.rows||!span.cols||(span.rows==1&&span.cols==1); }),
        next.spans.end());
    table=std::move(next);
    return true;
}
}
CK_DLL_MFUN(text_table_edit_axis) {
    auto *table=tableState(SELF,API);
    auto axis=GET_NEXT_INT(ARGS),position=GET_NEXT_INT(ARGS),insert=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!table||table->cells.empty()||(axis!=0&&axis!=1)||(insert!=0&&insert!=1)) return;
    try { RETURN->v_int=editTableAxis(*table,static_cast<int>(axis),position,insert!=0); } catch(...) {}
}
CK_DLL_MFUN(text_table_row_minimum) {
    auto *table=tableState(SELF,API);
    auto row=GET_NEXT_INT(ARGS),height=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!cellOK(table,row,0)||height<0||height>4096) return;
    try {
        if(table->rowMinimums.empty()) table->rowMinimums.resize(table->rows);
        table->rowMinimums[row]=static_cast<int>(height);
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_table_merge) {
    auto *table=tableState(SELF,API);
    auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS),rows=GET_NEXT_INT(ARGS),cols=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!cellOK(table,r,c)||rows<1||cols<1||rows>table->rows-r||cols>table->cols-c) return;
    try { RETURN->v_int=addCellSpan(*table,{int(r),int(c),int(rows),int(cols)}); } catch(...) {}
}
CK_DLL_MFUN(text_table_split) {
    auto *table=tableState(SELF,API);
    auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!cellOK(table,r,c)) return;
    auto span=std::find_if(table->spans.begin(),table->spans.end(),
        [&](const CellSpan &v) { return v.row==r&&v.col==c; });
    if(span==table->spans.end()) return;
    table->spans.erase(span);
    RETURN->v_int=1;
}
CK_DLL_MFUN(text_table_copy) {
    auto *table=tableState(SELF,API);
    auto *source=tableState(GET_NEXT_OBJECT(ARGS),API);
    RETURN->v_int=0;
    if(!table||!source) return;
    try { Table snapshot=*source; *table=std::move(snapshot); RETURN->v_int=1; } catch(...) {}
}
CK_DLL_MFUN(text_table_cell_flow) {
    auto *flow=flowState(SELF,API);
    auto *table=tableState(GET_NEXT_OBJECT(ARGS),API);
    auto row=GET_NEXT_INT(ARGS),col=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!cellOK(table,row,col)||!flow) return;
    auto &cell=table->cells[row*table->cols+col];
    auto bytes=table->bytes-cell.text.size()+flow->source.text.size();
    size_t runs=flow->source.runs.size();
    for(const auto &entry:table->cells) if(&entry!=&cell) runs+=entry.runs.size();
    if(bytes>1048576||runs>16384) return;
    try {
        Paragraph next=flow->source;
        next.box=cell.box; next.layout=cell.layout;
        cell=std::move(next); table->bytes=bytes; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_CTOR(text_grid_ctor) {
    OBJ_MEMBER_UINT(SELF,gridOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,gridOffset)=reinterpret_cast<uintptr_t>(new Table); } catch(...) {}
}
CK_DLL_DTOR(text_grid_dtor) { delete gridState(SELF,API); OBJ_MEMBER_UINT(SELF,gridOffset)=0; }
CK_DLL_MFUN(text_grid_create) {
    RETURN->v_int=0;
    try {
        auto *t=gridState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
        if(!t||r<1||r>256||c<1||c>32||r*c>1024) return;
        Table next; next.rows=r; next.cols=c; next.grid=true;
        next.cells.resize(r*c); next.weights.assign(c,1.0);
        *t=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_grid_rows) { auto *t=gridState(SELF,API); RETURN->v_int=t?t->rows:0; }
CK_DLL_MFUN(text_grid_cols) { auto *t=gridState(SELF,API); RETURN->v_int=t?t->cols:0; }
CK_DLL_MFUN(text_grid_set_cell) {
    RETURN->v_int=0;
    try {
        auto *t=gridState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
        auto text=GET_NEXT_STRING_SAFE(ARGS); auto *st=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(!cellOK(t,r,c)||!st||!validText(text,65536)) return;
        auto &p=t->cells[r*t->cols+c]; size_t next=t->bytes-p.text.size()+text.size();
        if(next>1048576) return;
        Paragraph copy=p; copy.text=std::move(text); copy.baseBytes=copy.text.size(); copy.style=*st;
        p=std::move(copy); t->bytes=next; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_grid_cell_text) {
    auto *t=gridState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
    RETURN->v_string=API->object->create_string(VM,cellOK(t,r,c)?t->cells[r*t->cols+c].text.c_str():"",FALSE);
}
CK_DLL_MFUN(text_grid_layout) {
    RETURN->v_int=0;
    auto *t=gridState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS); auto *p=paragraphStyleState(GET_NEXT_OBJECT(ARGS),API);
    if(cellOK(t,r,c)&&p) { t->cells[r*t->cols+c].layout=*p; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_grid_box) {
    RETURN->v_int=0;
    auto *t=gridState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS); auto *p=containerState(GET_NEXT_OBJECT(ARGS),API);
    if(cellOK(t,r,c)&&p) { t->cells[r*t->cols+c].box=*p; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_grid_weight_get) {
    auto *t=gridState(SELF,API); auto c=GET_NEXT_INT(ARGS);
    RETURN->v_float=t&&c>=0&&c<t->cols?t->weights[c]:-1;
}
CK_DLL_MFUN(text_grid_weight_set) {
    auto *t=gridState(SELF,API); auto c=GET_NEXT_INT(ARGS); double w=GET_NEXT_FLOAT(ARGS);
    RETURN->v_float=-1;
    if(t&&c>=0&&c<t->cols&&std::isfinite(w)&&w>=0.01&&w<=100) RETURN->v_float=t->weights[c]=w;
}
CK_DLL_MFUN(text_grid_columnGap_get) {
    auto *t=gridState(SELF,API); RETURN->v_int=t?t->columnGap:-1;
}
CK_DLL_MFUN(text_grid_columnGap_set) {
    auto *t=gridState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(t&&v>=0&&v<=512) RETURN->v_int=t->columnGap=v;
}
CK_DLL_MFUN(text_grid_rowGap_get) {
    auto *t=gridState(SELF,API); RETURN->v_int=t?t->rowGap:-1;
}
CK_DLL_MFUN(text_grid_rowGap_set) {
    auto *t=gridState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(t&&v>=0&&v<=512) RETURN->v_int=t->rowGap=v;
}
namespace {
size_t blockIndex(const Document &d,t_CKINT index,bool grid) {
    if(index<0) return d.tables.size();
    for(size_t i=0;i<d.tables.size();++i) if(d.tables[i].table.grid==grid) {
        if(index==0) return i;
        --index;
    }
    return d.tables.size();
}
bool appendBlock(Document *d,const Table *t,bool grid) {
    if(!d||!t||!t->rows||t->grid!=grid||d->tables.size()>=256||d->tableCells+t->cells.size()>4096||d->tableBytes+t->bytes>1048576) return false;
    d->tables.push_back({d->paragraphs.size(),*t,d->nextOrder}); ++d->nextOrder;
    d->tableCells+=t->cells.size(); d->tableBytes+=t->bytes; return true;
}
bool replaceBlock(Document *d,t_CKINT i,const Table *t,bool grid) {
    if(!d||!t||!t->rows||t->grid!=grid) return false;
    size_t at=blockIndex(*d,i,grid); if(at==d->tables.size()) return false;
    auto &old=d->tables[at].table;
    auto cells=d->tableCells-old.cells.size()+t->cells.size(),bytes=d->tableBytes-old.bytes+t->bytes;
    if(cells>4096||bytes>1048576) return false;
    Table next=*t; old=std::move(next); d->tableCells=cells; d->tableBytes=bytes; return true;
}
bool removeBlock(Document *d,t_CKINT i,bool grid) {
    if(!d) return false;
    size_t at=blockIndex(*d,i,grid); if(at==d->tables.size()) return false;
    d->tableCells-=d->tables[at].table.cells.size(); d->tableBytes-=d->tables[at].table.bytes;
    d->tables.erase(d->tables.begin()+at); return true;
}
}
CK_DLL_MFUN(text_doc_append_table) {
    RETURN->v_int=0;
    try { auto *d=docState(SELF,API); auto *t=tableState(GET_NEXT_OBJECT(ARGS),API); RETURN->v_int=appendBlock(d,t,false); } catch(...) {}
}
CK_DLL_MFUN(text_doc_table_count) {
    auto *d=docState(SELF,API); RETURN->v_int=0;
    if(d) for(const auto &b:d->tables) if(b.table.grid==false) ++RETURN->v_int;
}
CK_DLL_MFUN(text_doc_set_table) {
    RETURN->v_int=0;
    try { auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *t=tableState(GET_NEXT_OBJECT(ARGS),API); RETURN->v_int=replaceBlock(d,i,t,false); } catch(...) {}
}
CK_DLL_MFUN(text_doc_remove_table) {
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); RETURN->v_int=removeBlock(d,i,false);
}
CK_DLL_MFUN(text_doc_append_grid) {
    RETURN->v_int=0;
    try { auto *d=docState(SELF,API); auto *t=gridState(GET_NEXT_OBJECT(ARGS),API); RETURN->v_int=appendBlock(d,t,true); } catch(...) {}
}
CK_DLL_MFUN(text_doc_grid_count) {
    auto *d=docState(SELF,API); RETURN->v_int=0;
    if(d) for(const auto &b:d->tables) if(b.table.grid==true) ++RETURN->v_int;
}
CK_DLL_MFUN(text_doc_set_grid) {
    RETURN->v_int=0;
    try { auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *t=gridState(GET_NEXT_OBJECT(ARGS),API); RETURN->v_int=replaceBlock(d,i,t,true); } catch(...) {}
}
CK_DLL_MFUN(text_doc_remove_grid) {
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); RETURN->v_int=removeBlock(d,i,true);
}

CK_DLL_CTOR(text_frame_ctor) {
    OBJ_MEMBER_UINT(SELF,frameOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,frameOffset)=reinterpret_cast<uintptr_t>(new FrameStyle); } catch(...) {}
}
CK_DLL_DTOR(text_frame_dtor) { delete frameState(SELF,API); OBJ_MEMBER_UINT(SELF,frameOffset)=0; }
#define FRAME_PROPERTY(NAME,MINIMUM,MAXIMUM) \
CK_DLL_MFUN(text_frame_##NAME##_get) { auto *p=frameState(SELF,API); RETURN->v_int=p?p->NAME:-1; } \
CK_DLL_MFUN(text_frame_##NAME##_set) { auto *p=frameState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1; if(p&&v>=MINIMUM&&v<=MAXIMUM) RETURN->v_int=p->NAME=v; }
FRAME_PROPERTY(x,0,4095)
FRAME_PROPERTY(y,0,4095)
FRAME_PROPERTY(width,1,4096)
FRAME_PROPERTY(height,1,4096)
FRAME_PROPERTY(page,0,4095)
#undef FRAME_PROPERTY
CK_DLL_MFUN(text_frame_geometry) {
    auto *p=frameState(SELF,API); auto x=GET_NEXT_INT(ARGS),y=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!p||x<0||x>4095||y<0||y>4095||w<1||w>4096||h<1||h>4096) return;
    p->x=x; p->y=y; p->width=w; p->height=h; RETURN->v_int=1;
}
CK_DLL_MFUN(text_frame_set_container) {
    auto *p=frameState(SELF,API); auto *box=containerState(GET_NEXT_OBJECT(ARGS),API);
    RETURN->v_int=0; if(p&&box) { p->box=*box; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_frame_get_container) {
    auto *p=frameState(SELF,API); auto *box=containerState(GET_NEXT_OBJECT(ARGS),API);
    RETURN->v_int=0; if(p&&box) { *box=p->box; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_frame_content_size) {
    auto *p=frameState(SELF,API);
    auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    RETURN->v_int=0;
    if(!p||!a||API->object->array_int_size(a)!=2) return;
    double w=p->width-p->box.paddingLeft-p->box.paddingRight-2*p->box.borderWidth;
    double h=p->height-p->box.paddingTop-p->box.paddingBottom-2*p->box.borderWidth;
    if(w<1||h<1) return;
    API->object->array_int_set_idx(a,0,static_cast<t_CKINT>(std::floor(w)));
    API->object->array_int_set_idx(a,1,static_cast<t_CKINT>(std::floor(h)));
    RETURN->v_int=1;
}
CK_DLL_MFUN(text_frame_reset) {
    auto *p=frameState(SELF,API); if(p) *p=FrameStyle{};
}


CK_DLL_CTOR(text_flow_ctor) {
    OBJ_MEMBER_UINT(SELF,flowOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,flowOffset)=reinterpret_cast<uintptr_t>(new FrameFlow); } catch(...) {}
}
CK_DLL_DTOR(text_flow_dtor) { delete flowState(SELF,API); OBJ_MEMBER_UINT(SELF,flowOffset)=0; }
CK_DLL_MFUN(text_flow_set_text) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto value=GET_NEXT_STRING_SAFE(ARGS);
        auto *style=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(!p||!style||!validText(value,65536)) return;
        Paragraph next; next.text=value; next.baseBytes=value.size(); next.style=*style;
        p->source=std::move(next); p->selectionAnchor=p->selectionFocus=0; p->planned=false; RETURN->v_int=1;
    } catch(...) {}
}
// Interchange only inline content: paragraph layout and frame geometry are independent.
Paragraph inlineContent(const Paragraph &source) {
    Paragraph next;
    next.text=source.text; next.baseBytes=source.baseBytes;
    next.style=source.style; next.runs=source.runs;
    return next;
}
CK_DLL_MFUN(text_doc_import_flow) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto *f=flowState(GET_NEXT_OBJECT(ARGS),API);
        if(!d||!f||d->paragraphs.size()>=4096||f->source.text.size()>1048576-d->bytes||f->source.runs.size()>16384-d->runs) return;
        auto next=inlineContent(f->source);
        d->paragraphs.push_back(std::move(next));
        d->bytes+=f->source.text.size(); d->runs+=f->source.runs.size(); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_export_flow) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *f=flowState(GET_NEXT_OBJECT(ARGS),API);
        if(!indexOK(d,i)||!f) return;
        auto next=inlineContent(d->paragraphs[i]);
        f->source=std::move(next); f->selectionAnchor=f->selectionFocus=0; f->planned=false; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_append_run) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto *r=runState(GET_NEXT_OBJECT(ARGS),API);
        if(!p||!r||r->text.empty()||p->source.runs.size()>=1024||r->text.size()>65536-p->source.text.size()) return;
        auto next=p->source.text+r->text;
        p->source.runs.push_back(*r); p->source.text.swap(next);
        p->planned=false; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_overflow_bytes) {
    auto *p=flowState(SELF,API);
    RETURN->v_int=p&&p->planned?static_cast<t_CKINT>(p->source.text.size()-p->consumed):-1;
}
CK_DLL_MFUN(text_flow_overflow_text) {
    auto *p=flowState(SELF,API);
    RETURN->v_string=API->object->create_string(VM,p&&p->planned?p->source.text.c_str()+p->consumed:"",FALSE);
}
CK_DLL_MFUN(text_flow_append_frame) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto *f=frameState(GET_NEXT_OBJECT(ARGS),API);
        if(!p||!f||p->frames.size()>=256) return;
        p->frames.push_back(*f); p->planned=false; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_frame_baseline_grid) {
    auto *frame=frameState(SELF,API);
    auto step=GET_NEXT_FLOAT(ARGS),origin=GET_NEXT_FLOAT(ARGS);
    RETURN->v_int=0;
#if PANGO_VERSION_CHECK(1,50,0)
    if(!frame||!(step==0||(step>=1&&step<=512))||!(origin>=-4096&&origin<=4096)) return;
    frame->baselineStep=step; frame->baselineOrigin=origin; RETURN->v_int=1;
#endif
}
namespace {
bool appendColumns(FrameFlow &flow,const FrameStyle &frame,
                   const std::vector<t_CKINT> &widths,t_CKINT gap) {
    if(widths.empty()||widths.size()>256-flow.frames.size()||gap<0||gap>4096) return false;
    t_CKINT extent=gap*static_cast<t_CKINT>(widths.size()-1);
    for(auto width:widths) {
        if(width<1||width>4096||
           width-frame.box.paddingLeft-frame.box.paddingRight-2*frame.box.borderWidth<1) return false;
        extent+=width;
    }
    if(extent>frame.width||frame.x+extent>4096||
       frame.height-frame.box.paddingTop-frame.box.paddingBottom-2*frame.box.borderWidth<1) return false;
    flow.frames.reserve(flow.frames.size()+widths.size());
    auto column=frame;
    for(auto width:widths) {
        column.width=width;
        flow.frames.push_back(column);
        column.x+=width+gap;
    }
    flow.planned=false;
    return true;
}
}
CK_DLL_MFUN(text_flow_append_columns) {
    auto *flow=flowState(SELF,API);
    auto *frame=frameState(GET_NEXT_OBJECT(ARGS),API);
    auto count=GET_NEXT_INT(ARGS),width=GET_NEXT_INT(ARGS),gap=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!flow||!frame||count<1||count>256) return;
    try {
        RETURN->v_int=appendColumns(*flow,*frame,std::vector<t_CKINT>(count,width),gap);
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_append_column_widths) {
    auto *flow=flowState(SELF,API);
    auto *frame=frameState(GET_NEXT_OBJECT(ARGS),API);
    auto widths=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
    auto gap=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!flow||!frame||!widths) return;
    auto count=API->object->array_int_size(widths);
    if(count<1||count>256) return;
    try {
        std::vector<t_CKINT> sizes;
        sizes.reserve(count);
        for(t_CKINT i=0;i<count;++i) sizes.push_back(API->object->array_int_get_idx(widths,i));
        RETURN->v_int=appendColumns(*flow,*frame,sizes,gap);
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_contour_frames) {
    auto *flow=flowState(SELF,API);
    auto *frame=frameState(GET_NEXT_OBJECT(ARGS),API);
    auto vertices=reinterpret_cast<Chuck_DL_Api::ArrayFloat>(GET_NEXT_OBJECT(ARGS));
    auto step=GET_NEXT_INT(ARGS),gap=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!flow||!frame||!vertices||step<1||step>4096||gap<0||gap>4096||
       frame->x+frame->width>4096||frame->y+frame->height>4096) return;
    auto length=API->object->array_float_size(vertices);
    if(length<6||length>512||length%2||(frame->height+step-1)/step>256) return;
    try {
        std::vector<std::pair<double,double>> points;
        for(t_CKINT i=0;i<length;i+=2) {
            double x=API->object->array_float_get_idx(vertices,i);
            double y=API->object->array_float_get_idx(vertices,i+1);
            if(!(x>=-4096&&x<=8192&&y>=-4096&&y<=8192)) return;
            points.emplace_back(x,y);
        }
        std::vector<FrameStyle> bands;
        auto innerWidth=frame->box.paddingLeft+frame->box.paddingRight+2*frame->box.borderWidth;
        auto innerHeight=frame->box.paddingTop+frame->box.paddingBottom+2*frame->box.borderWidth;
        for(auto top=frame->y;top<frame->y+frame->height;top+=step) {
            auto bottom=std::min(top+step,frame->y+frame->height);
            double low=top-gap,high=bottom+gap;
            double left=std::numeric_limits<double>::infinity(),right=-left;
            for(size_t i=0;i<points.size();++i) {
                auto [x1,y1]=points[i];
                auto [x2,y2]=points[(i+1)%points.size()];
                if(y1>y2) { std::swap(y1,y2); std::swap(x1,x2); }
                if(y1>high||y2<low) continue;
                double from=x1,to=x2;
                if(y2>y1) {
                    from=x1+(x2-x1)*(std::max(y1,low)-y1)/(y2-y1);
                    to=x1+(x2-x1)*(std::min(y2,high)-y1)/(y2-y1);
                }
                left=std::min(left,std::min(from,to)-gap);
                right=std::max(right,std::max(from,to)+gap);
            }
            auto band=*frame;
            band.y=top; band.height=bottom-top;
            auto edge=frame->x+frame->width;
            if(left<edge&&right>frame->x) {
                auto l=std::max(frame->x,static_cast<t_CKINT>(std::floor(left)));
                auto r=std::min(edge,static_cast<t_CKINT>(std::ceil(right)));
                if(l-frame->x>=edge-r) band.width=l-frame->x;
                else { band.x=r; band.width=edge-r; }
            }
            if(band.width-innerWidth<1||band.height-innerHeight<1) continue;
            if(!bands.empty()&&bands.back().x==band.x&&bands.back().width==band.width&&
               bands.back().y+bands.back().height==band.y) bands.back().height+=band.height;
            else bands.push_back(band);
        }
        flow->frames.swap(bands);
        flow->planned=false;
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_frame_count) {
    auto *p=flowState(SELF,API); RETURN->v_int=p?static_cast<t_CKINT>(p->frames.size()):0;
}
CK_DLL_MFUN(text_flow_set_frame) {
    RETURN->v_int=0;
    auto *p=flowState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *f=frameState(GET_NEXT_OBJECT(ARGS),API);
    if(!p||!f||i<0||static_cast<uint64_t>(i)>=p->frames.size()) return;
    p->frames[i]=*f; p->planned=false; RETURN->v_int=1;
}
CK_DLL_MFUN(text_flow_get_frame) {
    RETURN->v_int=0;
    auto *p=flowState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *f=frameState(GET_NEXT_OBJECT(ARGS),API);
    if(!p||!f||i<0||static_cast<uint64_t>(i)>=p->frames.size()) return;
    *f=p->frames[i]; RETURN->v_int=1;
}
CK_DLL_MFUN(text_flow_remove_frame) {
    RETURN->v_int=0;
    auto *p=flowState(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(!p||i<0||static_cast<uint64_t>(i)>=p->frames.size()) return;
    p->frames.erase(p->frames.begin()+i); p->planned=false; RETURN->v_int=1;
}
CK_DLL_MFUN(text_flow_clear_frames) {
    auto *p=flowState(SELF,API); if(p) { p->frames.clear(); p->planned=false; }
}
CK_DLL_MFUN(text_flow_frame_text) {
    auto *p=flowState(SELF,API); auto i=GET_NEXT_INT(ARGS);
    std::string out;
    try {
        if(p&&p->planned&&i>=0&&static_cast<uint64_t>(i)<p->slices.size()) {
            const auto &s=p->slices[i]; out=p->source.text.substr(s.start,s.end-s.start);
        }
    } catch(...) { out.clear(); }
    RETURN->v_string=API->object->create_string(VM,out.c_str(),FALSE);
}
bool flowByteBoundary(const std::string &text,t_CKINT offset) {
    return offset>=0&&static_cast<uint64_t>(offset)<=text.size()&&
        (static_cast<size_t>(offset)==text.size()||(static_cast<unsigned char>(text[static_cast<size_t>(offset)])&0xc0)!=0x80);
}
// Plain edits preserve existing styled fragments; inserted text uses the base style.
bool editFlow(FrameFlow &flow,t_CKINT first,t_CKINT last,const std::string &value,const Style *explicitStyle=nullptr,bool keepSelection=false) {
    const auto &src=flow.source;
    if(first>last||!flowByteBoundary(src.text,first)||!flowByteBoundary(src.text,last)||!validText(value,65536)) return false;
    size_t a=static_cast<size_t>(first),b=static_cast<size_t>(last);
    if(value.size()>65536-(src.text.size()-(b-a))) return false;
    if(a==b&&value.empty()) { if(!keepSelection) flow.selectionAnchor=flow.selectionFocus=a; return true; }
    Paragraph next;
    next.style=src.style; next.layout=src.layout; next.box=src.box; next.list=src.list;
    bool baseOpen=true;
    auto append=[&](const std::string &part,const Style &style,bool base) {
        if(part.empty()) return;
        next.text+=part;
        if(base&&baseOpen) next.baseBytes+=part.size();
        else { baseOpen=false; next.runs.push_back(Run{part,style}); }
    };
    auto copyRange=[&](size_t lo,size_t hi) {
        size_t start=0;
        auto copy=[&](size_t end,const Style &style,bool base) {
            size_t l=std::max(start,lo),h=std::min(end,hi);
            if(l<h) append(src.text.substr(l,h-l),style,base);
            start=end;
        };
        copy(src.baseBytes,src.style,true);
        for(const auto &run:src.runs) copy(start+run.text.size(),run.style,false);
    };
    copyRange(0,a);
    append(value,explicitStyle?*explicitStyle:src.style,!explicitStyle);
    copyRange(b,src.text.size());
    if(next.runs.size()>1024) return false;
    flow.source=std::move(next);
    if(!keepSelection) flow.selectionAnchor=flow.selectionFocus=a+value.size();
    flow.planned=false;
    return true;
}
CK_DLL_MFUN(text_flow_insert_text) {
    RETURN->v_int=0;
    try { auto *p=flowState(SELF,API); auto pos=GET_NEXT_INT(ARGS); auto value=GET_NEXT_STRING_SAFE(ARGS);
        if(p&&editFlow(*p,pos,pos,value)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_delete_text) {
    RETURN->v_int=0;
    try { auto *p=flowState(SELF,API); auto a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
        if(p&&editFlow(*p,a,b,"")) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_replace_text) {
    RETURN->v_int=0;
    try { auto *p=flowState(SELF,API); auto a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS); auto value=GET_NEXT_STRING_SAFE(ARGS);
        if(p&&editFlow(*p,a,b,value)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_replace_selection) {
    RETURN->v_int=0;
    try { auto *p=flowState(SELF,API); auto value=GET_NEXT_STRING_SAFE(ARGS);
        if(p&&editFlow(*p,static_cast<t_CKINT>(std::min(p->selectionAnchor,p->selectionFocus)),static_cast<t_CKINT>(std::max(p->selectionAnchor,p->selectionFocus)),value)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_insert_styled) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto pos=GET_NEXT_INT(ARGS); auto value=GET_NEXT_STRING_SAFE(ARGS);
        auto *style=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(p&&style&&editFlow(*p,pos,pos,value,style)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_replace_styled) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS); auto value=GET_NEXT_STRING_SAFE(ARGS);
        auto *style=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(p&&style&&editFlow(*p,a,b,value,style)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_replace_selection_styled) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto value=GET_NEXT_STRING_SAFE(ARGS); auto *style=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(p&&style&&editFlow(*p,static_cast<t_CKINT>(std::min(p->selectionAnchor,p->selectionFocus)),static_cast<t_CKINT>(std::max(p->selectionAnchor,p->selectionFocus)),value,style)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_apply_style) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS); auto *style=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(!p||!style||a>b||!flowByteBoundary(p->source.text,a)||!flowByteBoundary(p->source.text,b)) return;
        auto value=p->source.text.substr(static_cast<size_t>(a),static_cast<size_t>(b-a));
        if(editFlow(*p,a,b,value,style,true)) RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_style_at) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto pos=GET_NEXT_INT(ARGS); auto *out=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(!p||!out||!flowByteBoundary(p->source.text,pos)||static_cast<size_t>(pos)>=p->source.text.size()) return;
        size_t end=p->source.baseBytes;
        const Style *found=nullptr;
        if(static_cast<size_t>(pos)<end) found=&p->source.style;
        else for(const auto &run:p->source.runs) {
            end+=run.text.size();
            if(static_cast<size_t>(pos)<end) { found=&run.style; break; }
        }
        if(found) { Style snapshot=*found; *out=std::move(snapshot); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_set_selection) {
    RETURN->v_int=0;
    auto *p=flowState(SELF,API); auto a=GET_NEXT_INT(ARGS),b=GET_NEXT_INT(ARGS);
    if(!p||!flowByteBoundary(p->source.text,a)||!flowByteBoundary(p->source.text,b)) return;
    p->selectionAnchor=static_cast<size_t>(a); p->selectionFocus=static_cast<size_t>(b); RETURN->v_int=1;
}
CK_DLL_MFUN(text_flow_selection_anchor) {
    auto *p=flowState(SELF,API); RETURN->v_int=p?static_cast<t_CKINT>(p->selectionAnchor):-1;
}
CK_DLL_MFUN(text_flow_selection_focus) {
    auto *p=flowState(SELF,API); RETURN->v_int=p?static_cast<t_CKINT>(p->selectionFocus):-1;
}
CK_DLL_MFUN(text_flow_selection_start) {
    auto *p=flowState(SELF,API); RETURN->v_int=p?static_cast<t_CKINT>(std::min(p->selectionAnchor,p->selectionFocus)):-1;
}
CK_DLL_MFUN(text_flow_selection_end) {
    auto *p=flowState(SELF,API); RETURN->v_int=p?static_cast<t_CKINT>(std::max(p->selectionAnchor,p->selectionFocus)):-1;
}
CK_DLL_MFUN(text_flow_selected_text) {
    auto *p=flowState(SELF,API); std::string out;
    try {
        if(p) { auto a=std::min(p->selectionAnchor,p->selectionFocus),b=std::max(p->selectionAnchor,p->selectionFocus); out=p->source.text.substr(a,b-a); }
    } catch(...) { out.clear(); }
    RETURN->v_string=API->object->create_string(VM,out.c_str(),FALSE);
}
CK_DLL_MFUN(text_flow_clear_selection) {
    auto *p=flowState(SELF,API); if(p) p->selectionAnchor=p->selectionFocus;
}
CK_DLL_MFUN(text_flow_source_text) {
    auto *p=flowState(SELF,API);
    RETURN->v_string=API->object->create_string(VM,p?p->source.text.c_str():"",FALSE);
}
CK_DLL_MFUN(text_flow_frame_start) {
    auto *p=flowState(SELF,API); auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=-1;
    if(!p||!p->planned||i<0||static_cast<uint64_t>(i)>=p->slices.size()) return;
    RETURN->v_int=static_cast<t_CKINT>(p->slices[i].start);
}
CK_DLL_MFUN(text_flow_frame_end) {
    auto *p=flowState(SELF,API); auto i=GET_NEXT_INT(ARGS);
    RETURN->v_int=-1;
    if(!p||!p->planned||i<0||static_cast<uint64_t>(i)>=p->slices.size()) return;
    RETURN->v_int=static_cast<t_CKINT>(p->slices[i].end);
}
CK_DLL_MFUN(text_flow_ready) {
    auto *p=flowState(SELF,API); RETURN->v_int=p&&p->planned;
}

CK_DLL_CTOR(text_page_ctor) {
    OBJ_MEMBER_UINT(SELF,pageOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,pageOffset)=reinterpret_cast<uintptr_t>(new PageStyle); } catch(...) {}
}
CK_DLL_DTOR(text_page_dtor) { delete pageState(SELF,API); OBJ_MEMBER_UINT(SELF,pageOffset)=0; }
CK_DLL_MFUN(text_page_width_get) { auto *p=pageState(SELF,API); RETURN->v_int=p?p->width:-1; }
CK_DLL_MFUN(text_page_width_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=1&&v<=4096) RETURN->v_int=p->width=v;
}
CK_DLL_MFUN(text_page_height_get) { auto *p=pageState(SELF,API); RETURN->v_int=p?p->height:-1; }
CK_DLL_MFUN(text_page_height_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=1&&v<=4096) RETURN->v_int=p->height=v;
}
CK_DLL_MFUN(text_page_marginLeft_get) { auto *p=pageState(SELF,API); RETURN->v_int=p?p->marginLeft:-1; }
CK_DLL_MFUN(text_page_marginLeft_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=2048) RETURN->v_int=p->marginLeft=v;
}
CK_DLL_MFUN(text_page_marginRight_get) { auto *p=pageState(SELF,API); RETURN->v_int=p?p->marginRight:-1; }
CK_DLL_MFUN(text_page_marginRight_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=2048) RETURN->v_int=p->marginRight=v;
}
CK_DLL_MFUN(text_page_marginTop_get) { auto *p=pageState(SELF,API); RETURN->v_int=p?p->marginTop:-1; }
CK_DLL_MFUN(text_page_marginTop_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=2048) RETURN->v_int=p->marginTop=v;
}
CK_DLL_MFUN(text_page_marginBottom_get) { auto *p=pageState(SELF,API); RETURN->v_int=p?p->marginBottom:-1; }
CK_DLL_MFUN(text_page_marginBottom_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=0&&v<=2048) RETURN->v_int=p->marginBottom=v;
}
CK_DLL_MFUN(text_page_backgroundColor_get) { auto *p=pageState(SELF,API); RETURN->v_int=p?p->backgroundColor:-2; }
CK_DLL_MFUN(text_page_backgroundColor_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-2;
    if(p&&v>=-1&&v<=16777215) RETURN->v_int=p->backgroundColor=v;
}

CK_DLL_MFUN(text_page_add_break) {
    RETURN->v_int=0;
    try {
        auto *p=pageState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        if(!p||i<1||i>=4608) return;
        auto at=std::lower_bound(p->breaks.begin(),p->breaks.end(),i);
        if(at!=p->breaks.end()&&*at==i) return;
        p->breaks.insert(at,i); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_page_remove_break) {
    RETURN->v_int=0;
    auto *p=pageState(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(!p) return;
    auto at=std::lower_bound(p->breaks.begin(),p->breaks.end(),i);
    if(at!=p->breaks.end()&&*at==i) { p->breaks.erase(at); RETURN->v_int=1; }
}
CK_DLL_MFUN(text_page_break_count) {
    auto *p=pageState(SELF,API); RETURN->v_int=p?static_cast<t_CKINT>(p->breaks.size()):0;
}
CK_DLL_MFUN(text_page_break_at) {
    auto *p=pageState(SELF,API); auto i=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&i>=0&&static_cast<uint64_t>(i)<p->breaks.size()) RETURN->v_int=p->breaks[i];
}
CK_DLL_MFUN(text_page_clear_breaks) {
    auto *p=pageState(SELF,API); if(p) p->breaks.clear();
}


#define PAGE_FURNITURE(NAME,FIELD) \
CK_DLL_MFUN(text_page_set_##NAME) { \
    RETURN->v_int=0; \
    try { \
        auto *p=pageState(SELF,API); auto value=GET_NEXT_STRING_SAFE(ARGS); \
        auto *style=styleState(GET_NEXT_OBJECT(ARGS),API); auto h=GET_NEXT_INT(ARGS); \
        if(!p||!style||!validText(value,65536)||h<1||h>2048) return; \
        Paragraph next; next.text=value; next.baseBytes=value.size(); next.style=*style; \
        p->FIELD=std::move(next); p->FIELD##Height=h; RETURN->v_int=1; \
    } catch(...) {} \
} \
CK_DLL_MFUN(text_page_clear_##NAME) { \
    auto *p=pageState(SELF,API); if(p) p->FIELD##Height=0; \
} \
CK_DLL_MFUN(text_page_##NAME##_height) { \
    auto *p=pageState(SELF,API); RETURN->v_int=p?p->FIELD##Height:0; \
}
PAGE_FURNITURE(header,header)
PAGE_FURNITURE(footer,footer)
#undef PAGE_FURNITURE


CK_DLL_MFUN(text_page_numbering_get) {
    auto *p=pageState(SELF,API); RETURN->v_int=p?p->numbering:-1;
}
CK_DLL_MFUN(text_page_numbering_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&(v==0||v==1)) RETURN->v_int=p->numbering=v;
}
CK_DLL_MFUN(text_page_first_number_get) {
    auto *p=pageState(SELF,API); RETURN->v_int=p?p->firstNumber:-1;
}
CK_DLL_MFUN(text_page_first_number_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&v>=1&&v<=999999) RETURN->v_int=p->firstNumber=v;
}
namespace {
bool expandPageBand(const Paragraph &source,const PageStyle &p,int index,int count,Paragraph &out) {
    out=source;
    if(!p.numbering) return true;
    std::string expanded;
    const auto &input=source.text;
    const auto number=p.numberPrefix+std::to_string(p.firstNumber+index);
    const auto total=std::to_string(count);
    for(size_t i=0;i<input.size();) {
        if(input.compare(i,2,"{{")==0) { expanded+='{'; i+=2; }
        else if(input.compare(i,2,"}}")==0) { expanded+='}'; i+=2; }
        else if(input.compare(i,6,"{page}")==0) { expanded+=number; i+=6; }
        else if(input.compare(i,7,"{pages}")==0) { expanded+=total; i+=7; }
        else expanded+=input[i++];
        if(expanded.size()>65536) return false;
    }
    out.text=std::move(expanded); out.baseBytes=out.text.size();
    return true;
}
}

CK_DLL_MFUN(text_page_split_tables_get) {
    auto *p=pageState(SELF,API); RETURN->v_int=p?p->splitTables:-1;
}
CK_DLL_MFUN(text_page_split_tables_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&(v==0||v==1)) RETURN->v_int=p->splitTables=v;
}
CK_DLL_MFUN(text_page_split_paragraphs_get) {
    auto *p=pageState(SELF,API); RETURN->v_int=p?p->splitParagraphs:-1;
}
CK_DLL_MFUN(text_page_split_paragraphs_set) {
    auto *p=pageState(SELF,API); auto v=GET_NEXT_INT(ARGS); RETURN->v_int=-1;
    if(p&&(v==0||v==1)) RETURN->v_int=p->splitParagraphs=v;
}
CK_DLL_CTOR(text_node_ctor) {
    OBJ_MEMBER_UINT(SELF,nodeOffset)=0;
    try { OBJ_MEMBER_UINT(SELF,nodeOffset)=reinterpret_cast<uintptr_t>(new Node); } catch(...) {}
}
CK_DLL_DTOR(text_node_dtor) { delete nodeState(SELF,API); OBJ_MEMBER_UINT(SELF,nodeOffset)=0; }
CK_DLL_MFUN(text_node_kind) { auto *n=nodeState(SELF,API); RETURN->v_int=n?n->kind:-1; }
CK_DLL_MFUN(text_node_clear) {
    auto *n=nodeState(SELF,API); RETURN->v_int=0;
    try { if(n) { Node next; *n=std::move(next); RETURN->v_int=1; } } catch(...) {}
}
CK_DLL_MFUN(text_node_set_paragraph) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto text=GET_NEXT_STRING_SAFE(ARGS); auto *style=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(!n||!style||!validText(text,65536)) return;
        Node next; next.kind=1; next.paragraph.text=std::move(text);
        next.paragraph.baseBytes=next.paragraph.text.size(); next.paragraph.style=*style;
        *n=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_node_text) {
    auto *n=nodeState(SELF,API);
    RETURN->v_string=API->object->create_string(VM,n&&n->kind==1?n->paragraph.text.c_str():"",FALSE);
}
CK_DLL_MFUN(text_node_child_count) {
    auto *n=nodeState(SELF,API); RETURN->v_int=n?n->children.size():0;
}
CK_DLL_MFUN(text_node_depth) {
    auto *n=nodeState(SELF,API); NodeStats st;
    RETURN->v_int=n&&nodeStats(*n,st)?st.depth:-1;
}
CK_DLL_MFUN(text_node_count) {
    auto *n=nodeState(SELF,API); NodeStats st;
    RETURN->v_int=n&&nodeStats(*n,st)?static_cast<t_CKINT>(st.nodes):-1;
}
CK_DLL_MFUN(text_node_bytes) {
    auto *n=nodeState(SELF,API); NodeStats st;
    RETURN->v_int=n&&nodeStats(*n,st)?static_cast<t_CKINT>(st.bytes):-1;
}
CK_DLL_MFUN(text_node_copy) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto *source=nodeState(GET_NEXT_OBJECT(ARGS),API);
        if(n&&source) { Node next=*source; *n=std::move(next); RETURN->v_int=1; }
    } catch(...) {}
}
namespace {
bool changeNodeChild(Node *n,t_CKINT index,const Node *child,bool replace) {
    if(!n||!child||n==child||(n->kind!=0&&n->kind!=2&&n->kind!=5)||index<0) return false;
    if(static_cast<uint64_t>(index)>n->children.size()||(replace&&static_cast<uint64_t>(index)==n->children.size())) return false;
    NodeStats st;
    if(!nodeStats(*n,st)) return false;
    if(replace) {
        NodeStats old;
        if(!nodeStats(n->children[index],old)) return false;
        st.nodes-=old.nodes; st.bytes-=old.bytes;
    }
    if(!nodeStats(*child,st,2)) return false;
    Node copy=*child;
    if(replace) n->children[index]=std::move(copy);
    else n->children.insert(n->children.begin()+index,std::move(copy));
    return true;
}
}
CK_DLL_MFUN(text_node_append) {
    RETURN->v_int=0;
    try { auto *n=nodeState(SELF,API); auto *c=nodeState(GET_NEXT_OBJECT(ARGS),API); if(n) RETURN->v_int=changeNodeChild(n,n->children.size(),c,false); } catch(...) {}
}
CK_DLL_MFUN(text_node_insert) {
    RETURN->v_int=0;
    try { auto *n=nodeState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *c=nodeState(GET_NEXT_OBJECT(ARGS),API); RETURN->v_int=changeNodeChild(n,i,c,false); } catch(...) {}
}
CK_DLL_MFUN(text_node_replace) {
    RETURN->v_int=0;
    try { auto *n=nodeState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *c=nodeState(GET_NEXT_OBJECT(ARGS),API); RETURN->v_int=changeNodeChild(n,i,c,true); } catch(...) {}
}
CK_DLL_MFUN(text_node_get) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *dest=nodeState(GET_NEXT_OBJECT(ARGS),API);
        if(nodeChildOK(n,i)&&dest&&dest!=n) { Node copy=n->children[i]; *dest=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_node_remove) {
    RETURN->v_int=0;
    auto *n=nodeState(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(nodeChildOK(n,i)&&n->kind!=3&&n->kind!=4) { n->children.erase(n->children.begin()+i); RETURN->v_int=1; }
}
CK_DLL_MFUN(text_node_set_container) {
    RETURN->v_int=0;
    auto *n=nodeState(SELF,API); auto *box=containerState(GET_NEXT_OBJECT(ARGS),API);
    if(n&&box) { n->paragraph.box=*box; if(n->kind==0) n->kind=2; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_node_get_container) {
    RETURN->v_int=0;
    auto *n=nodeState(SELF,API); auto *box=containerState(GET_NEXT_OBJECT(ARGS),API);
    if(n&&box) { *box=n->paragraph.box; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_node_set_layout) {
    RETURN->v_int=0;
    auto *n=nodeState(SELF,API); auto *p=paragraphStyleState(GET_NEXT_OBJECT(ARGS),API);
    if(n&&p) { n->paragraph.layout=*p; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_node_get_layout) {
    RETURN->v_int=0;
    auto *n=nodeState(SELF,API); auto *p=paragraphStyleState(GET_NEXT_OBJECT(ARGS),API);
    if(n&&p) { *p=n->paragraph.layout; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_node_set_style) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto *p=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(n&&p&&n->kind==1) { Style copy=*p; n->paragraph.style=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_node_get_style) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto *p=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(n&&p&&n->kind==1) { Style copy=n->paragraph.style; *p=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_node_set_gap) {
    RETURN->v_float=-1;
    auto *n=nodeState(SELF,API); double gap=GET_NEXT_FLOAT(ARGS);
    if(n&&(n->kind==0||n->kind==2||n->kind==5)&&std::isfinite(gap)&&gap>=0&&gap<=512) RETURN->v_float=n->gap=gap;
}
CK_DLL_MFUN(text_node_get_gap) {
    auto *n=nodeState(SELF,API); RETURN->v_float=n&&(n->kind==0||n->kind==2||n->kind==5)?n->gap:-1;
}
CK_DLL_MFUN(text_node_set_text) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto text=GET_NEXT_STRING_SAFE(ARGS);
        if(!n||n->kind!=1||!validText(text,65536)) return;
        n->paragraph.text=std::move(text); n->paragraph.baseBytes=n->paragraph.text.size();
        n->paragraph.runs.clear(); RETURN->v_int=1;
    } catch(...) {}
}
namespace {
bool nodeCellOK(const Node *n,t_CKINT r,t_CKINT c) {
    return n&&(n->kind==3||n->kind==4)&&r>=0&&c>=0&&r<n->rows&&c<n->cols;
}
bool replaceNodeCell(Node *n,t_CKINT r,t_CKINT c,const Node *child) {
    if(!nodeCellOK(n,r,c)||!child||n==child) return false;
    size_t i=static_cast<size_t>(r*n->cols+c);
    NodeStats st,old;
    if(!nodeStats(*n,st)||!nodeStats(n->children[i],old)) return false;
    st.nodes-=old.nodes; st.bytes-=old.bytes;
    if(!nodeStats(*child,st,2)) return false;
    Node copy=*child;
    n->children[i]=std::move(copy); return true;
}
}
CK_DLL_MFUN(text_node_create_table) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
        if(!n||r<1||r>256||c<1||c>32||r*c>1024) return;
        Node next; next.kind=3; next.rows=r; next.cols=c; next.weights.assign(c,1.0); next.children.resize(r*c);
        for(auto &cell:next.children) {
            cell.kind=2; cell.paragraph.box.borderWidth=1;
            cell.paragraph.box.paddingLeft=4; cell.paragraph.box.paddingRight=4;
            cell.paragraph.box.paddingTop=4; cell.paragraph.box.paddingBottom=4;
        }
        *n=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_node_rows) { auto *n=nodeState(SELF,API); RETURN->v_int=n&&(n->kind==3||n->kind==4)?n->rows:0; }
CK_DLL_MFUN(text_node_columns) { auto *n=nodeState(SELF,API); RETURN->v_int=n&&(n->kind==3||n->kind==4)?n->cols:0; }
CK_DLL_MFUN(text_node_set_cell) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS); auto *child=nodeState(GET_NEXT_OBJECT(ARGS),API);
        RETURN->v_int=replaceNodeCell(n,r,c,child);
    } catch(...) {}
}
CK_DLL_MFUN(text_node_get_cell) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS); auto *dest=nodeState(GET_NEXT_OBJECT(ARGS),API);
        if(nodeCellOK(n,r,c)&&dest&&dest!=n) { Node copy=n->children[r*n->cols+c]; *dest=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_node_weight_get) {
    auto *n=nodeState(SELF,API); auto c=GET_NEXT_INT(ARGS);
    RETURN->v_float=n&&(n->kind==3||n->kind==4)&&c>=0&&c<n->cols?n->weights[c]:-1;
}
CK_DLL_MFUN(text_node_weight_set) {
    RETURN->v_float=-1;
    auto *n=nodeState(SELF,API); auto c=GET_NEXT_INT(ARGS); double w=GET_NEXT_FLOAT(ARGS);
    if(n&&(n->kind==3||n->kind==4)&&c>=0&&c<n->cols&&std::isfinite(w)&&w>=0.01&&w<=100) RETURN->v_float=n->weights[c]=w;
}
CK_DLL_MFUN(text_node_create_grid) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto r=GET_NEXT_INT(ARGS),c=GET_NEXT_INT(ARGS);
        if(!n||r<1||r>256||c<1||c>32||r*c>1024) return;
        Node next; next.kind=4; next.rows=r; next.cols=c;
        next.weights.assign(c,1.0); next.children.resize(r*c);
        *n=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_node_create_list) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto *ls=listState(GET_NEXT_OBJECT(ARGS),API);
        if(!n||!ls||ls->mode==0) return;
        Node next; next.kind=5; next.paragraph.list=*ls;
        *n=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_node_set_list) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto *ls=listState(GET_NEXT_OBJECT(ARGS),API);
        if(!n||!ls||(n->kind!=1&&n->kind!=5)||(n->kind==5&&ls->mode==0)) return;
        ListStyle copy=*ls; n->paragraph.list=std::move(copy); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_node_get_list) {
    RETURN->v_int=0;
    try {
        auto *n=nodeState(SELF,API); auto *ls=listState(GET_NEXT_OBJECT(ARGS),API);
        if(!n||!ls||(n->kind!=1&&n->kind!=5)) return;
        ListStyle copy=n->paragraph.list; *ls=std::move(copy); RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_node_item_label) {
    std::string label;
    try {
        auto *n=nodeState(SELF,API); auto i=GET_NEXT_INT(ARGS);
        if(n&&n->kind==5&&nodeChildOK(n,i)) {
            ListStyle ls=n->paragraph.list;
            if(ls.mode==2) ls.number+=i;
            label=listLabel(ls);
        }
    } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,label.c_str(),FALSE);
}
CK_DLL_MFUN(text_node_columnGap_get) { auto *n=nodeState(SELF,API); RETURN->v_int=n&&n->kind==4?n->columnGap:-1; }
CK_DLL_MFUN(text_node_columnGap_set) {
    RETURN->v_int=-1; auto *n=nodeState(SELF,API); auto v=GET_NEXT_INT(ARGS);
    if(n&&n->kind==4&&v>=0&&v<=512) RETURN->v_int=n->columnGap=v;
}
CK_DLL_MFUN(text_node_rowGap_get) { auto *n=nodeState(SELF,API); RETURN->v_int=n&&n->kind==4?n->rowGap:-1; }
CK_DLL_MFUN(text_node_rowGap_set) {
    RETURN->v_int=-1; auto *n=nodeState(SELF,API); auto v=GET_NEXT_INT(ARGS);
    if(n&&n->kind==4&&v>=0&&v<=512) RETURN->v_int=n->rowGap=v;
}
namespace {
bool nodeBudget(const Document &d,const Node &n,size_t skip) {
    NodeStats st;
    for(size_t i=0;i<d.nodes.size();++i) if(i!=skip&&!nodeStats(d.nodes[i].node,st)) return false;
    return nodeStats(n,st);
}
bool docNodeOK(const Document *d,t_CKINT i) { return d&&i>=0&&static_cast<uint64_t>(i)<d->nodes.size(); }
}
CK_DLL_MFUN(text_doc_append_node) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto *n=nodeState(GET_NEXT_OBJECT(ARGS),API);
        if(!d||!n||d->nodes.size()>=256||!nodeBudget(*d,*n,d->nodes.size())) return;
        d->nodes.push_back({d->paragraphs.size(),*n,d->nextOrder}); ++d->nextOrder; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_node_count) { auto *d=docState(SELF,API); RETURN->v_int=d?d->nodes.size():0; }
CK_DLL_MFUN(text_doc_set_node) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *n=nodeState(GET_NEXT_OBJECT(ARGS),API);
        if(docNodeOK(d,i)&&n&&nodeBudget(*d,*n,i)) { Node copy=*n; d->nodes[i].node=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_get_node) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS); auto *n=nodeState(GET_NEXT_OBJECT(ARGS),API);
        if(docNodeOK(d,i)&&n) { Node copy=d->nodes[i].node; *n=std::move(copy); RETURN->v_int=1; }
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_remove_node) {
    RETURN->v_int=0;
    auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(docNodeOK(d,i)) { d->nodes.erase(d->nodes.begin()+i); RETURN->v_int=1; }
}
namespace {
using LayoutPtr=std::unique_ptr<PangoLayout,decltype(&g_object_unref)>;
LayoutPtr makeLayout(cairo_t *cr,const Paragraph &p,int width) {
    double inner=width-p.layout.marginLeft-p.layout.marginRight-p.box.paddingLeft-p.box.paddingRight-2*p.box.borderWidth-listSpace(p.list);
    if(inner<1||std::abs(p.layout.indent)>=inner) return LayoutPtr(nullptr,g_object_unref);
        std::unique_ptr<PangoLayout,decltype(&g_object_unref)> layout(pango_cairo_create_layout(cr),g_object_unref);
        if(!layout) return LayoutPtr(nullptr,g_object_unref);
        std::unique_ptr<PangoFontDescription,decltype(&pango_font_description_free)> font(pango_font_description_new(),pango_font_description_free);
        if(!font) return LayoutPtr(nullptr,g_object_unref);
        pango_font_description_set_family(font.get(),p.style.font.c_str());
        pango_font_description_set_absolute_size(font.get(),p.style.size*PANGO_SCALE);
        pango_font_description_set_weight(font.get(),static_cast<PangoWeight>(p.style.weight));
        pango_font_description_set_style(font.get(),p.style.italic?PANGO_STYLE_ITALIC:PANGO_STYLE_NORMAL);
        pango_layout_set_font_description(layout.get(),font.get());
        pango_layout_set_text(layout.get(),p.text.data(),static_cast<int>(p.text.size()));
        pango_layout_set_width(layout.get(),static_cast<int>(std::lround(inner*PANGO_SCALE)));
        const auto &flow=p.layout;
        pango_layout_set_wrap(layout.get(),flow.wrapMode==1?PANGO_WRAP_CHAR:flow.wrapMode==2?PANGO_WRAP_WORD:PANGO_WRAP_WORD_CHAR);
        pango_layout_set_indent(layout.get(),static_cast<int>(std::lround(flow.indent*PANGO_SCALE)));
        pango_layout_set_spacing(layout.get(),static_cast<int>(std::lround(flow.lineSpacing*PANGO_SCALE)));
        pango_layout_set_alignment(layout.get(),flow.alignment==1?PANGO_ALIGN_CENTER:flow.alignment==2?PANGO_ALIGN_RIGHT:PANGO_ALIGN_LEFT);
        pango_layout_set_justify(layout.get(),flow.alignment==3);
        if(flow.language[0]) {
            pango_context_set_language(pango_layout_get_context(layout.get()),
                pango_language_from_string(flow.language.data()));
            pango_layout_context_changed(layout.get());
        }
        if(flow.tabCount) {
            auto *tabs=pango_tab_array_new(static_cast<int>(flow.tabCount),TRUE);
            for(size_t i=0;i<flow.tabCount;++i)
                pango_tab_array_set_tab(tabs,static_cast<int>(i),PANGO_TAB_LEFT,static_cast<int>(flow.tabs[i]));
            pango_layout_set_tabs(layout.get(),tabs);
            pango_tab_array_free(tabs);
        }
        if(flow.direction!=0) {
            pango_context_set_base_dir(pango_layout_get_context(layout.get()),flow.direction==1?PANGO_DIRECTION_LTR:PANGO_DIRECTION_RTL);
            pango_layout_set_auto_dir(layout.get(),FALSE);
            pango_layout_context_changed(layout.get());
        }
        std::unique_ptr<PangoAttrList,decltype(&pango_attr_list_unref)> attrs(pango_attr_list_new(),pango_attr_list_unref);
        if(!attrs) return LayoutPtr(nullptr,g_object_unref);
        auto apply=[&](const Style &style,guint begin,guint end) {
            auto add=[&](PangoAttribute *attr) { attr->start_index=begin; attr->end_index=end; pango_attr_list_insert(attrs.get(),attr); };
            add(pango_attr_family_new(style.font.c_str()));
            add(pango_attr_size_new_absolute(static_cast<int>(std::lround(style.size*PANGO_SCALE))));
            add(pango_attr_weight_new(static_cast<PangoWeight>(style.weight)));
            add(pango_attr_style_new(style.italic?PANGO_STYLE_ITALIC:PANGO_STYLE_NORMAL));
            auto rgb16=[](t_CKINT rgb,int shift) { return static_cast<guint16>(((rgb>>shift)&255)*257); };
            add(pango_attr_foreground_new(rgb16(style.rgb,16),rgb16(style.rgb,8),rgb16(style.rgb,0)));
            add(pango_attr_foreground_alpha_new(static_cast<guint16>(std::lround(style.opacity*65535))));
            if(style.background>=0) {
                add(pango_attr_background_new(rgb16(style.background,16),rgb16(style.background,8),rgb16(style.background,0)));
                add(pango_attr_background_alpha_new(static_cast<guint16>(std::lround(style.opacity*65535))));
            }
            if(!style.features.empty()) add(pango_attr_font_features_new(style.features.c_str()));
            if(style.underline) add(pango_attr_underline_new(PANGO_UNDERLINE_SINGLE));
            if(style.strikethrough) add(pango_attr_strikethrough_new(TRUE));
            if(style.spacing!=0) add(pango_attr_letter_spacing_new(static_cast<int>(std::lround(style.spacing*PANGO_SCALE))));
            double rise=style.rise;
            if(style.script!=0) {
                add(pango_attr_scale_new(0.7));
                rise+=(style.script==1?0.35:-0.2)*style.size;
            }
            if(rise!=0) add(pango_attr_rise_new(static_cast<int>(std::lround(rise*PANGO_SCALE))));
        };
        if(p.baseBytes>0||p.runs.empty()) apply(p.style,0,p.baseBytes?static_cast<guint>(p.baseBytes):G_MAXUINT);
        guint offset=static_cast<guint>(p.baseBytes);
        for(const auto &run:p.runs) { guint next=offset+static_cast<guint>(run.text.size()); apply(run.style,offset,next); offset=next; }
        // Replace tracking at word separators with tracking plus word spacing.
        auto space=[&](const Style &style,size_t begin,size_t end) {
            if(style.wordSpacing==0) return;
            for(size_t i=begin;i<end;++i) if(p.text[i]==' ') {
                auto *attr=pango_attr_letter_spacing_new(
                    static_cast<int>(std::lround((style.spacing+style.wordSpacing)*PANGO_SCALE)));
                attr->start_index=static_cast<guint>(i);
                attr->end_index=static_cast<guint>(i+1);
                pango_attr_list_change(attrs.get(),attr);
            }
        };
        space(p.style,0,p.baseBytes);
        size_t start=p.baseBytes;
        for(const auto &run:p.runs) {
            size_t end=start+run.text.size();
            space(run.style,start,end);
            start=end;
        }
        if(flow.initialScale>1&&!p.text.empty()) {
            int count=0;
            const auto *flags=pango_layout_get_log_attrs_readonly(layout.get(),&count);
            int initial=1;
            while(initial<count-1&&!flags[initial].is_cursor_position) ++initial;
            auto *accent=pango_attr_scale_new(flow.initialScale);
            accent->end_index=static_cast<guint>(g_utf8_offset_to_pointer(p.text.c_str(),initial)-p.text.c_str());
            pango_attr_list_change(attrs.get(),accent);
        }
        pango_layout_set_attributes(layout.get(),attrs.get());

    return layout;
}
cairo_user_data_key_t outlineTextKey;
void showTextLayout(cairo_t *cr,PangoLayout *layout) {
    if(cairo_get_user_data(cr,&outlineTextKey)) {
        pango_cairo_layout_path(cr,layout);
        cairo_fill(cr);
    } else pango_cairo_show_layout(cr,layout);
}
void paintTextLayout(cairo_t *cr,PangoLayout *layout,const Paragraph &p) {
    auto hasEffects=[](const Style &s) { return s.outlineWidth>0||s.shadowColor>=0; };
    if(hasEffects(p.style)||std::any_of(p.runs.begin(),p.runs.end(),
            [&](const Run &run) { return hasEffects(run.style); })) {
        double x=0,y=0;
        cairo_get_current_point(cr,&x,&y);
        std::vector<std::pair<size_t,const Style *>> styles;
        if(p.baseBytes) styles.emplace_back(0,&p.style);
        size_t offset=p.baseBytes;
        for(const auto &run:p.runs) {
            styles.emplace_back(offset,&run.style);
            offset+=run.text.size();
        }
        auto select=[&](size_t index) -> const Style & {
            auto match=std::upper_bound(styles.begin(),styles.end(),index,
                [](size_t i,const auto &entry) { return i<entry.first; });
            return match==styles.begin()?p.style:*std::prev(match)->second;
        };
        for(bool shadow:{true,false}) {
            std::unique_ptr<PangoLayoutIter,decltype(&pango_layout_iter_free)>
                it(pango_layout_get_iter(layout),pango_layout_iter_free);
            do {
                auto *run=pango_layout_iter_get_run_readonly(it.get());
                if(!run) continue;
                const auto &style=select(run->item->offset);
                if(shadow?style.shadowColor<0:style.outlineWidth<=0) continue;
                PangoRectangle logical;
                pango_layout_iter_get_run_extents(it.get(),nullptr,&logical);
                double baseline=pango_layout_iter_get_baseline(it.get())/double(PANGO_SCALE);
#if PANGO_VERSION_CHECK(1,50,0)
                baseline=pango_layout_iter_get_run_baseline(it.get())/double(PANGO_SCALE);
#endif
                cairo_save(cr);
                cairo_move_to(cr,x+logical.x/double(PANGO_SCALE)+(shadow?style.shadowX:0),
                    y+baseline+(shadow?style.shadowY:0));
                pango_cairo_glyph_string_path(cr,run->item->analysis.font,run->glyphs);
                auto color=shadow?style.shadowColor:style.outlineColor;
                cairo_set_source_rgba(cr,((color>>16)&255)/255.0,((color>>8)&255)/255.0,
                    (color&255)/255.0,style.opacity);
                if(shadow) cairo_fill(cr);
                else { cairo_set_line_width(cr,style.outlineWidth); cairo_stroke(cr); }
                cairo_restore(cr);
            } while(pango_layout_iter_next_run(it.get()));
        }
        cairo_move_to(cr,x,y);
    }
    if(cairo_get_user_data(cr,&outlineTextKey)) {
        cairo_save(cr);
        auto rgb=p.style.rgb;
        cairo_set_source_rgba(cr,((rgb>>16)&255)/255.0,((rgb>>8)&255)/255.0,
            (rgb&255)/255.0,p.style.opacity);
        showTextLayout(cr,layout);
        cairo_restore(cr);
    } else showTextLayout(cr,layout);
}
LayoutPtr makeMarker(cairo_t *cr,const Paragraph &p) {
    Paragraph marker;
    marker.text=listLabel(p.list);
    marker.baseBytes=marker.text.size();
    marker.style=p.style;
    marker.layout.wrapMode=2;
    return makeLayout(cr,marker,static_cast<int>(std::ceil(p.list.markerWidth)));
}
bool paragraphDimensions(cairo_t *cr,const Paragraph &p,int width,int &w,int &h) {
    auto layout=makeLayout(cr,p,width);
    if(!layout) return false;
    int contentW=0,contentH=0; pango_layout_get_pixel_size(layout.get(),&contentW,&contentH);
    if(p.list.mode) { auto marker=makeMarker(cr,p); if(!marker) return false; int mw=0,mh=0; pango_layout_get_pixel_size(marker.get(),&mw,&mh); contentH=std::max(contentH,mh); }
    double totalW=contentW+p.layout.marginLeft+p.layout.marginRight+p.box.paddingLeft+p.box.paddingRight+2*p.box.borderWidth+listSpace(p.list);
    double totalH=contentH+p.layout.marginTop+p.layout.marginBottom+p.box.paddingTop+p.box.paddingBottom+2*p.box.borderWidth;
    if(totalW<0||totalH<0||totalW>100000000||totalH>100000000) return false;
    w=static_cast<int>(std::ceil(totalW)); h=static_cast<int>(std::ceil(totalH)); return true;
}

Paragraph flowRemainder(const Paragraph &source,size_t consumed) {
    Paragraph rest;
    rest.style=source.style;
    rest.layout=source.layout; rest.box=source.box; rest.list=source.list;
    rest.text=source.text.substr(consumed);
    if(consumed) rest.layout.initialScale=1;
    rest.baseBytes=consumed<source.baseBytes?source.baseBytes-consumed:0;
    size_t offset=source.baseBytes;
    for(const auto &run:source.runs) {
        size_t next=offset+run.text.size();
        if(next>consumed) {
            size_t skip=consumed>offset?consumed-offset:0;
            rest.runs.push_back(Run{run.text.substr(skip),run.style});
        }
        offset=next;
    }
    if(!rest.baseBytes&&!rest.runs.empty()) rest.style=rest.runs.front().style;
    return rest;
}
double applyFrameBaseline(PangoLayout *layout,const FrameStyle &frame,double top) {
#if PANGO_VERSION_CHECK(1,50,0)
    if(frame.baselineStep>0) {
        auto *attrs=pango_attr_list_copy(pango_layout_get_attributes(layout));
        pango_attr_list_insert(attrs,pango_attr_line_height_new_absolute(
            static_cast<int>(std::lround(frame.baselineStep*PANGO_SCALE))));
        pango_layout_set_attributes(layout,attrs);
        pango_attr_list_unref(attrs);
        double baseline=top+pango_layout_get_baseline(layout)/double(PANGO_SCALE);
        return frame.baselineOrigin+std::ceil((baseline-frame.baselineOrigin)/frame.baselineStep)*
            frame.baselineStep-baseline;
    }
#endif
    return 0;
}
bool planFrameFlow(FrameFlow &flow) {
    std::vector<FlowSlice> slices;
    slices.reserve(flow.frames.size());
    size_t consumed=0;
    std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)> surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,1,1),cairo_surface_destroy);
    if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return false;
    std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
    if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return false;
    for(const auto &f:flow.frames) {
        double dw=f.width-f.box.paddingLeft-f.box.paddingRight-2*f.box.borderWidth;
        double dh=f.height-f.box.paddingTop-f.box.paddingBottom-2*f.box.borderWidth;
        if(dw<1||dh<1) return false;
        int w=static_cast<int>(std::floor(dw)),h=static_cast<int>(std::floor(dh));
        if(consumed==flow.source.text.size()) { slices.push_back({consumed,consumed,0}); continue; }
        Paragraph rest=flowRemainder(flow.source,consumed);
        auto layout=makeLayout(cr.get(),rest,w);
        if(!layout) return false;
        double shift=applyFrameBaseline(layout.get(),f,f.y+f.box.paddingTop+f.box.borderWidth);
        std::unique_ptr<PangoLayoutIter,decltype(&pango_layout_iter_free)> it(pango_layout_get_iter(layout.get()),pango_layout_iter_free);
        if(!it) return false;
        size_t end=0; int bottom=0;
        for(;;) {
            int y0=0,y1=0; pango_layout_iter_get_line_yrange(it.get(),&y0,&y1);
            if(y1+shift*PANGO_SCALE>h*PANGO_SCALE) break;
            bottom=y1;
            if(!pango_layout_iter_next_line(it.get())) { end=rest.text.size(); break; }
            auto *line=pango_layout_iter_get_line_readonly(it.get());
            if(!line||line->start_index<0||static_cast<size_t>(line->start_index)>rest.text.size()) return false;
            end=static_cast<size_t>(line->start_index);
        }
        slices.push_back({consumed,consumed+end,end?bottom:0}); consumed+=end;
    }
    flow.slices.swap(slices); flow.consumed=consumed; flow.planned=true; return true;
}

std::vector<CellSpan> tableCells(const Table &t) {
    std::vector<CellSpan> cells(t.cells.size(),{0,0,1,1});
    for(const auto &span:t.spans) {
        for(int r=span.row;r<span.row+span.rows;++r)
            for(int c=span.col;c<span.col+span.cols;++c) cells[r*t.cols+c].rows=0;
        cells[span.row*t.cols+span.col]=span;
    }
    return cells;
}
bool tableGeometry(cairo_t *cr,const Table &t,int width,std::vector<int> &xs,
                   std::vector<int> &heights,int &height) {
    xs.assign(t.cols+1,0); heights=t.rowMinimums; heights.resize(t.rows); height=0;
    int available=width-(t.cols-1)*t.columnGap;
    if(available<t.cols) return false;
    double sum=0,partial=0; for(double w:t.weights) sum+=w;
    for(int c=0;c<t.cols;c++) {
        partial+=t.weights[c];
        xs[c+1]=c+1==t.cols?available:static_cast<int>(std::lround(available*partial/sum));
    }
    auto cells=tableCells(t);
    std::vector<std::pair<CellSpan,int>> tallCells;
    for(int r=0;r<t.rows;++r) for(int c=0;c<t.cols;++c) {
        const auto &span=cells[r*t.cols+c];
        if(!span.rows) continue;
        int w=0,h=0,cw=xs[c+span.cols]-xs[c]+(span.cols-1)*t.columnGap;
        if(cw<1||!paragraphDimensions(cr,t.cells[r*t.cols+c],cw,w,h)) return false;
        if(span.rows==1) heights[r]=std::max(heights[r],h);
        else tallCells.emplace_back(span,h);
    }
    for(const auto &entry:tallCells) {
        const auto &span=entry.first;
        int64_t actual=(span.rows-1)*t.rowGap;
        for(int r=span.row;r<span.row+span.rows;++r) actual+=heights[r];
        if(actual<entry.second) {
            int deficit=static_cast<int>(entry.second-actual);
            for(int i=0;i<span.rows;++i)
                heights[span.row+i]+=deficit/span.rows+(i<deficit%span.rows);
        }
    }
    for(int rowHeight:heights) {
        if(rowHeight+t.rowGap>100000000-height) return false;
        height+=rowHeight+t.rowGap;
    }
    height-=t.rowGap;
    return true;
}
bool drawTable(cairo_t *cr,const Table &t,int width,int canvasHeight,int64_t &y,bool draw) {
    std::vector<int> xs,heights; int height=0;
    if(!tableGeometry(cr,t,width,xs,heights,height)||height>100000000-y) return false;
    auto cells=draw?tableCells(t):std::vector<CellSpan>{};
    for(int r=0;r<t.rows;r++) {
        if(draw&&y<canvasHeight) for(int c=0;c<t.cols;c++) {
            const auto &p=t.cells[r*t.cols+c]; const auto &b=p.box;
            const auto &span=cells[r*t.cols+c];
            if(b.opacity==0||!span.rows) continue;
            int cw=xs[c+span.cols]-xs[c]+(span.cols-1)*t.columnGap;
            int cellHeight=(span.rows-1)*t.rowGap;
            for(int i=0;i<span.rows;++i) cellHeight+=heights[r+i];
            auto l=makeLayout(cr,p,cw); if(!l) return false;
            double x=xs[c]+c*t.columnGap+p.layout.marginLeft,top=y+p.layout.marginTop;
            double bw=cw-p.layout.marginLeft-p.layout.marginRight,bh=cellHeight-p.layout.marginTop-p.layout.marginBottom;
            auto color=[&](t_CKINT rgb){cairo_set_source_rgb(cr,((rgb>>16)&255)/255.0,((rgb>>8)&255)/255.0,(rgb&255)/255.0);};
            cairo_save(cr); cairo_rectangle(cr,x,top,bw,bh); cairo_clip(cr);
            if(b.opacity<1) cairo_push_group(cr);
            if(b.backgroundColor>=0) { color(b.backgroundColor); cairo_paint(cr); }
            if(b.borderWidth>0) {
                color(b.borderColor); cairo_set_line_width(cr,b.borderWidth);
                double half=b.borderWidth/2;
                cairo_rectangle(cr,x+half,top+half,bw-b.borderWidth,bh-b.borderWidth); cairo_stroke(cr);
            }
            double tx=x+b.borderWidth+b.paddingLeft,ty=top+b.borderWidth+b.paddingTop;
            cairo_save(cr); cairo_rectangle(cr,tx,ty,bw-2*b.borderWidth-b.paddingLeft-b.paddingRight,bh-2*b.borderWidth-b.paddingTop-b.paddingBottom); cairo_clip(cr);
            cairo_set_source_rgb(cr,0,0,0); cairo_move_to(cr,tx,ty); paintTextLayout(cr,l.get(),p); cairo_restore(cr);
            if(b.opacity<1) { cairo_pop_group_to_source(cr); cairo_paint_with_alpha(cr,b.opacity); }
            cairo_restore(cr);
        }
        y+=heights[r]; if(r+1<t.rows) y+=t.rowGap;
    }
    return cairo_status(cr)==CAIRO_STATUS_SUCCESS;
}
// A single measured plan is reused for drawing; each subtree is visited once per pass.
struct NodeGeometry {
    int width=0,height=0,bodyWidth=0,bodyHeight=0;
    double x=0,y=0,bodyX=0,bodyY=0;
    std::vector<NodeGeometry> children;
    std::vector<double> childX,childY;
    std::vector<int> itemHeight;
};
bool nodeGeometry(cairo_t *cr,const Node &n,int width,NodeGeometry &g) {
    const auto &p=n.paragraph; const auto &b=p.box; const auto &f=p.layout;
    g.width=width;
    double inner=width-f.marginLeft-f.marginRight-b.paddingLeft-b.paddingRight-2*b.borderWidth;
    if(inner<1) return false;
    g.bodyWidth=static_cast<int>(std::floor(inner));
    g.bodyX=f.marginLeft+b.borderWidth+b.paddingLeft;
    g.bodyY=f.marginTop+b.borderWidth+b.paddingTop;
    double content=0;
    if(n.kind==1) {
        int w=0,h=0;
        if(!paragraphDimensions(cr,p,width,w,h)) return false;
        g.height=h; return true;
    }
    g.children.resize(n.children.size()); g.childX.resize(n.children.size()); g.childY.resize(n.children.size());
    if(n.kind==3||n.kind==4) {
        int available=g.bodyWidth-(n.cols-1)*n.columnGap;
        if(available<n.cols) return false;
        std::vector<int> xs(n.cols+1,0);
        double sum=0,partial=0; for(double v:n.weights) sum+=v;
        for(int c=0;c<n.cols;c++) { partial+=n.weights[c]; xs[c+1]=c+1==n.cols?available:static_cast<int>(std::lround(available*partial/sum)); }
        for(int r=0;r<n.rows;r++) {
            int rowH=0;
            for(int c=0;c<n.cols;c++) {
                size_t i=r*n.cols+c; int cw=xs[c+1]-xs[c];
                if(cw<1||!nodeGeometry(cr,n.children[i],cw,g.children[i])) return false;
                rowH=std::max(rowH,g.children[i].height);
                g.childX[i]=xs[c]+c*n.columnGap; g.childY[i]=content;
            }
            // Stretch cell decorations to the row height while retaining natural content placement.
            for(int c=0;c<n.cols;c++) g.children[r*n.cols+c].height=rowH;
            content+=rowH; if(r+1<n.rows) content+=n.rowGap;
        }
    } else {
        double gutter=n.kind==5?listSpace(p.list):0;
        int cw=static_cast<int>(std::floor(g.bodyWidth-gutter));
        if(cw<1) return false;
        for(size_t i=0;i<n.children.size();++i) {
            if(!nodeGeometry(cr,n.children[i],cw,g.children[i])) return false;
            int h=g.children[i].height;
            if(n.kind==5) {
                Paragraph marker; marker.list=p.list;
                if(marker.list.mode==2) marker.list.number+=i;
                auto ml=makeMarker(cr,marker); if(!ml) return false;
                int mw=0,mh=0; pango_layout_get_pixel_size(ml.get(),&mw,&mh); h=std::max(h,mh);
            }
            g.childX[i]=gutter; g.childY[i]=content; g.itemHeight.push_back(h);
            content+=h; if(i+1<n.children.size()) content+=n.gap;
        }
    }
    double total=content+f.marginTop+f.marginBottom+b.paddingTop+b.paddingBottom+2*b.borderWidth;
    if(total<0||total>100000000) return false;
    g.bodyHeight=static_cast<int>(std::ceil(content));
    g.height=static_cast<int>(std::ceil(total)); return true;
}
void nodeColor(cairo_t *cr,t_CKINT rgb) { cairo_set_source_rgb(cr,((rgb>>16)&255)/255.0,((rgb>>8)&255)/255.0,(rgb&255)/255.0); }
bool drawNode(cairo_t *cr,const Node &n,const NodeGeometry &g,double x,double y) {
    const auto &p=n.paragraph; const auto &b=p.box; const auto &f=p.layout;
    if(b.opacity==0||g.height==0) return true;
    double bx=x+f.marginLeft,by=y+f.marginTop,bw=g.width-f.marginLeft-f.marginRight,bh=g.height-f.marginTop-f.marginBottom;
    if(bh<=0) return true;
    cairo_save(cr); cairo_rectangle(cr,bx,by,bw,bh); cairo_clip(cr);
    if(b.opacity<1) cairo_push_group(cr);
    if(b.backgroundColor>=0) { nodeColor(cr,b.backgroundColor); cairo_paint(cr); }
    if(b.borderWidth>0) {
        nodeColor(cr,b.borderColor); cairo_set_line_width(cr,b.borderWidth);
        double half=b.borderWidth/2;
        cairo_rectangle(cr,bx+half,by+half,bw-b.borderWidth,bh-b.borderWidth); cairo_stroke(cr);
    }
    double tx=x+g.bodyX,ty=y+g.bodyY;
    double ch=bh-b.paddingTop-b.paddingBottom-2*b.borderWidth;
    cairo_save(cr); cairo_rectangle(cr,tx,ty,g.bodyWidth,std::max(0.0,ch)); cairo_clip(cr);
    bool ok=true;
    if(n.kind==1) {
        auto l=makeLayout(cr,p,g.width);
        if(!l) ok=false;
        else {
            cairo_set_source_rgb(cr,0,0,0);
            if(p.list.mode) {
                auto ml=makeMarker(cr,p); if(!ml) ok=false;
                else {
                    double mx=tx+p.list.level*p.list.levelIndent;
                    cairo_save(cr); cairo_rectangle(cr,mx,ty,p.list.markerWidth,ch); cairo_clip(cr);
                    cairo_move_to(cr,mx,ty); showTextLayout(cr,ml.get()); cairo_restore(cr);
                }
            }
            cairo_rectangle(cr,tx+listSpace(p.list),ty,g.bodyWidth-listSpace(p.list),ch); cairo_clip(cr);
            cairo_move_to(cr,tx+listSpace(p.list),ty); paintTextLayout(cr,l.get(),p);
        }
    } else for(size_t i=0;i<n.children.size()&&ok;i++) {
        if(n.kind==5) {
            Paragraph marker; marker.list=p.list;
            if(marker.list.mode==2) marker.list.number+=i;
            auto ml=makeMarker(cr,marker);
            if(!ml) { ok=false; break; }
            double mx=tx+p.list.level*p.list.levelIndent,my=ty+g.childY[i];
            cairo_save(cr); cairo_rectangle(cr,mx,my,p.list.markerWidth,g.itemHeight[i]); cairo_clip(cr);
            cairo_set_source_rgb(cr,0,0,0); cairo_move_to(cr,mx,my); showTextLayout(cr,ml.get()); cairo_restore(cr);
        }
        ok=drawNode(cr,n.children[i],g.children[i],tx+g.childX[i],ty+g.childY[i]);
    }
    cairo_restore(cr);
    if(b.opacity<1) { cairo_pop_group_to_source(cr); cairo_paint_with_alpha(cr,b.opacity); }
    cairo_restore(cr);
    return ok&&cairo_status(cr)==CAIRO_STATUS_SUCCESS;
}
bool visitNode(cairo_t *cr,const Node &n,int width,int canvasHeight,int64_t &y,bool draw) {
    NodeGeometry g;
    if(!nodeGeometry(cr,n,width,g)||g.height>100000000-y) return false;
    if(draw&&y<canvasHeight&&!drawNode(cr,n,g,0,y)) return false;
    y+=g.height; return true;
}
}
CK_DLL_MFUN(text_doc_measure) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto i=GET_NEXT_INT(ARGS),width=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!indexOK(d,i)||width<1||width>4096||!a||API->object->array_int_size(a)!=2) return;
        std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)> surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,1,1),cairo_surface_destroy);
        if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return;
        std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
        if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return;
        int w=0,h=0; if(!paragraphDimensions(cr.get(),d->paragraphs[i],width,w,h)) return;
        API->object->array_int_set_idx(a,0,w); API->object->array_int_set_idx(a,1,h); RETURN->v_int=1;
    } catch(...) {}
}
namespace {
bool measureDocument(cairo_t *cr,const Document &d,int width,int &w,int &h) {
    if(width<1||width>4096||cairo_status(cr)!=CAIRO_STATUS_SUCCESS) return false;
    int maxW=0; int64_t totalH=0;
    for(const auto &p:d.paragraphs) {
        int pw=0,ph=0; if(!paragraphDimensions(cr,p,width,pw,ph)) return false;
        if(pw>maxW) maxW=pw;
        totalH+=ph; if(totalH>100000000) return false;
    }
    for(const auto &b:d.tables) {
        if(!drawTable(cr,b.table,width,0,totalH,false)) return false;
        maxW=std::max(maxW,static_cast<int>(width));
    }
    for(const auto &b:d.nodes) {
        if(!visitNode(cr,b.node,width,0,totalH,false)) return false;
        maxW=std::max(maxW,static_cast<int>(width));
    }
    w=maxW; h=static_cast<int>(totalH);
    return true;
}
}
CK_DLL_MFUN(text_doc_measure_document) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto width=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!d||width<1||width>4096||!a||API->object->array_int_size(a)!=2) return;
        std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)> surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,1,1),cairo_surface_destroy);
        if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return;
        std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
        if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return;
        int maxW=0,totalH=0;
        if(!measureDocument(cr.get(),*d,width,maxW,totalH)) return;
        API->object->array_int_set_idx(a,0,maxW); API->object->array_int_set_idx(a,1,totalH); RETURN->v_int=1;
    } catch(...) {}
}
namespace {
using SurfacePtr=std::unique_ptr<cairo_surface_t,decltype(&cairo_surface_destroy)>;
bool validCanvas(t_CKINT w,t_CKINT h,t_CKINT bg) {
    return w>=1&&w<=4096&&h>=1&&h<=4096&&w*h<=4194304&&bg>=-1&&bg<=0xffffff;
}
bool drawDocument(cairo_t *cr,const Document &d,int w,int h) {
    // Validate all paragraphs, including those beyond the visible canvas.
    int64_t y=0; size_t block=0,node=0;
    for(size_t pi=0;pi<=d.paragraphs.size();++pi) {
        while((block<d.tables.size()&&d.tables[block].after==pi)||(node<d.nodes.size()&&d.nodes[node].after==pi)) {
            bool table=block<d.tables.size()&&d.tables[block].after==pi;
            bool tree=node<d.nodes.size()&&d.nodes[node].after==pi;
            if(table&&(!tree||d.tables[block].order<d.nodes[node].order)) {
                if(!drawTable(cr,d.tables[block++].table,w,h,y,true)) return false;
            } else if(!visitNode(cr,d.nodes[node++].node,w,h,y,true)) return false;
        }
        if(pi==d.paragraphs.size()) break;
        const auto &p=d.paragraphs[pi];
        auto layout=makeLayout(cr,p,w);
        if(!layout) return false;
        int contentW=0,contentH=0;
        pango_layout_get_pixel_size(layout.get(),&contentW,&contentH);
        LayoutPtr marker(nullptr,g_object_unref);
        if(p.list.mode) { marker=makeMarker(cr,p); if(!marker) return false; int mw=0,mh=0; pango_layout_get_pixel_size(marker.get(),&mw,&mh); contentH=std::max(contentH,mh); }
        double totalW=contentW+p.layout.marginLeft+p.layout.marginRight+p.box.paddingLeft+p.box.paddingRight+2*p.box.borderWidth+listSpace(p.list);
        double totalH=contentH+p.layout.marginTop+p.layout.marginBottom+p.box.paddingTop+p.box.paddingBottom+2*p.box.borderWidth;
        if(totalW<0||totalH<0||totalW>100000000||totalH>100000000) return false;
        if(y<h&&!p.list.mode&&p.box.opacity==1&&p.box.borderWidth==0&&p.box.backgroundColor<0&&p.box.paddingLeft==0&&p.box.paddingRight==0&&p.box.paddingTop==0&&p.box.paddingBottom==0) {
            cairo_save(cr);
            cairo_rectangle(cr,p.layout.marginLeft,0,w-p.layout.marginLeft-p.layout.marginRight,h);
            cairo_clip(cr);
            cairo_move_to(cr,p.layout.marginLeft,y+p.layout.marginTop);
            cairo_set_source_rgb(cr,0,0,0);
            paintTextLayout(cr,layout.get(),p);
            cairo_restore(cr);
        } else if(y<h&&p.box.opacity>0) {
            const auto &box=p.box;
            double x=p.layout.marginLeft, top=y+p.layout.marginTop;
            double bw=w-p.layout.marginLeft-p.layout.marginRight;
            double bh=contentH+box.paddingTop+box.paddingBottom+2*box.borderWidth;
            auto color=[&](t_CKINT rgb) { cairo_set_source_rgb(cr,((rgb>>16)&255)/255.0,((rgb>>8)&255)/255.0,(rgb&255)/255.0); };
            cairo_save(cr);
            cairo_rectangle(cr,x,top,bw,bh);
            cairo_clip(cr);
            if(box.opacity<1) cairo_push_group(cr);
            if(box.backgroundColor>=0) {
                color(box.backgroundColor); cairo_paint(cr);
            }
            if(box.borderWidth>0) {
                color(box.borderColor);
                cairo_set_line_width(cr,box.borderWidth);
                double half=box.borderWidth/2;
                cairo_rectangle(cr,x+half,top+half,bw-box.borderWidth,bh-box.borderWidth);
                cairo_stroke(cr);
            }
            cairo_save(cr);
            double tx=x+box.borderWidth+box.paddingLeft,ty=top+box.borderWidth+box.paddingTop;
            cairo_rectangle(cr,tx,ty,bw-2*box.borderWidth-box.paddingLeft-box.paddingRight,contentH);
            cairo_clip(cr);
            cairo_set_source_rgb(cr,0,0,0);
            if(marker) {
                double mx=tx+p.list.level*p.list.levelIndent;
                cairo_save(cr);
                cairo_rectangle(cr,mx,ty,p.list.markerWidth,contentH); cairo_clip(cr);
                cairo_move_to(cr,mx,ty); showTextLayout(cr,marker.get());
                cairo_restore(cr);
            }
            cairo_rectangle(cr,tx+listSpace(p.list),ty,bw-2*box.borderWidth-box.paddingLeft-box.paddingRight-listSpace(p.list),contentH);
            cairo_clip(cr);
            cairo_move_to(cr,tx+listSpace(p.list),ty);
            paintTextLayout(cr,layout.get(),p);
            cairo_restore(cr);
            if(box.opacity<1) { cairo_pop_group_to_source(cr); cairo_paint_with_alpha(cr,box.opacity); }
            cairo_restore(cr);
        }
        y+=static_cast<int64_t>(std::ceil(totalH));
        if(y>100000000||cairo_status(cr)!=CAIRO_STATUS_SUCCESS) return false;
    }
    return cairo_status(cr)==CAIRO_STATUS_SUCCESS;
}
SurfacePtr renderDocument(const Document &d,int w,int h,t_CKINT bg) {
    SurfacePtr surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,w,h),cairo_surface_destroy);
    if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return SurfacePtr(nullptr,cairo_surface_destroy);
    std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
    if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return SurfacePtr(nullptr,cairo_surface_destroy);
    cairo_set_operator(cr.get(),CAIRO_OPERATOR_SOURCE);
    if(bg<0) cairo_set_source_rgba(cr.get(),0,0,0,0);
    else cairo_set_source_rgb(cr.get(),((bg>>16)&255)/255.0,((bg>>8)&255)/255.0,(bg&255)/255.0);
    cairo_paint(cr.get());
    cairo_set_operator(cr.get(),CAIRO_OPERATOR_OVER);
    if(!drawDocument(cr.get(),d,w,h)) return SurfacePtr(nullptr,cairo_surface_destroy);
    cairo_surface_flush(surface.get());
    if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return SurfacePtr(nullptr,cairo_surface_destroy);
    return surface;
}
bool validPage(const PageStyle &p) {
    return validCanvas(p.width,p.height,p.backgroundColor)&&p.width>p.marginLeft+p.marginRight&&p.height>p.marginTop+p.marginBottom;
}
struct PageEntry { int kind=0; size_t index=0; int page=0; int y=0,offset=0,height=0; int firstRow=0,rowCount=0; };
// Measure boundaries between shaped lines in the original full-width layout.
// Integer cuts never slice through the logical extents of adjacent lines.
bool paragraphCuts(cairo_t *cr,const Paragraph &p,int width,int height,std::vector<int> &cuts) {
    auto layout=makeLayout(cr,p,width);
    if(!layout) return false;
    double top=p.layout.marginTop+p.box.paddingTop+p.box.borderWidth;
    std::unique_ptr<PangoLayoutIter,decltype(&pango_layout_iter_free)> it(pango_layout_get_iter(layout.get()),pango_layout_iter_free);
    if(!it) return false;
    cuts.push_back(0);
    for(;;) {
        int y0=0,y1=0;
        pango_layout_iter_get_line_yrange(it.get(),&y0,&y1);
        if(!pango_layout_iter_next_line(it.get())) break;
        int cut=static_cast<int>(std::ceil(top+static_cast<double>(y1)/PANGO_SCALE));
        if(cut>cuts.back()&&cut<height) cuts.push_back(cut);
    }
    // Final line and trailing decoration are indivisible.
    cuts.push_back(height);
    return true;
}
bool planPages(const Document &d,const PageStyle &p,std::vector<PageEntry> &entries,int &count) {
    if(!validPage(p)) return false;
    SurfacePtr surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,1,1),cairo_surface_destroy);
    if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return false;
    std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
    if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return false;
    int width=p.width-p.marginLeft-p.marginRight, height=p.height-p.marginTop-p.marginBottom-p.headerHeight-p.footerHeight;
    if(height<=0) return false;

    const size_t blocks=d.paragraphs.size()+d.tables.size()+d.nodes.size();
    if(!p.breaks.empty()&&static_cast<size_t>(p.breaks.back())>=blocks) return false;
    count=1; int used=0; size_t nextBreak=0,ordinal=0;
    auto advance=[&]() { if(count>=4096) return false; ++count; used=0; return true; };
    auto boundary=[&]() {
        bool force=nextBreak<p.breaks.size()&&static_cast<size_t>(p.breaks[nextBreak])==ordinal;
        ++ordinal;
        if(force) { ++nextBreak; return advance(); }
        return true;
    };
    auto place=[&](int kind,size_t index,int h) {
        if(h<0||h>height||!boundary()) return false;
        if(h>height-used&&!advance()) return false;
        entries.push_back({kind,index,count-1,used,0,h}); used+=h; return true;
    };
    auto split=[&](size_t index,int h) {
        if(!boundary()) return false;
        std::vector<int> cuts;
        if(!paragraphCuts(cr.get(),d.paragraphs[index],width,h,cuts)) return false;
        size_t from=0;
        while(from+1<cuts.size()) {
            size_t to=from;
            while(to+1<cuts.size()&&cuts[to+1]-cuts[from]<=height-used) ++to;
            if(to==from) { if(!used||!advance()) return false; continue; }
            int n=cuts[to]-cuts[from];
            entries.push_back({0,index,count-1,used,cuts[from],n});
            used+=n; from=to;
            if(from+1<cuts.size()&&!advance()) return false;
        }
        return true;
    };
    auto splitTable=[&](size_t index,const std::vector<int> &heights) {
        if(!boundary()) return false;
        const auto &table=d.tables[index].table;
        size_t from=0;
        while(from<heights.size()) {
            size_t to=from; int n=0;
            while(to<heights.size()) {
                int add=heights[to]+(to>from?table.rowGap:0);
                if(add>height-used-n) break;
                n+=add; ++to;
            }
            if(to==from) { if(!used||!advance()) return false; continue; }
            entries.push_back({1,index,count-1,used,0,n,static_cast<int>(from),static_cast<int>(to-from)});
            used+=n; from=to;
            if(from<heights.size()&&!advance()) return false;
        }
        return true;
    };
    size_t block=0,node=0;
    for(size_t pi=0;pi<=d.paragraphs.size();++pi) {
        while((block<d.tables.size()&&d.tables[block].after==pi)||(node<d.nodes.size()&&d.nodes[node].after==pi)) {
            bool table=block<d.tables.size()&&d.tables[block].after==pi;
            bool tree=node<d.nodes.size()&&d.nodes[node].after==pi;
            if(table&&(!tree||d.tables[block].order<d.nodes[node].order)) {
                std::vector<int> xs,hs; int h=0;
                if(!tableGeometry(cr.get(),d.tables[block].table,width,xs,hs,h)) return false;
                if(p.splitTables&&!d.tables[block].table.grid&&d.tables[block].table.spans.empty()&&h>height-used) {
                    if(!splitTable(block,hs)) return false;
                } else if(!place(1,block,h)) return false;
                ++block;
            } else {
                NodeGeometry g;
                if(!nodeGeometry(cr.get(),d.nodes[node].node,width,g)||!place(2,node,g.height)) return false;
                ++node;
            }
        }
        if(pi==d.paragraphs.size()) break;
        int w=0,h=0;
        if(!paragraphDimensions(cr.get(),d.paragraphs[pi],width,w,h)) return false;
        if(p.splitParagraphs&&h>height-used&&h>0) { if(!split(pi,h)) return false; }
        else if(!place(0,pi,h)) return false;
    }
    // Validate actual expanded strings only after the final page count is known.
    auto fits=[&](const Paragraph &source,int bandHeight,int index) {
        if(!bandHeight) return true;
        Paragraph expanded; int fw=0,fh=0;
        return expandPageBand(source,p,index,count,expanded)&&
               paragraphDimensions(cr.get(),expanded,width,fw,fh)&&fh<=bandHeight;
    };
    for(int i=0;i<(p.numbering?count:1);++i)
        if(!fits(p.header,p.headerHeight,i)||!fits(p.footer,p.footerHeight,i)) return false;
    return true;
}

bool drawPageContent(cairo_t *cr,const Document &source,const std::vector<PageEntry> &entries,const PageStyle &p,int index,int count) {
    int w=p.width-p.marginLeft-p.marginRight;
    int h=p.height-p.marginTop-p.marginBottom-p.headerHeight-p.footerHeight;
    auto band=[&](const Paragraph &paragraph,int y,int height) {
        if(!height) return true;
        Paragraph expanded;
        if(!expandPageBand(paragraph,p,index,count,expanded)) return false;
        Document d; d.paragraphs.push_back(std::move(expanded));
        cairo_save(cr); cairo_translate(cr,p.marginLeft,y);
        cairo_rectangle(cr,0,0,w,height); cairo_clip(cr);
        bool ok=drawDocument(cr,d,w,height);
        cairo_restore(cr); return ok;
    };
    if(!band(p.header,p.marginTop,p.headerHeight)) return false;
    if(!band(p.footer,p.height-p.marginBottom-p.footerHeight,p.footerHeight)) return false;
    cairo_save(cr); cairo_translate(cr,p.marginLeft,p.marginTop+p.headerHeight);
    cairo_rectangle(cr,0,0,w,h); cairo_clip(cr);
    if(!p.splitParagraphs&&!p.splitTables) {
        Document selected;
        for(const auto &e:entries) if(e.page==index) {
            if(e.kind==1) selected.tables.push_back({selected.paragraphs.size(),source.tables[e.index].table,selected.nextOrder++});
            else if(e.kind==2) selected.nodes.push_back({selected.paragraphs.size(),source.nodes[e.index].node,selected.nextOrder++});
            else selected.paragraphs.push_back(source.paragraphs[e.index]);
        }
        bool ok=drawDocument(cr,selected,w,h);
        cairo_restore(cr); return ok;
    }
    bool ok=true;
    for(const auto &e:entries) if(e.page==index) {
        Document selected;
        if(e.kind==1) {
            Table table=source.tables[e.index].table;
            if(e.rowCount) {
                const auto &original=source.tables[e.index].table;
                auto begin=original.cells.begin()+e.firstRow*original.cols;
                table.cells.assign(begin,begin+e.rowCount*original.cols);
                table.rows=e.rowCount;
                if(!original.rowMinimums.empty()) {
                    auto first=original.rowMinimums.begin()+e.firstRow;
                    table.rowMinimums.assign(first,first+e.rowCount);
                }
            }
            selected.tables.push_back({0,std::move(table),0});
        }
        else if(e.kind==2) selected.nodes.push_back({0,source.nodes[e.index].node,0});
        else selected.paragraphs.push_back(source.paragraphs[e.index]);
        cairo_save(cr);
        cairo_rectangle(cr,0,e.y,w,e.height); cairo_clip(cr);
        cairo_translate(cr,0,e.y-e.offset);
        ok=drawDocument(cr,selected,w,h+e.offset);
        cairo_restore(cr);
        if(!ok) break;
    }
    cairo_restore(cr); return ok;
}

SurfacePtr renderPage(const Document &d,const PageStyle &p,t_CKINT page) {
    std::vector<PageEntry> entries; int count=0;
    if(!planPages(d,p,entries,count)||page<0||page>=count) return SurfacePtr(nullptr,cairo_surface_destroy);
    SurfacePtr surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,p.width,p.height),cairo_surface_destroy);
    if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return SurfacePtr(nullptr,cairo_surface_destroy);
    std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
    if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return SurfacePtr(nullptr,cairo_surface_destroy);
    cairo_set_operator(cr.get(),CAIRO_OPERATOR_SOURCE);
    if(p.backgroundColor<0) cairo_set_source_rgba(cr.get(),0,0,0,0);
    else cairo_set_source_rgb(cr.get(),((p.backgroundColor>>16)&255)/255.0,((p.backgroundColor>>8)&255)/255.0,(p.backgroundColor&255)/255.0);
    cairo_paint(cr.get()); cairo_set_operator(cr.get(),CAIRO_OPERATOR_OVER);
    if(!drawPageContent(cr.get(),d,entries,p,static_cast<int>(page),count)) return SurfacePtr(nullptr,cairo_surface_destroy);
    cairo_surface_flush(surface.get());
    if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return SurfacePtr(nullptr,cairo_surface_destroy);
    return surface;
}
int flowPageCount(const FrameFlow &flow) {
    int count=0;
    for(const auto &f:flow.frames) count=std::max(count,static_cast<int>(f.page)+1);
    return count;
}
SurfacePtr renderFlowPage(const FrameFlow &flow,int w,int h,t_CKINT bg,t_CKINT page) {
    auto fail=[](){ return SurfacePtr(nullptr,cairo_surface_destroy); };
    if(!flow.planned||!validCanvas(w,h,bg)||page<0||page>=flowPageCount(flow)) return fail();
    for(const auto &f:flow.frames) if(f.x+f.width>w||f.y+f.height>h) return fail();
    SurfacePtr surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,w,h),cairo_surface_destroy);
    if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return fail();
    std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
    if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return fail();
    auto *ctx=cr.get();
    cairo_set_operator(ctx,CAIRO_OPERATOR_SOURCE);
    if(bg<0) cairo_set_source_rgba(ctx,0,0,0,0); else nodeColor(ctx,bg);
    cairo_paint(ctx); cairo_set_operator(ctx,CAIRO_OPERATOR_OVER);
    for(size_t i=0;i<flow.frames.size();++i) {
        const auto &f=flow.frames[i]; const auto &b=f.box;
        const auto &slice=flow.slices[i];
        if(f.page!=page||b.opacity==0) continue;
        cairo_save(ctx); cairo_rectangle(ctx,f.x,f.y,f.width,f.height); cairo_clip(ctx);
        if(b.opacity<1) cairo_push_group(ctx);
        if(b.backgroundColor>=0) { nodeColor(ctx,b.backgroundColor); cairo_paint(ctx); }
        if(b.borderWidth>0) {
            nodeColor(ctx,b.borderColor); cairo_set_line_width(ctx,b.borderWidth);
            double half=b.borderWidth/2;
            cairo_rectangle(ctx,f.x+half,f.y+half,f.width-b.borderWidth,f.height-b.borderWidth); cairo_stroke(ctx);
        }
        if(slice.start!=slice.end) {
            double tx=f.x+b.paddingLeft+b.borderWidth,ty=f.y+b.paddingTop+b.borderWidth;
            int iw=static_cast<int>(std::floor(f.width-b.paddingLeft-b.paddingRight-2*b.borderWidth));
            auto rest=flowRemainder(flow.source,slice.start);
            auto layout=makeLayout(ctx,rest,iw);
            if(!layout) return fail();
            ty+=applyFrameBaseline(layout.get(),f,ty);
            cairo_save(ctx);
            cairo_rectangle(ctx,tx,ty,iw,slice.bottom/static_cast<double>(PANGO_SCALE)); cairo_clip(ctx);
            cairo_set_source_rgb(ctx,0,0,0); cairo_move_to(ctx,tx,ty);
            paintTextLayout(ctx,layout.get(),rest); cairo_restore(ctx);
        }
        if(b.opacity<1) { cairo_pop_group_to_source(ctx); cairo_paint_with_alpha(ctx,b.opacity); }
        cairo_restore(ctx);
    }
    cairo_surface_flush(surface.get());
    if(cairo_status(ctx)!=CAIRO_STATUS_SUCCESS||cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return fail();
    return surface;
}
cairo_status_t textWritePng(void *closure,const unsigned char *data,unsigned int size) {
    return std::fwrite(data,1,size,static_cast<FILE *>(closure))==size?CAIRO_STATUS_SUCCESS:CAIRO_STATUS_WRITE_ERROR;
}
}
CK_DLL_MFUN(text_flow_page_count) {
    auto *p=flowState(SELF,API); RETURN->v_int=p&&p->planned?flowPageCount(*p):-1;
}
CK_DLL_MFUN(text_flow_export_page) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto page=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),bg=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!p||!validCanvas(w,h,bg)||!a||API->object->array_int_size(a)!=w*h*4) return;
        auto surface=renderFlowPage(*p,w,h,bg,page); if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get()); int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24; size_t i=(static_cast<size_t>(y)*w+x)*4;
            for(int c=0;c<3;++c) {
                unsigned q=(v>>(16-8*c))&255;
                API->object->array_int_set_idx(a,i+c,alpha?std::min(255u,(q*255+alpha/2)/alpha):0);
            }
            API->object->array_int_set_idx(a,i+3,alpha);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_save_page) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto page=GET_NEXT_INT(ARGS),w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),bg=GET_NEXT_INT(ARGS);
        if(!p||!validCanvas(w,h,bg)||path.size()<4||path.substr(path.size()-4)!=".png"||path.find('\0')!=std::string::npos) return;
        auto surface=renderFlowPage(*p,w,h,bg,page); if(!surface) return;
        FILE *f=mediaio::openNew(path.c_str()); if(!f) return;
        bool ok=cairo_surface_write_to_png_stream(surface.get(),textWritePng,f)==CAIRO_STATUS_SUCCESS;
        if(std::fclose(f)!=0) ok=false;
        if(!ok) { std::remove(path.c_str()); return; }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_export_pixels) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),bg=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!d||!validCanvas(w,h,bg)||!a||API->object->array_int_size(a)!=w*h*4) return;
        auto surface=renderDocument(*d,w,h,bg);
        if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24; size_t i=(static_cast<size_t>(y)*w+x)*4;
            for(int c=0;c<3;++c) {
                unsigned q=(v>>(16-8*c))&255;
                API->object->array_int_set_idx(a,i+c,alpha?std::min(255u,(q*255+alpha/2)/alpha):0);
            }
            API->object->array_int_set_idx(a,i+3,alpha);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_save_png) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),bg=GET_NEXT_INT(ARGS);
        if(!d||!validCanvas(w,h,bg)||path.size()<4||path.substr(path.size()-4)!=".png") return;
        auto surface=renderDocument(*d,w,h,bg);
        if(!surface) return;
        FILE *f=mediaio::openNew(path.c_str());
        if(!f) return;
        bool ok=cairo_surface_write_to_png_stream(surface.get(),textWritePng,f)==CAIRO_STATUS_SUCCESS;
        if(std::fclose(f)!=0) ok=false;
        if(!ok) { std::remove(path.c_str()); return; }
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(text_doc_save_svg) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto w=GET_NEXT_INT(ARGS),h=GET_NEXT_INT(ARGS),bg=GET_NEXT_INT(ARGS);
        if(!d||!validCanvas(w,h,bg)||path.size()<4||path.substr(path.size()-4)!=".svg"||path.find('\0')!=std::string::npos) return;
        FILE *f=mediaio::openNew(path.c_str());
        if(!f) return;
        bool ok=false;
        try {
            SurfacePtr surface(cairo_svg_surface_create_for_stream(textWritePng,f,w,h),cairo_surface_destroy);
            if(cairo_surface_status(surface.get())==CAIRO_STATUS_SUCCESS) {
                cairo_svg_surface_restrict_to_version(surface.get(),CAIRO_SVG_VERSION_1_1);
#if CAIRO_VERSION >= CAIRO_VERSION_ENCODE(1,16,0)
                cairo_svg_surface_set_document_unit(surface.get(),CAIRO_SVG_UNIT_PX);
#endif
                {
                    std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
                    if(cairo_status(cr.get())==CAIRO_STATUS_SUCCESS) {
                        cairo_rectangle(cr.get(),0,0,w,h); cairo_clip(cr.get());
                        if(bg>=0) { nodeColor(cr.get(),bg); cairo_paint(cr.get()); }
                        ok=drawDocument(cr.get(),*d,w,h)&&cairo_status(cr.get())==CAIRO_STATUS_SUCCESS;
                    }
                }
                cairo_surface_finish(surface.get());
                ok=ok&&cairo_surface_status(surface.get())==CAIRO_STATUS_SUCCESS;
            }
        } catch(...) { ok=false; }
        if(std::fclose(f)!=0) ok=false;
        if(!ok) { std::remove(path.c_str()); return; }
        RETURN->v_int=1;
    } catch(...) {}
}


CK_DLL_MFUN(text_doc_save_pdf) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto *p=pageState(GET_NEXT_OBJECT(ARGS),API);
        if(!d||!p||path.size()<4||path.substr(path.size()-4)!=".pdf"||path.find('\0')!=std::string::npos) return;
        std::vector<PageEntry> entries; int count=0;
        if(!planPages(*d,*p,entries,count)) return;
        FILE *f=mediaio::openNew(path.c_str()); if(!f) return;
        bool ok=false;
        try {
            // Page geometry is expressed in logical pixels; PDF uses 72 points per inch.
            constexpr double scale=72.0/96.0;
            SurfacePtr surface(cairo_pdf_surface_create_for_stream(textWritePng,f,p->width*scale,p->height*scale),cairo_surface_destroy);
            if(cairo_surface_status(surface.get())==CAIRO_STATUS_SUCCESS) {
                {
                    std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
                    ok=cairo_status(cr.get())==CAIRO_STATUS_SUCCESS;
                    for(int page=0;ok&&page<count;++page) {
                        cairo_save(cr.get());
                        cairo_scale(cr.get(),scale,scale);
                        if(p->backgroundColor>=0) { nodeColor(cr.get(),p->backgroundColor); cairo_paint(cr.get()); }
                        ok=drawPageContent(cr.get(),*d,entries,*p,page,count);
                        cairo_restore(cr.get());
                        if(ok) cairo_show_page(cr.get());
                        ok=ok&&cairo_status(cr.get())==CAIRO_STATUS_SUCCESS;
                    }
                }
                cairo_surface_finish(surface.get());
                ok=ok&&cairo_surface_status(surface.get())==CAIRO_STATUS_SUCCESS;
            }
        } catch(...) { ok=false; }
        if(std::fclose(f)!=0) ok=false;
        if(!ok) { std::remove(path.c_str()); return; }
        RETURN->v_int=1;
    } catch(...) {}
}

CK_DLL_MFUN(text_doc_page_count) {
    RETURN->v_int=-1;
    try {
        auto *d=docState(SELF,API); auto *p=pageState(GET_NEXT_OBJECT(ARGS),API);
        std::vector<PageEntry> entries; int n=0;
        if(d&&p&&planPages(*d,*p,entries,n)) RETURN->v_int=n;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_export_page) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto *p=pageState(GET_NEXT_OBJECT(ARGS),API); auto page=GET_NEXT_INT(ARGS);
        auto a=reinterpret_cast<Chuck_DL_Api::ArrayInt>(GET_NEXT_OBJECT(ARGS));
        if(!d||!p||!validPage(*p)||!a||API->object->array_int_size(a)!=p->width*p->height*4) return;
        int w=p->width,h=p->height;
        auto surface=renderPage(*d,*p,page);
        if(!surface) return;
        auto *data=cairo_image_surface_get_data(surface.get());
        int stride=cairo_image_surface_get_stride(surface.get());
        if(!data) return;
        for(int y=0;y<h;++y) for(int x=0;x<w;++x) {
            uint32_t v; std::memcpy(&v,data+static_cast<size_t>(y)*stride+x*4,4);
            unsigned alpha=v>>24; size_t i=(static_cast<size_t>(y)*w+x)*4;
            for(int c=0;c<3;++c) {
                unsigned q=(v>>(16-8*c))&255;
                API->object->array_int_set_idx(a,i+c,alpha?std::min(255u,(q*255+alpha/2)/alpha):0);
            }
            API->object->array_int_set_idx(a,i+3,alpha);
        }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_save_page) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto *p=pageState(GET_NEXT_OBJECT(ARGS),API); auto page=GET_NEXT_INT(ARGS);
        if(!d||!p||!validPage(*p)||path.size()<4||path.substr(path.size()-4)!=".png") return;
        auto surface=renderPage(*d,*p,page);
        if(!surface) return;
        FILE *f=mediaio::openNew(path.c_str());
        if(!f) return;
        bool ok=cairo_surface_write_to_png_stream(surface.get(),textWritePng,f)==CAIRO_STATUS_SUCCESS;
        if(std::fclose(f)!=0) ok=false;
        if(!ok) { std::remove(path.c_str()); return; }
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
constexpr size_t nativeLimit=32*1024*1024;
struct NativeWriter {
    std::vector<unsigned char> data;
    void u32(uint32_t v) { for(int i=0;i<4;i++) data.push_back(static_cast<unsigned char>(v>>(8*i))); }
    void real(double v) {
        static_assert(sizeof(double)==8&&std::numeric_limits<double>::is_iec559,"binary64 required");
        uint64_t bits; std::memcpy(&bits,&v,8);
        for(int i=0;i<8;i++) data.push_back(static_cast<unsigned char>(bits>>(8*i)));
    }
    void str(const std::string &v) { u32(static_cast<uint32_t>(v.size())); data.insert(data.end(),v.begin(),v.end()); }
    void style(const Style &v) {
        str(v.font); real(v.size); u32(v.weight); u32(v.italic); u32(v.underline); u32(v.strikethrough); u32(v.script);
        u32(static_cast<uint32_t>(v.rgb)); u32(static_cast<uint32_t>(v.background));
        real(v.spacing); real(v.rise); real(v.opacity);
        str(v.features); real(v.wordSpacing);
        real(v.outlineWidth); u32(v.outlineColor);
        real(v.shadowX); real(v.shadowY); u32(v.shadowColor);
    }
    void paragraph(const Paragraph &v) {
        str(v.text); u32(static_cast<uint32_t>(v.baseBytes)); style(v.style);
        u32(static_cast<uint32_t>(v.runs.size()));
        for(const auto &run:v.runs) { str(run.text); style(run.style); }
        const auto &f=v.layout;
        u32(f.alignment); u32(f.wrapMode); u32(f.direction);
        real(f.lineSpacing); real(f.indent); real(f.marginLeft); real(f.marginRight); real(f.marginTop); real(f.marginBottom);
        u32(static_cast<uint32_t>(f.tabCount));
        for(size_t i=0;i<f.tabCount;++i) u32(f.tabs[i]);
        str(f.language.data()); real(f.initialScale);
        const auto &b=v.box;
        real(b.paddingLeft); real(b.paddingRight); real(b.paddingTop); real(b.paddingBottom); real(b.borderWidth);
        u32(static_cast<uint32_t>(b.borderColor)); u32(static_cast<uint32_t>(b.backgroundColor)); real(b.opacity);
        const auto &l=v.list;
        str(l.marker); u32(l.mode); u32(l.number); u32(l.level); real(l.levelIndent); real(l.markerWidth);
    }
    void table(const Table &v) {
        u32(v.grid?1:0); u32(v.rows); u32(v.cols); u32(v.columnGap); u32(v.rowGap);
        for(double w:v.weights) real(w);
        for(const auto &cell:v.cells) paragraph(cell);
        u32(static_cast<uint32_t>(v.rowMinimums.size()));
        for(auto height:v.rowMinimums) u32(height);
        u32(static_cast<uint32_t>(v.spans.size()));
        for(const auto &span:v.spans) {
            u32(span.row); u32(span.col); u32(span.rows); u32(span.cols);
        }
    }
    void node(const Node &v) {
        u32(v.kind); paragraph(v.paragraph); real(v.gap); u32(v.columnGap); u32(v.rowGap); u32(v.rows); u32(v.cols);
        u32(static_cast<uint32_t>(v.weights.size())); for(double w:v.weights) real(w);
        u32(static_cast<uint32_t>(v.children.size())); for(const auto &child:v.children) node(child);
    }
};
bool encodeNative(const Document &d,NativeWriter &w) {
    const unsigned char magic[]={'C','K','T','X','T','D','O','C'};
    w.data.insert(w.data.end(),magic,magic+8); w.u32(4);
    w.u32(static_cast<uint32_t>(d.paragraphs.size())); w.u32(static_cast<uint32_t>(d.tables.size())); w.u32(static_cast<uint32_t>(d.nodes.size()));
    for(const auto &p:d.paragraphs) w.paragraph(p);
    // Canonical ranks replace internal insertion counters, which may contain gaps after deletion.
    std::vector<std::pair<size_t,size_t>> ranks;
    for(size_t i=0;i<d.tables.size();i++) ranks.emplace_back(d.tables[i].order,i);
    for(size_t i=0;i<d.nodes.size();i++) ranks.emplace_back(d.nodes[i].order,d.tables.size()+i);
    std::sort(ranks.begin(),ranks.end());
    std::vector<size_t> order(ranks.size());
    for(size_t i=0;i<ranks.size();i++) order[ranks[i].second]=i;
    for(size_t i=0;i<d.tables.size();i++) {
        const auto &b=d.tables[i]; w.u32(static_cast<uint32_t>(b.after)); w.u32(static_cast<uint32_t>(order[i])); w.table(b.table);
    }
    for(size_t i=0;i<d.nodes.size();i++) {
        const auto &b=d.nodes[i]; w.u32(static_cast<uint32_t>(b.after)); w.u32(static_cast<uint32_t>(order[d.tables.size()+i])); w.node(b.node);
    }
    return w.data.size()<=nativeLimit;
}
}
CK_DLL_MFUN(text_doc_save_native) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!d||path.size()<6||path.substr(path.size()-6)!=".cktxt"||path.find('\0')!=std::string::npos) return;
        NativeWriter w; if(!encodeNative(*d,w)) return;
        FILE *f=mediaio::openNew(path.c_str()); if(!f) return;
        bool ok=std::fwrite(w.data.data(),1,w.data.size(),f)==w.data.size();
        if(std::fclose(f)!=0) ok=false;
        if(!ok) { std::remove(path.c_str()); return; }
        RETURN->v_int=1;
    } catch(...) {}
}
namespace {
struct NativeReader {
    const std::vector<unsigned char> &data;
    size_t pos=0;
    bool ok=true;
    bool typography=false;
    bool paragraphSettings=false;
    bool tableSettings=false;
    uint32_t u32() {
        if(!ok||data.size()-pos<4) { ok=false; return 0; }
        uint32_t v=0; for(int i=0;i<4;i++) v|=static_cast<uint32_t>(data[pos++])<<(8*i);
        return v;
    }
    uint32_t bounded(uint32_t lo,uint32_t hi) {
        auto v=u32(); if(v<lo||v>hi) { ok=false; return lo; } return v;
    }
    t_CKINT color(bool transparent) {
        auto v=u32(); if(transparent&&v==0xffffffffu) return -1;
        if(v>0xffffff) { ok=false; return 0; } return v;
    }
    double real(double lo,double hi) {
        if(!ok||data.size()-pos<8) { ok=false; return lo; }
        uint64_t bits=0; for(int i=0;i<8;i++) bits|=static_cast<uint64_t>(data[pos++])<<(8*i);
        double v; std::memcpy(&v,&bits,8);
        if(!std::isfinite(v)||v<lo||v>hi) { ok=false; return lo; } return v;
    }
    std::string str(size_t max) {
        auto n=u32();
        if(!ok||n>max||n>data.size()-pos) { ok=false; return {}; }
        std::string v(reinterpret_cast<const char *>(data.data()+pos),n); pos+=n;
        if(!validText(v,max)) ok=false;
        return v;
    }
    bool style(Style &v) {
        v.font=str(256); if(v.font.empty()) ok=false;
        v.size=real(1,512); v.weight=bounded(100,1000); v.italic=bounded(0,1); v.underline=bounded(0,1);
        v.strikethrough=bounded(0,1); v.script=bounded(0,2); v.rgb=color(false); v.background=color(true);
        v.spacing=real(-32,128); v.rise=real(-512,512); v.opacity=real(0,1);
        if(typography) {
            v.features=str(512); v.wordSpacing=real(-32,128);
            v.outlineWidth=real(0,32); v.outlineColor=color(false);
            v.shadowX=real(-128,128); v.shadowY=real(-128,128); v.shadowColor=color(true);
        }
        return ok;
    }
    bool paragraph(Paragraph &v,size_t &bytes,size_t &runs,bool allowRuns) {
        v.text=str(65536); if(!ok||v.text.size()>1048576-bytes) return false;
        bytes+=v.text.size(); v.baseBytes=bounded(0,static_cast<uint32_t>(v.text.size()));
        if(!ok||!validText(v.text.substr(0,v.baseBytes),65536)||!style(v.style)) return false;
        auto nr=bounded(0,allowRuns?1024:0);
        if(!ok||nr>16384-runs) return false;
        runs+=nr; size_t offset=v.baseBytes;
        for(uint32_t i=0;i<nr;i++) {
            Run run; run.text=str(65536);
            if(!ok||run.text.empty()||run.text.size()>v.text.size()-offset||v.text.compare(offset,run.text.size(),run.text)!=0||!style(run.style)) return false;
            offset+=run.text.size(); v.runs.push_back(std::move(run));
        }
        if(offset!=v.text.size()) return false;
        auto &f=v.layout;
        f.alignment=bounded(0,3); f.wrapMode=bounded(0,2); f.direction=bounded(0,2);
        f.lineSpacing=real(0,512); f.indent=real(-1024,1024);
        f.marginLeft=real(0,2048); f.marginRight=real(0,2048); f.marginTop=real(0,2048); f.marginBottom=real(0,2048);
        if(paragraphSettings) {
            f.tabCount=bounded(0,128);
            for(size_t i=0;i<f.tabCount;++i) {
                auto tab=static_cast<int>(bounded(1,4096));
                if(i&&tab<=f.tabs[i-1]) return false;
                f.tabs[i]=tab;
            }
            auto language=str(64);
            if(std::strspn(language.c_str(),"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-")!=language.size()) return false;
            std::memcpy(f.language.data(),language.c_str(),language.size()+1);
            f.initialScale=real(1,4);
        }
        auto &b=v.box;
        b.paddingLeft=real(0,512); b.paddingRight=real(0,512); b.paddingTop=real(0,512); b.paddingBottom=real(0,512);
        b.borderWidth=real(0,128); b.borderColor=color(false); b.backgroundColor=color(true); b.opacity=real(0,1);
        auto &l=v.list;
        l.marker=str(64); if(l.marker.find_first_of("\r\n\t")!=std::string::npos) ok=false; l.mode=bounded(0,3); l.number=bounded(1,999999); l.level=bounded(0,16);
        l.levelIndent=real(0,128); l.markerWidth=real(1,512);
        return ok&&!l.marker.empty();
    }
    bool table(Table &v,size_t &cells,size_t &bytes) {
        v.grid=bounded(0,1)!=0; v.rows=bounded(1,256); v.cols=bounded(1,32);
        v.columnGap=bounded(0,v.grid?512:0); v.rowGap=bounded(0,v.grid?512:0);
        size_t count=static_cast<size_t>(v.rows)*v.cols;
        if(!ok||count>1024||count>4096-cells) return false;
        cells+=count;
        for(int i=0;i<v.cols;i++) v.weights.push_back(real(0.01,100));
        size_t unused=0,previous=bytes;
        for(size_t i=0;i<count;i++) { Paragraph p; if(!paragraph(p,bytes,unused,tableSettings&&!v.grid)) return false; v.cells.push_back(std::move(p)); }
        if(tableSettings) {
            auto minimums=bounded(0,v.rows);
            if(minimums&&(v.grid||minimums!=static_cast<uint32_t>(v.rows))) return false;
            for(uint32_t i=0;i<minimums;++i) v.rowMinimums.push_back(bounded(0,4096));
            auto spans=bounded(0,v.grid?0:count);
            for(uint32_t i=0;i<spans;++i) {
                int row=bounded(0,v.rows-1),col=bounded(0,v.cols-1);
                int rows=bounded(1,v.rows-row),cols=bounded(1,v.cols-col);
                if(!ok||!addCellSpan(v,{row,col,rows,cols})) return false;
            }
        }
        v.bytes=bytes-previous; return ok;
    }
    bool node(Node &v,size_t &nodes,size_t &bytes,int depth) {
        if(depth>32||nodes>=4096) return false;
        ++nodes; v.kind=bounded(0,5);
        size_t unused=0;
        if(!paragraph(v.paragraph,bytes,unused,false)) return false;
        if(v.kind!=1&&!v.paragraph.text.empty()) return false;
        v.gap=real(0,(v.kind==0||v.kind==2||v.kind==5)?512:0);
        v.columnGap=bounded(0,v.kind==4?512:0); v.rowGap=bounded(0,v.kind==4?512:0);
        bool rect=v.kind==3||v.kind==4;
        v.rows=bounded(rect?1:0,rect?256:0); v.cols=bounded(rect?1:0,rect?32:0);
        auto nw=bounded(v.cols,v.cols);
        if(!ok||v.rows*v.cols>1024||(v.kind==5&&v.paragraph.list.mode==0)) return false;
        for(uint32_t i=0;i<nw;i++) v.weights.push_back(real(0.01,100));
        uint32_t expected=v.rows*v.cols;
        auto nc=bounded(rect?expected:0,rect?expected:(v.kind==1?0:4096));
        if(!ok||nc>4096-nodes) return false;
        for(uint32_t i=0;i<nc;i++) { Node child; if(!node(child,nodes,bytes,depth+1)) return false; v.children.push_back(std::move(child)); }
        return ok;
    }
};
bool decodeNative(const std::vector<unsigned char> &data,Document &d) {
    if(data.size()<24||data.size()>nativeLimit||std::memcmp(data.data(),"CKTXTDOC",8)!=0) return false;
    NativeReader rd{data}; rd.pos=8;
    auto version=rd.u32();
    if(version<1||version>4) return false;
    rd.typography=version>=2;
    rd.paragraphSettings=version>=3;
    rd.tableSettings=version>=4;
    auto np=rd.bounded(0,4096),nt=rd.bounded(0,256),nn=rd.bounded(0,256);
    if(!rd.ok) return false;
    for(uint32_t i=0;i<np;i++) { Paragraph p; if(!rd.paragraph(p,d.bytes,d.runs,true)) return false; d.paragraphs.push_back(std::move(p)); }
    std::vector<int> anchors(nt+nn,-1);
    auto header=[&](size_t &after,size_t &order,size_t index,size_t prevAfter,size_t prevOrder) {
        after=rd.bounded(0,np); order=rd.bounded(0,nt+nn-1);
        if(!rd.ok||anchors[order]!=-1||(index&&(after<prevAfter||order<=prevOrder))) return false;
        anchors[order]=static_cast<int>(after); return true;
    };
    size_t pa=0,po=0;
    for(uint32_t i=0;i<nt;i++) {
        TableBlock b; if(!header(b.after,b.order,i,pa,po)||!rd.table(b.table,d.tableCells,d.tableBytes)) return false;
        pa=b.after; po=b.order; d.tables.push_back(std::move(b));
    }
    pa=0; po=0; size_t nodes=0,bytes=0;
    for(uint32_t i=0;i<nn;i++) {
        NodeBlock b; if(!header(b.after,b.order,i,pa,po)||!rd.node(b.node,nodes,bytes,1)) return false;
        pa=b.after; po=b.order; d.nodes.push_back(std::move(b));
    }
    for(size_t i=0;i<anchors.size();i++) if(anchors[i]<0||(i&&anchors[i]<anchors[i-1])) return false;
    d.nextOrder=anchors.size(); return rd.ok&&rd.pos==data.size();
}
}
CK_DLL_MFUN(text_doc_load_native) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!d||path.size()<6||path.substr(path.size()-6)!=".cktxt"||path.find('\0')!=std::string::npos) return;
        std::unique_ptr<FILE,decltype(&std::fclose)> f(std::fopen(path.c_str(),"rb"),std::fclose);
        if(!f) return;
        std::vector<unsigned char> data; unsigned char chunk[16384];
        for(;;) {
            size_t n=std::fread(chunk,1,sizeof(chunk),f.get());
            if(n>nativeLimit-data.size()) return;
            data.insert(data.end(),chunk,chunk+n);
            if(n<sizeof(chunk)) { if(std::ferror(f.get())||!std::feof(f.get())) return; break; }
        }
        Document next;
        if(!decodeNative(data,next)) return;
        *d=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}

namespace {
constexpr size_t flowNativeLimit=2*1024*1024;
bool flowNativePath(const std::string &p) {
    return p.size()>=7&&p.substr(p.size()-7)==".ckflow"&&p.find('\0')==std::string::npos;
}
bool encodeFlow(const FrameFlow &flow,NativeWriter &w) {
    const unsigned char magic[]={'C','K','T','X','F','L','O','W'};
    w.data.insert(w.data.end(),magic,magic+8); w.u32(2);
    w.str(flow.source.text); w.u32(static_cast<uint32_t>(flow.source.baseBytes)); w.style(flow.source.style);
    w.u32(static_cast<uint32_t>(flow.source.runs.size()));
    for(const auto &run:flow.source.runs) { w.str(run.text); w.style(run.style); }
    w.u32(static_cast<uint32_t>(flow.frames.size()));
    for(const auto &f:flow.frames) {
        w.u32(f.x); w.u32(f.y); w.u32(f.width); w.u32(f.height); w.u32(f.page);
        const auto &b=f.box;
        w.real(b.paddingLeft); w.real(b.paddingRight); w.real(b.paddingTop); w.real(b.paddingBottom);
        w.real(b.borderWidth); w.u32(static_cast<uint32_t>(b.borderColor)); w.u32(static_cast<uint32_t>(b.backgroundColor)); w.real(b.opacity);
        w.real(f.baselineStep); w.real(f.baselineOrigin);
    }
    return w.data.size()<=flowNativeLimit;
}
bool decodeFlow(const std::vector<unsigned char> &data,FrameFlow &flow) {
    if(data.size()<12||data.size()>flowNativeLimit||std::memcmp(data.data(),"CKTXFLOW",8)!=0) return false;
    NativeReader rd{data}; rd.pos=8;
    auto version=rd.u32();
    if(version!=1&&version!=2) return false;
    rd.typography=version==2;
    auto &p=flow.source;
    p.text=rd.str(65536); p.baseBytes=rd.bounded(0,static_cast<uint32_t>(p.text.size()));
    if(!rd.ok||!validText(p.text.substr(0,p.baseBytes),65536)||!rd.style(p.style)) return false;
    auto nr=rd.bounded(0,1024); size_t offset=p.baseBytes;
    for(uint32_t i=0;rd.ok&&i<nr;++i) {
        Run run; run.text=rd.str(65536);
        if(!rd.ok||run.text.empty()||run.text.size()>p.text.size()-offset||p.text.compare(offset,run.text.size(),run.text)!=0||!rd.style(run.style)) return false;
        offset+=run.text.size(); p.runs.push_back(std::move(run));
    }
    if(!rd.ok||offset!=p.text.size()) return false;
    auto nf=rd.bounded(0,256);
    for(uint32_t i=0;rd.ok&&i<nf;++i) {
        FrameStyle f;
        f.x=rd.bounded(0,4095); f.y=rd.bounded(0,4095);
        f.width=rd.bounded(1,4096); f.height=rd.bounded(1,4096); f.page=rd.bounded(0,4095);
        auto &b=f.box;
        b.paddingLeft=rd.real(0,512); b.paddingRight=rd.real(0,512);
        b.paddingTop=rd.real(0,512); b.paddingBottom=rd.real(0,512);
        b.borderWidth=rd.real(0,128); b.borderColor=rd.color(false); b.backgroundColor=rd.color(true); b.opacity=rd.real(0,1);
        if(rd.typography) {
            f.baselineStep=rd.real(0,512);
            f.baselineOrigin=rd.real(-4096,4096);
            if(f.baselineStep>0&&f.baselineStep<1) return false;
        }
        flow.frames.push_back(std::move(f));
    }
    return rd.ok&&rd.pos==data.size();
}
}
CK_DLL_MFUN(text_flow_save_native) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!p||!flowNativePath(path)) return;
        NativeWriter w; if(!encodeFlow(*p,w)) return;
        FILE *f=mediaio::openNew(path.c_str()); if(!f) return;
        bool ok=std::fwrite(w.data.data(),1,w.data.size(),f)==w.data.size();
        if(std::fclose(f)!=0) ok=false;
        if(!ok) { std::remove(path.c_str()); return; }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_load_native) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!p||!flowNativePath(path)) return;
        std::unique_ptr<FILE,decltype(&std::fclose)> f(std::fopen(path.c_str(),"rb"),std::fclose);
        if(!f) return;
        std::vector<unsigned char> data; unsigned char chunk[16384];
        for(;;) {
            size_t n=std::fread(chunk,1,sizeof(chunk),f.get());
            if(n>flowNativeLimit-data.size()) return;
            data.insert(data.end(),chunk,chunk+n);
            if(n<sizeof(chunk)) { if(std::ferror(f.get())||!std::feof(f.get())) return; break; }
        }
        FrameFlow next;
        if(!decodeFlow(data,next)) return;
        *p=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}

namespace {
constexpr size_t txtLimit=8*1024*1024;
bool txtPath(const std::string &p) {
    return p.size()>=4&&p.substr(p.size()-4)==".txt"&&p.find('\0')==std::string::npos;
}
std::string plainParagraph(const Paragraph &p) {
    return p.list.mode?listLabel(p.list)+" "+p.text:p.text;
}
std::string plainNode(const Node &n) {
    if(n.kind==1) return plainParagraph(n.paragraph);
    std::string out;
    for(size_t i=0;i<n.children.size();++i) {
        if(i) out+=((n.kind==3||n.kind==4)&&i%static_cast<size_t>(n.cols)!=0)?"\t":"\n";
        if(n.kind==5) {
            auto marker=n.paragraph.list;
            if(marker.mode==2) marker.number+=static_cast<t_CKINT>(i);
            out+=listLabel(marker)+" ";
        }
        out+=plainNode(n.children[i]);
    }
    return out;
}
std::string plainTable(const Table &t) {
    std::string out;
    auto spans=tableCells(t);
    for(size_t i=0;i<t.cells.size();++i) {
        if(i) out+=i%static_cast<size_t>(t.cols)?"\t":"\n";
        if(spans[i].rows) out+=plainParagraph(t.cells[i]);
    }
    return out;
}
bool plainDocument(const Document &d,std::string &out) {
    bool first=true;
    auto add=[&](const std::string &s) {
        if(!first) out+='\n';
        first=false;
        if(out.size()>txtLimit||s.size()>txtLimit-out.size()) return false;
        out+=s; return true;
    };
    struct Entry { size_t after,order,index; bool node; };
    std::vector<Entry> entries;
    for(size_t i=0;i<d.tables.size();++i) entries.push_back({d.tables[i].after,d.tables[i].order,i,false});
    for(size_t i=0;i<d.nodes.size();++i) entries.push_back({d.nodes[i].after,d.nodes[i].order,i,true});
    std::sort(entries.begin(),entries.end(),[](const Entry &a,const Entry &b) {
        return a.after<b.after||(a.after==b.after&&a.order<b.order);
    });
    size_t k=0;
    for(size_t i=0;i<=d.paragraphs.size();++i) {
        while(k<entries.size()&&entries[k].after==i) {
            const auto &e=entries[k++];
            if(!add(e.node?plainNode(d.nodes[e.index].node):plainTable(d.tables[e.index].table))) return false;
        }
        if(i<d.paragraphs.size()&&!add(plainParagraph(d.paragraphs[i]))) return false;
    }
    return k==entries.size();
}
}
CK_DLL_MFUN(text_flow_load_txt) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        auto *style=styleState(GET_NEXT_OBJECT(ARGS),API);
        if(!p||!style||!txtPath(path)) return;
        std::unique_ptr<FILE,decltype(&std::fclose)> f(std::fopen(path.c_str(),"rb"),std::fclose);
        if(!f) return;
        // CRLF normalization can reduce the input to half its raw byte size.
        constexpr size_t limit=2*65536+3;
        std::string data; char chunk[16384];
        for(;;) {
            size_t n=std::fread(chunk,1,sizeof(chunk),f.get());
            if(n>limit-data.size()) return;
            data.append(chunk,n);
            if(n<sizeof(chunk)) { if(std::ferror(f.get())||!std::feof(f.get())) return; break; }
        }
        if(data.compare(0,3,"\xef\xbb\xbf")==0) data.erase(0,3);
        if(!validText(data,limit)) return;
        Paragraph next; next.style=*style;
        for(size_t i=0;i<data.size();++i) {
            if(data[i]=='\r') {
                next.text+='\n';
                if(i+1<data.size()&&data[i+1]=='\n') ++i;
            } else next.text+=data[i];
            if(next.text.size()>65536) return;
        }
        next.baseBytes=next.text.size();
        p->source=std::move(next); p->selectionAnchor=p->selectionFocus=0; p->planned=false; RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_save_txt) {
    RETURN->v_int=0;
    try {
        auto *p=flowState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!p||!txtPath(path)) return;
        // Export the complete source, including text not assigned to a frame.
        std::string out; const auto &s=p->source.text; out.reserve(s.size());
        for(size_t i=0;i<s.size();++i) {
            if(s[i]=='\r') { out+='\n'; if(i+1<s.size()&&s[i+1]=='\n') ++i; }
            else out+=s[i];
        }
        FILE *f=mediaio::openNew(path.c_str()); if(!f) return;
        bool ok=std::fwrite(out.data(),1,out.size(),f)==out.size();
        if(std::fclose(f)!=0) ok=false;
        if(!ok) { std::remove(path.c_str()); return; }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_plain_text) {
    std::string out;
    try {
        auto *d=docState(SELF,API);
        if(!d||!plainDocument(*d,out)) out.clear();
    } catch(...) { out.clear(); }
    RETURN->v_string=API->object->create_string(VM,out.c_str(),FALSE);
}
CK_DLL_MFUN(text_doc_save_txt) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!d||!txtPath(path)) return;
        std::string out; if(!plainDocument(*d,out)) return;
        // Canonical LF, including line endings embedded in paragraph text.
        std::string normalized; normalized.reserve(out.size());
        for(size_t i=0;i<out.size();++i) {
            if(out[i]=='\r') { normalized+='\n'; if(i+1<out.size()&&out[i+1]=='\n') ++i; }
            else normalized+=out[i];
        }
        FILE *f=mediaio::openNew(path.c_str()); if(!f) return;
        bool ok=std::fwrite(normalized.data(),1,normalized.size(),f)==normalized.size();
        if(std::fclose(f)!=0) ok=false;
        if(!ok) { std::remove(path.c_str()); return; }
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_load_txt) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto path=GET_NEXT_STRING_SAFE(ARGS);
        if(!d||!txtPath(path)) return;
        std::unique_ptr<FILE,decltype(&std::fclose)> f(std::fopen(path.c_str(),"rb"),std::fclose);
        if(!f) return;
        std::string data; char chunk[16384];
        for(;;) {
            size_t n=std::fread(chunk,1,sizeof(chunk),f.get());
            if(n>txtLimit-data.size()) return;
            data.append(chunk,n);
            if(n<sizeof(chunk)) { if(std::ferror(f.get())||!std::feof(f.get())) return; break; }
        }
        if(data.compare(0,3,"\xef\xbb\xbf")==0) data.erase(0,3);
        if(!validText(data,txtLimit)) return;
        Document next;
        auto add=[&](size_t start,size_t end) {
            size_t n=end-start;
            if(n>65536||next.paragraphs.size()>=4096||n>1048576-next.bytes) return false;
            Paragraph p; p.text=data.substr(start,n); p.baseBytes=n;
            next.paragraphs.push_back(std::move(p)); next.bytes+=n; return true;
        };
        if(!data.empty()) {
            size_t start=0;
            for(size_t i=0;i<data.size();++i) {
                if(data[i]=='\r'||data[i]=='\n') {
                    if(!add(start,i)) return;
                    if(data[i]=='\r'&&i+1<data.size()&&data[i+1]=='\n') ++i;
                    start=i+1;
                }
            }
            if(!add(start,data.size())) return;
        }
        *d=std::move(next); RETURN->v_int=1;
    } catch(...) {}
}


// Hit testing uses the same remaining-source layout and clipping as rendering.
CK_DLL_MFUN(text_flow_hit_test) {
    RETURN->v_int=-1;
    try {
        auto *p=flowState(SELF,API);
        auto i=GET_NEXT_INT(ARGS);
        double x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
        if(!p||!p->planned||i<0||static_cast<uint64_t>(i)>=p->slices.size()||!std::isfinite(x)||!std::isfinite(y)) return;
        const auto &f=p->frames[i]; const auto &s=p->slices[i]; const auto &b=f.box;
        double tx=b.paddingLeft+b.borderWidth,ty=b.paddingTop+b.borderWidth;
        int w=static_cast<int>(std::floor(f.width-tx-b.paddingRight-b.borderWidth));
        double h=s.bottom/static_cast<double>(PANGO_SCALE);
        if(s.start==s.end||x<tx||x>=tx+w) return;
        SurfacePtr surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,1,1),cairo_surface_destroy);
        if(cairo_surface_status(surface.get())!=CAIRO_STATUS_SUCCESS) return;
        std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
        if(cairo_status(cr.get())!=CAIRO_STATUS_SUCCESS) return;
        auto rest=flowRemainder(p->source,s.start);
        auto layout=makeLayout(cr.get(),rest,w);
        if(!layout) return;
        ty+=applyFrameBaseline(layout.get(),f,f.y+ty);
        if(y<ty||y>=ty+h) return;
        int index=0,trailing=0;
        pango_layout_xy_to_index(layout.get(),static_cast<int>((x-tx)*PANGO_SCALE),static_cast<int>((y-ty)*PANGO_SCALE),&index,&trailing);
        if(index<0||static_cast<size_t>(index)>rest.text.size()||trailing<0) return;
        const char *begin=rest.text.c_str(),*pos=begin+index,*end=begin+rest.text.size();
        while(trailing--&&pos<end) pos=g_utf8_next_char(pos);
        size_t offset=s.start+static_cast<size_t>(pos-begin);
        RETURN->v_int=static_cast<t_CKINT>(std::min(offset,s.end));
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_layout) {
    RETURN->v_int=0;
    try { auto *p=flowState(SELF,API); if(p) { p->planned=false; RETURN->v_int=planFrameFlow(*p); } } catch(...) {}
}

namespace {
constexpr size_t captureLimit=1048576;
struct TextCaptureState {
    std::string text;
    size_t cursor=0;
};
t_CKUINT textCaptureOffset=0;
TextCaptureState *textCapture(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<TextCaptureState *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,textCaptureOffset)));
}
bool captureBoundary(const std::string &s,t_CKINT i) {
    return i>=0&&static_cast<uint64_t>(i)<=s.size()&&
        (static_cast<size_t>(i)==s.size()||(static_cast<unsigned char>(s[i])&0xc0)!=0x80);
}
bool captureInsert(TextCaptureState *p,const std::string &s) {
    if(!p||!validText(s,captureLimit-p->text.size())) return false;
    p->text.insert(p->cursor,s);
    p->cursor+=s.size(); return true;
}
}
CK_DLL_CTOR(text_capture_ctor) {
    OBJ_MEMBER_UINT(SELF,textCaptureOffset)=reinterpret_cast<uintptr_t>(new(std::nothrow) TextCaptureState);
}
CK_DLL_DTOR(text_capture_dtor) {
    delete textCapture(SELF,API); OBJ_MEMBER_UINT(SELF,textCaptureOffset)=0;
}
CK_DLL_MFUN(text_capture_insert) {
    RETURN->v_int=0;
    try { auto *p=textCapture(SELF,API); auto s=GET_NEXT_STRING_SAFE(ARGS);
        RETURN->v_int=captureInsert(p,s);
    } catch(...) {}
}
CK_DLL_MFUN(text_capture_codepoint) {
    RETURN->v_int=0;
    try {
        auto *p=textCapture(SELF,API); auto cp=GET_NEXT_INT(ARGS);
        if(cp<=0||cp>0x10ffff||(cp>=0xd800&&cp<=0xdfff)) return;
        char bytes[6];
        int n=g_unichar_to_utf8(static_cast<gunichar>(cp),bytes);
        RETURN->v_int=captureInsert(p,std::string(bytes,n));
    } catch(...) {}
}
CK_DLL_MFUN(text_capture_newline) {
    RETURN->v_int=0;
    try { RETURN->v_int=captureInsert(textCapture(SELF,API),"\n"); } catch(...) {}
}
CK_DLL_MFUN(text_capture_backspace) {
    RETURN->v_int=0;
    auto *p=textCapture(SELF,API);
    if(!p||!p->cursor) return;
    size_t start=p->cursor-1;
    while(start&&(static_cast<unsigned char>(p->text[start])&0xc0)==0x80) --start;
    p->text.erase(start,p->cursor-start); p->cursor=start; RETURN->v_int=1;
}
CK_DLL_MFUN(text_capture_delete) {
    RETURN->v_int=0;
    auto *p=textCapture(SELF,API);
    if(!p||p->cursor>=p->text.size()) return;
    size_t end=p->cursor+1;
    while(end<p->text.size()&&(static_cast<unsigned char>(p->text[end])&0xc0)==0x80) ++end;
    p->text.erase(p->cursor,end-p->cursor); RETURN->v_int=1;
}
CK_DLL_MFUN(text_capture_seek) {
    RETURN->v_int=0;
    auto *p=textCapture(SELF,API); auto i=GET_NEXT_INT(ARGS);
    if(p&&captureBoundary(p->text,i)) { p->cursor=static_cast<size_t>(i); RETURN->v_int=1; }
}
CK_DLL_MFUN(text_capture_cursor) {
    auto *p=textCapture(SELF,API); RETURN->v_int=p?static_cast<t_CKINT>(p->cursor):-1;
}
CK_DLL_MFUN(text_capture_bytes) {
    auto *p=textCapture(SELF,API); RETURN->v_int=p?static_cast<t_CKINT>(p->text.size()):0;
}
CK_DLL_MFUN(text_capture_characters) {
    auto *p=textCapture(SELF,API); RETURN->v_int=p?g_utf8_strlen(p->text.data(),p->text.size()):0;
}
CK_DLL_MFUN(text_capture_lines) {
    auto *p=textCapture(SELF,API);
    RETURN->v_int=p?1+std::count(p->text.begin(),p->text.end(),'\n'):0;
}
CK_DLL_MFUN(text_capture_text) {
    auto *p=textCapture(SELF,API);
    RETURN->v_string=API->object->create_string(VM,p?p->text.c_str():"",FALSE);
}
CK_DLL_MFUN(text_capture_clear) {
    if(auto *p=textCapture(SELF,API)) { p->text.clear(); p->cursor=0; }
}

CK_DLL_MFUN(text_capture_input_key) {
    RETURN->v_int=0;
    try {
        auto *p=textCapture(SELF,API); auto key=GET_NEXT_INT(ARGS);
        if(!p) return;
        // Portable ASCII terminal key adapter; Unicode text arrives via insert().
        if(key==8||key==127) {
            if(!p->cursor) return;
            size_t start=p->cursor-1;
            while(start&&(static_cast<unsigned char>(p->text[start])&0xc0)==0x80) --start;
            p->text.erase(start,p->cursor-start); p->cursor=start; RETURN->v_int=1;
        } else if(key==13||key==10) RETURN->v_int=captureInsert(p,"\n");
        else if(key==9||(key>=32&&key<=126)) RETURN->v_int=captureInsert(p,std::string(1,static_cast<char>(key)));
    } catch(...) {}
}
CK_DLL_MFUN(text_flow_import_capture) {
    RETURN->v_int=0;
    try {
        auto *f=flowState(SELF,API); auto *obj=GET_NEXT_OBJECT(ARGS);
        auto *s=styleState(GET_NEXT_OBJECT(ARGS),API);
        auto *p=obj?textCapture(obj,API):nullptr;
        if(!f||!p||!s||!validText(p->text,65536)) return;
        Paragraph next; next.text=p->text; next.baseBytes=next.text.size(); next.style=*s;
        f->source=std::move(next); f->selectionAnchor=f->selectionFocus=p->cursor; f->planned=false;
        RETURN->v_int=1;
    } catch(...) {}
}
CK_DLL_MFUN(text_doc_import_capture) {
    RETURN->v_int=0;
    try {
        auto *d=docState(SELF,API); auto *obj=GET_NEXT_OBJECT(ARGS);
        auto *s=styleState(GET_NEXT_OBJECT(ARGS),API);
        auto *p=obj?textCapture(obj,API):nullptr;
        if(!d||!p||!s) return;
        std::vector<Paragraph> next;
        size_t total=0,start=0;
        auto add=[&](size_t end) {
            size_t n=end-start;
            if(n>65536||d->paragraphs.size()+next.size()>=4096||
               n>1048576-d->bytes-total) return false;
            Paragraph para; para.text=p->text.substr(start,n); para.baseBytes=n; para.style=*s;
            next.push_back(std::move(para)); total+=n; return true;
        };
        for(size_t i=0;i<p->text.size();++i) {
            if(p->text[i]=='\r'||p->text[i]=='\n') {
                if(!add(i)) return;
                if(p->text[i]=='\r'&&i+1<p->text.size()&&p->text[i+1]=='\n') ++i;
                start=i+1;
            }
        }
        if(!add(p->text.size())) return;
        // Reserve before committing; move-only transfer of staged paragraphs.
        d->paragraphs.reserve(d->paragraphs.size()+next.size());
        for(auto &para:next) d->paragraphs.push_back(std::move(para));
        d->bytes+=total; RETURN->v_int=1;
    } catch(...) {}
}

namespace {
std::vector<std::string> availableFontFamilies(){
    std::vector<std::string> names;
    auto *map=pango_cairo_font_map_get_default();
    if(!map)return names;
    PangoFontFamily **families=nullptr;int count=0;
    pango_font_map_list_families(map,&families,&count);
    std::unique_ptr<PangoFontFamily*,decltype(&g_free)> guard(families,&g_free);
    for(int i=0;i<count;i++){
        auto *name=pango_font_family_get_name(families[i]);
        if(name&&*name)names.emplace_back(name);
    }
    std::sort(names.begin(),names.end());
    names.erase(std::unique(names.begin(),names.end()),names.end());
    return names;
}
}
CK_DLL_SFUN(text_font_count){
    RETURN->v_int=-1;
    try{RETURN->v_int=static_cast<t_CKINT>(availableFontFamilies().size());}catch(...){}
}
CK_DLL_SFUN(text_font_family){
    std::string result;
    try{
        auto i=GET_NEXT_INT(ARGS);
        auto names=availableFontFamilies();
        if(i>=0&&static_cast<size_t>(i)<names.size())result=names[i];
    }catch(...){}
    RETURN->v_string=API->object->create_string(VM,result.c_str(),FALSE);
}
CK_DLL_SFUN(text_font_load) {
    auto *path=GET_NEXT_STRING(ARGS);
    RETURN->v_int=0;
#if PANGO_VERSION_CHECK(1,56,0)
    if(path) RETURN->v_int=pango_font_map_add_font_file(
        pango_cairo_font_map_get_default(),API->object->str(path),nullptr);
#endif
}
CK_DLL_SFUN(text_font_face) {
    auto *family=GET_NEXT_STRING(ARGS);
    auto index=GET_NEXT_INT(ARGS);
    const char *name="";
    if(family&&index>=0) {
        PangoFontFamily **families=nullptr;
        int count=0;
        pango_font_map_list_families(pango_cairo_font_map_get_default(),&families,&count);
        for(int i=0;i<count;++i) {
            if(g_strcmp0(pango_font_family_get_name(families[i]),API->object->str(family))!=0) continue;
            PangoFontFace **faces=nullptr;
            int faceCount=0;
            pango_font_family_list_faces(families[i],&faces,&faceCount);
            if(index<faceCount) name=pango_font_face_get_face_name(faces[index]);
            g_free(faces);
            break;
        }
        g_free(families);
    }
    RETURN->v_string=API->object->create_string(VM,name,FALSE);
}
CK_DLL_MFUN(text_style_features) {
    auto *style=styleState(SELF,API);
    auto *value=GET_NEXT_STRING(ARGS);
    RETURN->v_int=0;
    if(!style||!value) return;
    const char *features=API->object->str(value);
    if(!g_utf8_validate(features,-1,nullptr)||std::strlen(features)>512) return;
    try { style->features=features; RETURN->v_int=1; } catch(...) {}
}
CK_DLL_MFUN(text_style_word_spacing) {
    auto *style=styleState(SELF,API);
    auto value=GET_NEXT_FLOAT(ARGS);
    RETURN->v_int=0;
    if(style&&value>=-32&&value<=128) { style->wordSpacing=value; RETURN->v_int=1; }
}
CK_DLL_MFUN(text_style_outline) {
    auto *style=styleState(SELF,API);
    auto width=GET_NEXT_FLOAT(ARGS);
    auto color=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!style||!(width>=0&&width<=32)||color<0||color>0xffffff) return;
    style->outlineWidth=width; style->outlineColor=color; RETURN->v_int=1;
}
CK_DLL_MFUN(text_style_shadow) {
    auto *style=styleState(SELF,API);
    auto x=GET_NEXT_FLOAT(ARGS),y=GET_NEXT_FLOAT(ARGS);
    auto color=GET_NEXT_INT(ARGS);
    RETURN->v_int=0;
    if(!style||!(x>=-128&&x<=128&&y>=-128&&y<=128)||color< -1||color>0xffffff) return;
    style->shadowX=x; style->shadowY=y; style->shadowColor=color; RETURN->v_int=1;
}
CK_DLL_MFUN(text_style_metrics) {
    auto *style=styleState(SELF,API);
    auto *value=GET_NEXT_STRING(ARGS);
    RETURN->v_vec4={-1,-1,-1,-1};
    if(!style||!value) return;
    try {
        Paragraph paragraph;
        paragraph.style=*style;
        paragraph.text=API->object->str(value);
        if(paragraph.text.size()>65536||!g_utf8_validate(paragraph.text.c_str(),-1,nullptr)) return;
        paragraph.baseBytes=paragraph.text.size();
        SurfacePtr surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,1,1),cairo_surface_destroy);
        std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
        auto layout=makeLayout(cr.get(),paragraph,4096);
        if(!layout) return;
        pango_layout_set_width(layout.get(),-1);
        int width=0,height=0;
        pango_layout_get_size(layout.get(),&width,&height);
        double baseline=pango_layout_get_baseline(layout.get())/double(PANGO_SCALE);
        auto *metrics=pango_context_get_metrics(pango_layout_get_context(layout.get()),
            pango_layout_get_font_description(layout.get()),nullptr);
        double descent=pango_font_metrics_get_descent(metrics)/double(PANGO_SCALE);
        pango_font_metrics_unref(metrics);
        RETURN->v_vec4={width/double(PANGO_SCALE),height/double(PANGO_SCALE),baseline,descent};
    } catch(...) {}
}
CK_DLL_MFUN(text_style_font_metrics) {
    auto *style=styleState(SELF,API);
    RETURN->v_vec2={-1,-1};
    if(!style) return;
    try {
        Paragraph paragraph;
        paragraph.style=*style;
        SurfacePtr surface(cairo_image_surface_create(CAIRO_FORMAT_ARGB32,1,1),cairo_surface_destroy);
        std::unique_ptr<cairo_t,decltype(&cairo_destroy)> cr(cairo_create(surface.get()),cairo_destroy);
        auto layout=makeLayout(cr.get(),paragraph,4096);
        if(!layout) return;
        auto *metrics=pango_context_get_metrics(pango_layout_get_context(layout.get()),
            pango_layout_get_font_description(layout.get()),nullptr);
        RETURN->v_vec2={pango_font_metrics_get_ascent(metrics)/double(PANGO_SCALE),
            pango_font_metrics_get_descent(metrics)/double(PANGO_SCALE)};
        pango_font_metrics_unref(metrics);
    } catch(...) {}
}
#include "TextFolio.inc"

CK_DLL_SFUN(text_named_color) {
    RETURN->v_int=-1;
    try {
        auto name=GET_NEXT_STRING_SAFE(ARGS);
        if(name.empty()||name.size()>64||std::strspn(name.c_str(),
           "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")!=name.size()) return;
        for(auto &c:name) c=g_ascii_tolower(c);
        if(name=="rebeccapurple") { RETURN->v_int=0x663399; return; }
        PangoColor color{};
        if(pango_color_parse(&color,name.c_str()))
            RETURN->v_int=(static_cast<t_CKINT>(color.red>>8)<<16)|
                          (static_cast<t_CKINT>(color.green>>8)<<8)|(color.blue>>8);
    } catch(...) {}
}

CK_DLL_QUERY(TextIO) {
    QUERY->setname(QUERY,"TextIO");
    QUERY->begin_class(QUERY,"TextColor","Object");
    QUERY->add_sfun(QUERY,text_named_color,"int","named");
    QUERY->add_arg(QUERY,"string","name");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextIO","Object");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextCapture","Object");
    textCaptureOffset=QUERY->add_mvar(QUERY,"int","@textCaptureNative",FALSE);
    if(textCaptureOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_capture_ctor);
    QUERY->add_dtor(QUERY,text_capture_dtor);
    QUERY->add_mfun(QUERY,text_capture_insert,"int","insert");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_mfun(QUERY,text_capture_codepoint,"int","insertCodepoint");
    QUERY->add_arg(QUERY,"int","codepoint");
    QUERY->add_mfun(QUERY,text_capture_newline,"int","newline");
    QUERY->add_mfun(QUERY,text_capture_backspace,"int","backspace");
    QUERY->add_mfun(QUERY,text_capture_delete,"int","deleteForward");
    QUERY->add_mfun(QUERY,text_capture_seek,"int","seek");
    QUERY->add_arg(QUERY,"int","byteOffset");
    QUERY->add_mfun(QUERY,text_capture_cursor,"int","cursor");
    QUERY->add_mfun(QUERY,text_capture_bytes,"int","bytes");
    QUERY->add_mfun(QUERY,text_capture_characters,"int","characters");
    QUERY->add_mfun(QUERY,text_capture_lines,"int","lines");
    QUERY->add_mfun(QUERY,text_capture_text,"string","text");
    QUERY->add_mfun(QUERY,text_capture_input_key,"int","inputKey");
    QUERY->add_arg(QUERY,"int","key");
    QUERY->add_mfun(QUERY,text_capture_clear,"void","clear");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"MediaFonts","Object");
    QUERY->add_sfun(QUERY,text_font_load,"int","loadFile");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_sfun(QUERY,text_font_face,"string","faceAt");
    QUERY->add_arg(QUERY,"string","family");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_sfun(QUERY,text_font_count,"int","familyCount");
    QUERY->add_sfun(QUERY,text_font_family,"string","familyAt");
    QUERY->add_arg(QUERY,"int","familyIndex");
    if(!QUERY->end_class(QUERY))return FALSE;
    QUERY->begin_class(QUERY,"TextStyle","Object");
    styleOffset=QUERY->add_mvar(QUERY,"int","@textStyleNative",FALSE);
    if(styleOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_style_ctor); QUERY->add_dtor(QUERY,text_style_dtor);
    QUERY->add_mfun(QUERY,text_style_features,"int","openTypeFeatures");
    QUERY->add_arg(QUERY,"string","features");
    QUERY->add_mfun(QUERY,text_style_word_spacing,"int","wordSpacing");
    QUERY->add_arg(QUERY,"float","pixels");
    QUERY->add_mfun(QUERY,text_style_outline,"int","outline");
    QUERY->add_arg(QUERY,"float","width");
    QUERY->add_arg(QUERY,"int","color");
    QUERY->add_mfun(QUERY,text_style_shadow,"int","shadow");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_arg(QUERY,"int","color");
    QUERY->add_mfun(QUERY,text_style_font_metrics,"vec2","fontMetrics");
    QUERY->add_mfun(QUERY,text_style_metrics,"vec4","metrics");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_mfun(QUERY,text_style_font_get,"string","font");
    QUERY->add_mfun(QUERY,text_style_font_set,"string","font");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_mfun(QUERY,text_style_size_get,"float","fontSize");
    QUERY->add_mfun(QUERY,text_style_size_set,"float","fontSize");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_style_bold_get,"int","bold");
    QUERY->add_mfun(QUERY,text_style_bold_set,"int","bold");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_style_italic_get,"int","italic");
    QUERY->add_mfun(QUERY,text_style_italic_set,"int","italic");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_style_underline_get,"int","underline");
    QUERY->add_mfun(QUERY,text_style_underline_set,"int","underline");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_style_color_get,"int","color");
    QUERY->add_mfun(QUERY,text_style_color_set,"int","color");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_style_weight_get,"int","weight");
    QUERY->add_mfun(QUERY,text_style_weight_set,"int","weight");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_style_strikethrough_get,"int","strikethrough");
    QUERY->add_mfun(QUERY,text_style_strikethrough_set,"int","strikethrough");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_style_backgroundColor_get,"int","backgroundColor");
    QUERY->add_mfun(QUERY,text_style_backgroundColor_set,"int","backgroundColor");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_style_letterSpacing_get,"float","letterSpacing");
    QUERY->add_mfun(QUERY,text_style_letterSpacing_set,"float","letterSpacing");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_style_baselineShift_get,"float","baselineShift");
    QUERY->add_mfun(QUERY,text_style_baselineShift_set,"float","baselineShift");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_style_script_get,"int","script");
    QUERY->add_mfun(QUERY,text_style_script_set,"int","script");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_style_opacity_get,"float","opacity");
    QUERY->add_mfun(QUERY,text_style_opacity_set,"float","opacity");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_style_inherit,"int","inherit");
    QUERY->add_arg(QUERY,"TextStyle","source");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextRun","Object");
    runOffset=QUERY->add_mvar(QUERY,"int","@textRunNative",FALSE);
    if(runOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_run_ctor); QUERY->add_dtor(QUERY,text_run_dtor);
    QUERY->add_mfun(QUERY,text_run_set,"int","set");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_run_text,"string","text");
    QUERY->add_mfun(QUERY,text_run_replace,"int","setText");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_mfun(QUERY,text_run_style,"int","setStyle");
    QUERY->add_arg(QUERY,"TextStyle","style");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextParagraphStyle","Object");
    paragraphStyleOffset=QUERY->add_mvar(QUERY,"int","@textParagraphStyleNative",FALSE);
    if(paragraphStyleOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_paragraph_style_ctor); QUERY->add_dtor(QUERY,text_paragraph_style_dtor);
    QUERY->add_mfun(QUERY,text_paragraph_alignment_get,"int","alignment");
    QUERY->add_mfun(QUERY,text_paragraph_alignment_set,"int","alignment");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_paragraph_wrapMode_get,"int","wrapMode");
    QUERY->add_mfun(QUERY,text_paragraph_wrapMode_set,"int","wrapMode");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_paragraph_direction_get,"int","direction");
    QUERY->add_mfun(QUERY,text_paragraph_direction_set,"int","direction");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_paragraph_lineSpacing_get,"float","lineSpacing");
    QUERY->add_mfun(QUERY,text_paragraph_lineSpacing_set,"float","lineSpacing");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_paragraph_indent_get,"float","indent");
    QUERY->add_mfun(QUERY,text_paragraph_indent_set,"float","indent");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_paragraph_marginLeft_get,"float","marginLeft");
    QUERY->add_mfun(QUERY,text_paragraph_marginLeft_set,"float","marginLeft");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_paragraph_marginRight_get,"float","marginRight");
    QUERY->add_mfun(QUERY,text_paragraph_marginRight_set,"float","marginRight");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_paragraph_marginTop_get,"float","marginTop");
    QUERY->add_mfun(QUERY,text_paragraph_marginTop_set,"float","marginTop");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_paragraph_marginBottom_get,"float","marginBottom");
    QUERY->add_mfun(QUERY,text_paragraph_marginBottom_set,"float","marginBottom");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_paragraph_tabs,"int","tabStops");
    QUERY->add_arg(QUERY,"int[]","positions");
    QUERY->add_mfun(QUERY,text_paragraph_language,"int","language");
    QUERY->add_arg(QUERY,"string","tag");
    QUERY->add_mfun(QUERY,text_paragraph_initial_scale,"int","initialScale");
    QUERY->add_arg(QUERY,"float","scale");
    QUERY->add_mfun(QUERY,text_paragraph_style_inherit,"int","inherit");
    QUERY->add_arg(QUERY,"TextParagraphStyle","source");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextContainer","Object");
    containerOffset=QUERY->add_mvar(QUERY,"int","@textContainerNative",FALSE);
    if(containerOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_container_ctor); QUERY->add_dtor(QUERY,text_container_dtor);
    QUERY->add_mfun(QUERY,text_container_paddingLeft_get,"float","paddingLeft");
    QUERY->add_mfun(QUERY,text_container_paddingLeft_set,"float","paddingLeft");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_container_paddingRight_get,"float","paddingRight");
    QUERY->add_mfun(QUERY,text_container_paddingRight_set,"float","paddingRight");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_container_paddingTop_get,"float","paddingTop");
    QUERY->add_mfun(QUERY,text_container_paddingTop_set,"float","paddingTop");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_container_paddingBottom_get,"float","paddingBottom");
    QUERY->add_mfun(QUERY,text_container_paddingBottom_set,"float","paddingBottom");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_container_borderWidth_get,"float","borderWidth");
    QUERY->add_mfun(QUERY,text_container_borderWidth_set,"float","borderWidth");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_container_borderColor_get,"int","borderColor");
    QUERY->add_mfun(QUERY,text_container_borderColor_set,"int","borderColor");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_container_backgroundColor_get,"int","backgroundColor");
    QUERY->add_mfun(QUERY,text_container_backgroundColor_set,"int","backgroundColor");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_container_opacity_get,"float","opacity");
    QUERY->add_mfun(QUERY,text_container_opacity_set,"float","opacity");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_container_inherit,"int","inherit");
    QUERY->add_arg(QUERY,"TextContainer","source");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextList","Object");
    listOffset=QUERY->add_mvar(QUERY,"int","@textListNative",FALSE);
    if(listOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_list_ctor); QUERY->add_dtor(QUERY,text_list_dtor);
    QUERY->add_mfun(QUERY,text_list_marker_get,"string","marker");
    QUERY->add_mfun(QUERY,text_list_marker_set,"string","marker");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_mfun(QUERY,text_list_mode_get,"int","mode");
    QUERY->add_mfun(QUERY,text_list_mode_set,"int","mode");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_list_number_get,"int","number");
    QUERY->add_mfun(QUERY,text_list_number_set,"int","number");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_list_level_get,"int","level");
    QUERY->add_mfun(QUERY,text_list_level_set,"int","level");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_list_levelIndent_get,"float","levelIndent");
    QUERY->add_mfun(QUERY,text_list_levelIndent_set,"float","levelIndent");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_list_markerWidth_get,"float","markerWidth");
    QUERY->add_mfun(QUERY,text_list_markerWidth_set,"float","markerWidth");
    QUERY->add_arg(QUERY,"float","value");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextTable","Object");
    tableOffset=QUERY->add_mvar(QUERY,"int","@textTableNative",FALSE);
    if(tableOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_table_ctor); QUERY->add_dtor(QUERY,text_table_dtor);
    QUERY->add_mfun(QUERY,text_table_create,"int","create");
    QUERY->add_arg(QUERY,"int","rows");
    QUERY->add_arg(QUERY,"int","columns");
    QUERY->add_mfun(QUERY,text_table_rows,"int","rows");
    QUERY->add_mfun(QUERY,text_table_cols,"int","columns");
    QUERY->add_mfun(QUERY,text_table_edit_axis,"int","editAxis");
    QUERY->add_arg(QUERY,"int","axis");
    QUERY->add_arg(QUERY,"int","position");
    QUERY->add_arg(QUERY,"int","insert");
    QUERY->add_mfun(QUERY,text_table_row_minimum,"int","setRowMinimum");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","pixels");
    QUERY->add_mfun(QUERY,text_table_merge,"int","mergeCells");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"int","rows");
    QUERY->add_arg(QUERY,"int","columns");
    QUERY->add_mfun(QUERY,text_table_split,"int","splitCell");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_mfun(QUERY,text_table_copy,"int","copyFrom");
    QUERY->add_arg(QUERY,"TextTable","source");
    QUERY->add_mfun(QUERY,text_table_set_cell,"int","setCell");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_table_cell_text,"string","cellText");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_mfun(QUERY,text_table_layout,"int","setCellLayout");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"TextParagraphStyle","style");
    QUERY->add_mfun(QUERY,text_table_box,"int","setCellContainer");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"TextContainer","container");
    QUERY->add_mfun(QUERY,text_table_weight_get,"float","columnWeight");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_mfun(QUERY,text_table_weight_set,"float","columnWeight");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"float","value");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextGrid","Object");
    gridOffset=QUERY->add_mvar(QUERY,"int","@textGridNative",FALSE);
    if(gridOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_grid_ctor); QUERY->add_dtor(QUERY,text_grid_dtor);
    QUERY->add_mfun(QUERY,text_grid_create,"int","create");
    QUERY->add_arg(QUERY,"int","rows");
    QUERY->add_arg(QUERY,"int","columns");
    QUERY->add_mfun(QUERY,text_grid_rows,"int","rows");
    QUERY->add_mfun(QUERY,text_grid_cols,"int","columns");
    QUERY->add_mfun(QUERY,text_grid_set_cell,"int","setPanel");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_grid_cell_text,"string","panelText");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_mfun(QUERY,text_grid_layout,"int","setPanelLayout");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"TextParagraphStyle","style");
    QUERY->add_mfun(QUERY,text_grid_box,"int","setPanelContainer");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"TextContainer","container");
    QUERY->add_mfun(QUERY,text_grid_weight_get,"float","columnWeight");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_mfun(QUERY,text_grid_weight_set,"float","columnWeight");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_grid_columnGap_get,"int","columnGap");
    QUERY->add_mfun(QUERY,text_grid_columnGap_set,"int","columnGap");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_grid_rowGap_get,"int","rowGap");
    QUERY->add_mfun(QUERY,text_grid_rowGap_set,"int","rowGap");
    QUERY->add_arg(QUERY,"int","value");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextFrame","Object");
    frameOffset=QUERY->add_mvar(QUERY,"int","@textFrameNative",FALSE);
    if(frameOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_frame_ctor); QUERY->add_dtor(QUERY,text_frame_dtor);
    QUERY->add_mfun(QUERY,text_frame_baseline_grid,"int","baselineGrid");
    QUERY->add_arg(QUERY,"float","step");
    QUERY->add_arg(QUERY,"float","origin");
    QUERY->add_mfun(QUERY,text_frame_x_get,"int","x");
    QUERY->add_mfun(QUERY,text_frame_x_set,"int","x");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_frame_y_get,"int","y");
    QUERY->add_mfun(QUERY,text_frame_y_set,"int","y");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_frame_width_get,"int","width");
    QUERY->add_mfun(QUERY,text_frame_width_set,"int","width");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_frame_height_get,"int","height");
    QUERY->add_mfun(QUERY,text_frame_height_set,"int","height");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_frame_page_get,"int","page");
    QUERY->add_mfun(QUERY,text_frame_page_set,"int","page");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_frame_geometry,"int","setGeometry");
    QUERY->add_arg(QUERY,"int","x");
    QUERY->add_arg(QUERY,"int","y");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,text_frame_set_container,"int","setContainer");
    QUERY->add_arg(QUERY,"TextContainer","container");
    QUERY->add_mfun(QUERY,text_frame_get_container,"int","getContainer");
    QUERY->add_arg(QUERY,"TextContainer","destination");
    QUERY->add_mfun(QUERY,text_frame_content_size,"int","contentSize");
    QUERY->add_arg(QUERY,"int[]","dimensions");
    QUERY->add_mfun(QUERY,text_frame_reset,"void","reset");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextFlow","Object");
    flowOffset=QUERY->add_mvar(QUERY,"int","@textFlowNative",FALSE);
    if(flowOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_flow_ctor); QUERY->add_dtor(QUERY,text_flow_dtor);
    QUERY->add_mfun(QUERY,text_flow_import_capture,"int","importCapture");
    QUERY->add_arg(QUERY,"TextCapture","capture");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_flow_set_text,"int","setText");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_flow_append_run,"int","appendRun");
    QUERY->add_arg(QUERY,"TextRun","run");
    QUERY->add_mfun(QUERY,text_flow_overflow_bytes,"int","overflowBytes");
    QUERY->add_mfun(QUERY,text_flow_overflow_text,"string","overflowText");
    QUERY->add_mfun(QUERY,text_flow_contour_frames,"int","setContourFrames");
    QUERY->add_arg(QUERY,"TextFrame","frame");
    QUERY->add_arg(QUERY,"float[]","vertices");
    QUERY->add_arg(QUERY,"int","bandHeight");
    QUERY->add_arg(QUERY,"int","gap");
    QUERY->add_mfun(QUERY,text_table_cell_flow,"int","copyToCell");
    QUERY->add_arg(QUERY,"TextTable","table");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_mfun(QUERY,text_flow_append_columns,"int","appendColumns");
    QUERY->add_arg(QUERY,"TextFrame","frame");
    QUERY->add_arg(QUERY,"int","count");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","gap");
    QUERY->add_mfun(QUERY,text_flow_append_column_widths,"int","appendColumns");
    QUERY->add_arg(QUERY,"TextFrame","frame");
    QUERY->add_arg(QUERY,"int[]","widths");
    QUERY->add_arg(QUERY,"int","gap");
    QUERY->add_mfun(QUERY,text_flow_append_frame,"int","appendFrame");
    QUERY->add_arg(QUERY,"TextFrame","frame");
    QUERY->add_mfun(QUERY,text_flow_frame_count,"int","frameCount");
    QUERY->add_mfun(QUERY,text_flow_set_frame,"int","setFrame");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextFrame","frame");
    QUERY->add_mfun(QUERY,text_flow_get_frame,"int","getFrame");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextFrame","destination");
    QUERY->add_mfun(QUERY,text_flow_remove_frame,"int","removeFrame");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_flow_clear_frames,"void","clearFrames");
    QUERY->add_mfun(QUERY,text_flow_frame_text,"string","frameText");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_flow_insert_text,"int","insertText");
    QUERY->add_arg(QUERY,"int","position");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_mfun(QUERY,text_flow_delete_text,"int","deleteText");
    QUERY->add_arg(QUERY,"int","start");
    QUERY->add_arg(QUERY,"int","end");
    QUERY->add_mfun(QUERY,text_flow_replace_text,"int","replaceText");
    QUERY->add_arg(QUERY,"int","start");
    QUERY->add_arg(QUERY,"int","end");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_mfun(QUERY,text_flow_replace_selection,"int","replaceSelection");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_mfun(QUERY,text_flow_insert_styled,"int","insertText");
    QUERY->add_arg(QUERY,"int","position");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_flow_replace_styled,"int","replaceText");
    QUERY->add_arg(QUERY,"int","start");
    QUERY->add_arg(QUERY,"int","end");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_flow_replace_selection_styled,"int","replaceSelection");
    QUERY->add_arg(QUERY,"string","value");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_flow_apply_style,"int","applyStyle");
    QUERY->add_arg(QUERY,"int","start");
    QUERY->add_arg(QUERY,"int","end");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_flow_style_at,"int","styleAt");
    QUERY->add_arg(QUERY,"int","position");
    QUERY->add_arg(QUERY,"TextStyle","result");
    QUERY->add_mfun(QUERY,text_flow_set_selection,"int","setSelection");
    QUERY->add_arg(QUERY,"int","anchor");
    QUERY->add_arg(QUERY,"int","focus");
    QUERY->add_mfun(QUERY,text_flow_selection_anchor,"int","selectionAnchor");
    QUERY->add_mfun(QUERY,text_flow_selection_focus,"int","selectionFocus");
    QUERY->add_mfun(QUERY,text_flow_selection_start,"int","selectionStart");
    QUERY->add_mfun(QUERY,text_flow_selection_end,"int","selectionEnd");
    QUERY->add_mfun(QUERY,text_flow_selected_text,"string","selectedText");
    QUERY->add_mfun(QUERY,text_flow_clear_selection,"void","clearSelection");
    QUERY->add_mfun(QUERY,text_flow_source_text,"string","sourceText");
    QUERY->add_mfun(QUERY,text_flow_frame_start,"int","frameStartByte");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_flow_frame_end,"int","frameEndByte");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_flow_hit_test,"int","hitTest");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"float","x");
    QUERY->add_arg(QUERY,"float","y");
    QUERY->add_mfun(QUERY,text_flow_ready,"int","ready");
    QUERY->add_mfun(QUERY,text_flow_layout,"int","layout");
    QUERY->add_mfun(QUERY,text_flow_load_txt,"int","loadTXT");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_flow_save_txt,"int","saveTXT");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,text_flow_save_native,"int","saveNative");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,text_flow_load_native,"int","loadNative");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,text_flow_page_count,"int","pageCount");
    QUERY->add_mfun(QUERY,text_flow_export_page,"int","exportPage");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","backgroundRGB");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,text_flow_save_page,"int","savePagePNG");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","page");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","backgroundRGB");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextPage","Object");
    pageOffset=QUERY->add_mvar(QUERY,"int","@textPageNative",FALSE);
    if(pageOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_page_ctor); QUERY->add_dtor(QUERY,text_page_dtor);
    QUERY->add_mfun(QUERY,text_page_width_get,"int","width");
    QUERY->add_mfun(QUERY,text_page_width_set,"int","width");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_height_get,"int","height");
    QUERY->add_mfun(QUERY,text_page_height_set,"int","height");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_marginLeft_get,"int","marginLeft");
    QUERY->add_mfun(QUERY,text_page_marginLeft_set,"int","marginLeft");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_marginRight_get,"int","marginRight");
    QUERY->add_mfun(QUERY,text_page_marginRight_set,"int","marginRight");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_marginTop_get,"int","marginTop");
    QUERY->add_mfun(QUERY,text_page_marginTop_set,"int","marginTop");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_marginBottom_get,"int","marginBottom");
    QUERY->add_mfun(QUERY,text_page_marginBottom_set,"int","marginBottom");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_set_header,"int","setHeader");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,text_page_clear_header,"void","clearHeader");
    QUERY->add_mfun(QUERY,text_page_header_height,"int","headerHeight");
    QUERY->add_mfun(QUERY,text_page_set_footer,"int","setFooter");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_mfun(QUERY,text_page_clear_footer,"void","clearFooter");
    QUERY->add_mfun(QUERY,text_page_footer_height,"int","footerHeight");
    QUERY->add_mfun(QUERY,text_page_split_tables_get,"int","splitTables");
    QUERY->add_mfun(QUERY,text_page_split_tables_set,"int","splitTables");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_split_paragraphs_get,"int","splitParagraphs");
    QUERY->add_mfun(QUERY,text_page_split_paragraphs_set,"int","splitParagraphs");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_numbering_get,"int","numbering");
    QUERY->add_mfun(QUERY,text_page_numbering_set,"int","numbering");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_first_number_get,"int","firstNumber");
    QUERY->add_mfun(QUERY,text_page_first_number_set,"int","firstNumber");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_page_add_break,"int","addBreak");
    QUERY->add_arg(QUERY,"int","blockIndex");
    QUERY->add_mfun(QUERY,text_page_remove_break,"int","removeBreak");
    QUERY->add_arg(QUERY,"int","blockIndex");
    QUERY->add_mfun(QUERY,text_page_break_count,"int","breakCount");
    QUERY->add_mfun(QUERY,text_page_break_at,"int","breakAt");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_page_clear_breaks,"void","clearBreaks");
    QUERY->add_mfun(QUERY,text_page_backgroundColor_get,"int","backgroundColor");
    QUERY->add_mfun(QUERY,text_page_backgroundColor_set,"int","backgroundColor");
    QUERY->add_arg(QUERY,"int","value");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextNode","Object");
    nodeOffset=QUERY->add_mvar(QUERY,"int","@textNodeNative",FALSE);
    if(nodeOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_node_ctor); QUERY->add_dtor(QUERY,text_node_dtor);
    QUERY->add_mfun(QUERY,text_node_kind,"int","kind");
    QUERY->add_mfun(QUERY,text_node_create_grid,"int","createGrid");
    QUERY->add_arg(QUERY,"int","rows");
    QUERY->add_arg(QUERY,"int","columns");
    QUERY->add_mfun(QUERY,text_node_create_list,"int","createList");
    QUERY->add_arg(QUERY,"TextList","style");
    QUERY->add_mfun(QUERY,text_node_set_list,"int","setList");
    QUERY->add_arg(QUERY,"TextList","style");
    QUERY->add_mfun(QUERY,text_node_get_list,"int","getList");
    QUERY->add_arg(QUERY,"TextList","style");
    QUERY->add_mfun(QUERY,text_node_item_label,"string","itemLabel");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_node_columnGap_get,"int","columnGap");
    QUERY->add_mfun(QUERY,text_node_columnGap_set,"int","columnGap");
    QUERY->add_arg(QUERY,"int","value");
    QUERY->add_mfun(QUERY,text_node_rowGap_get,"int","rowGap");
    QUERY->add_mfun(QUERY,text_node_rowGap_set,"int","rowGap");
    QUERY->add_arg(QUERY,"int","value");

    QUERY->add_mfun(QUERY,text_node_create_table,"int","createTable");
    QUERY->add_arg(QUERY,"int","rows");
    QUERY->add_arg(QUERY,"int","columns");
    QUERY->add_mfun(QUERY,text_node_rows,"int","rows");
    QUERY->add_mfun(QUERY,text_node_columns,"int","columns");
    QUERY->add_mfun(QUERY,text_node_set_cell,"int","setCellNode");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"TextNode","node");
    QUERY->add_mfun(QUERY,text_node_get_cell,"int","getCellNode");
    QUERY->add_arg(QUERY,"int","row");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"TextNode","destination");
    QUERY->add_mfun(QUERY,text_node_weight_get,"float","columnWeight");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_mfun(QUERY,text_node_weight_set,"float","columnWeight");
    QUERY->add_arg(QUERY,"int","column");
    QUERY->add_arg(QUERY,"float","value");

    QUERY->add_mfun(QUERY,text_node_set_container,"int","setContainer");
    QUERY->add_arg(QUERY,"TextContainer","box");
    QUERY->add_mfun(QUERY,text_node_get_container,"int","getContainer");
    QUERY->add_arg(QUERY,"TextContainer","box");
    QUERY->add_mfun(QUERY,text_node_set_layout,"int","setLayout");
    QUERY->add_arg(QUERY,"TextParagraphStyle","style");
    QUERY->add_mfun(QUERY,text_node_get_layout,"int","getLayout");
    QUERY->add_arg(QUERY,"TextParagraphStyle","style");
    QUERY->add_mfun(QUERY,text_node_set_style,"int","setStyle");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_node_get_style,"int","getStyle");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_node_set_gap,"float","gap");
    QUERY->add_arg(QUERY,"float","value");
    QUERY->add_mfun(QUERY,text_node_get_gap,"float","gap");
    QUERY->add_mfun(QUERY,text_node_set_text,"int","setText");
    QUERY->add_arg(QUERY,"string","text");

    QUERY->add_mfun(QUERY,text_node_clear,"int","clear");
    QUERY->add_mfun(QUERY,text_node_set_paragraph,"int","setParagraph");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_node_text,"string","text");
    QUERY->add_mfun(QUERY,text_node_child_count,"int","childCount");
    QUERY->add_mfun(QUERY,text_node_depth,"int","depth");
    QUERY->add_mfun(QUERY,text_node_count,"int","nodeCount");
    QUERY->add_mfun(QUERY,text_node_bytes,"int","textBytes");
    QUERY->add_mfun(QUERY,text_node_copy,"int","copyFrom");
    QUERY->add_arg(QUERY,"TextNode","source");
    QUERY->add_mfun(QUERY,text_node_append,"int","appendChild");
    QUERY->add_arg(QUERY,"TextNode","child");
    QUERY->add_mfun(QUERY,text_node_insert,"int","insertChild");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextNode","child");
    QUERY->add_mfun(QUERY,text_node_replace,"int","setChild");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextNode","child");
    QUERY->add_mfun(QUERY,text_node_get,"int","getChild");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextNode","destination");
    QUERY->add_mfun(QUERY,text_node_remove,"int","removeChild");
    QUERY->add_arg(QUERY,"int","index");
    if(!QUERY->end_class(QUERY)) return FALSE;
    QUERY->begin_class(QUERY,"TextDocument","Object");
    docOffset=QUERY->add_mvar(QUERY,"int","@textDocumentNative",FALSE);
    if(docOffset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,text_doc_ctor); QUERY->add_dtor(QUERY,text_doc_dtor);
    QUERY->add_mfun(QUERY,text_doc_import_capture,"int","appendCapture");
    QUERY->add_arg(QUERY,"TextCapture","capture");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_doc_add,"int","addParagraph");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_doc_count,"int","paragraphCount");
    QUERY->add_mfun(QUERY,text_doc_text,"string","paragraphText");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_doc_replace,"int","setParagraphText");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"string","text");
    QUERY->add_mfun(QUERY,text_doc_style,"int","setParagraphStyle");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_doc_remove,"int","removeParagraph");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_doc_clear,"void","clear");
    QUERY->add_mfun(QUERY,text_doc_append_run,"int","appendRun");
    QUERY->add_arg(QUERY,"int","paragraph");
    QUERY->add_arg(QUERY,"TextRun","run");
    QUERY->add_mfun(QUERY,text_doc_run_count,"int","runCount");
    QUERY->add_arg(QUERY,"int","paragraph");
    QUERY->add_mfun(QUERY,text_doc_run_text,"string","runText");
    QUERY->add_arg(QUERY,"int","paragraph");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_doc_set_run_style,"int","setRunStyle");
    QUERY->add_arg(QUERY,"int","paragraph");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextStyle","style");
    QUERY->add_mfun(QUERY,text_doc_replace_run,"int","setRun");
    QUERY->add_arg(QUERY,"int","paragraph");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextRun","run");
    QUERY->add_mfun(QUERY,text_doc_remove_run,"int","removeRun");
    QUERY->add_arg(QUERY,"int","paragraph");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_doc_apply_paragraph_layout,"int","applyParagraphLayout");
    QUERY->add_arg(QUERY,"int","start");
    QUERY->add_arg(QUERY,"int","end");
    QUERY->add_arg(QUERY,"TextParagraphStyle","style");
    QUERY->add_mfun(QUERY,text_doc_set_paragraph_layout,"int","setParagraphLayout");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextParagraphStyle","style");
    QUERY->add_mfun(QUERY,text_doc_get_paragraph_layout,"int","getParagraphLayout");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextParagraphStyle","style");
    QUERY->add_mfun(QUERY,text_doc_set_container,"int","setParagraphContainer");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextContainer","container");
    QUERY->add_mfun(QUERY,text_doc_get_container,"int","getParagraphContainer");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextContainer","container");
    QUERY->add_mfun(QUERY,text_doc_set_list,"int","setParagraphList");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextList","list");
    QUERY->add_mfun(QUERY,text_doc_get_list,"int","getParagraphList");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextList","list");
    QUERY->add_mfun(QUERY,text_doc_list_label,"string","paragraphListLabel");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_doc_append_table,"int","appendTable");
    QUERY->add_arg(QUERY,"TextTable","table");
    QUERY->add_mfun(QUERY,text_doc_table_count,"int","tableCount");
    QUERY->add_mfun(QUERY,text_doc_set_table,"int","setTable");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextTable","table");
    QUERY->add_mfun(QUERY,text_doc_remove_table,"int","removeTable");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_doc_append_grid,"int","appendGrid");
    QUERY->add_arg(QUERY,"TextGrid","grid");
    QUERY->add_mfun(QUERY,text_doc_grid_count,"int","gridCount");
    QUERY->add_mfun(QUERY,text_doc_set_grid,"int","setGrid");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextGrid","grid");
    QUERY->add_mfun(QUERY,text_doc_remove_grid,"int","removeGrid");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_doc_page_count,"int","pageCount");
    QUERY->add_arg(QUERY,"TextPage","page");
    QUERY->add_mfun(QUERY,text_doc_export_page,"int","exportPage");
    QUERY->add_arg(QUERY,"TextPage","page");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,text_doc_save_pdf,"int","savePDF");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"TextPage","page");
    QUERY->add_mfun(QUERY,text_doc_save_page,"int","savePagePNG");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"TextPage","page");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_doc_append_node,"int","appendNode");
    QUERY->add_arg(QUERY,"TextNode","node");
    QUERY->add_mfun(QUERY,text_doc_node_count,"int","nodeCount");
    QUERY->add_mfun(QUERY,text_doc_set_node,"int","setNode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextNode","node");
    QUERY->add_mfun(QUERY,text_doc_get_node,"int","getNode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextNode","destination");
    QUERY->add_mfun(QUERY,text_doc_remove_node,"int","removeNode");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_mfun(QUERY,text_doc_load_txt,"int","loadTXT");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,text_doc_import_flow,"int","appendFlow");
    QUERY->add_arg(QUERY,"TextFlow","flow");
    QUERY->add_mfun(QUERY,text_doc_export_flow,"int","exportParagraphToFlow");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"TextFlow","destination");
    QUERY->add_mfun(QUERY,text_doc_plain_text,"string","plainText");
    QUERY->add_mfun(QUERY,text_doc_save_txt,"int","saveTXT");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,text_doc_load_native,"int","loadNative");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,text_doc_save_native,"int","saveNative");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,text_doc_measure_document,"int","measureDocument");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int[]","dimensions");
    QUERY->add_mfun(QUERY,text_doc_export_pixels,"int","exportPixels");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","backgroundRGB");
    QUERY->add_arg(QUERY,"int[]","pixels");
    QUERY->add_mfun(QUERY,text_doc_save_svg,"int","saveSVG");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","backgroundRGB");
    QUERY->add_mfun(QUERY,text_doc_save_png,"int","savePNG");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int","height");
    QUERY->add_arg(QUERY,"int","backgroundRGB");
    QUERY->add_mfun(QUERY,text_doc_measure,"int","measureParagraph");
    QUERY->add_arg(QUERY,"int","index");
    QUERY->add_arg(QUERY,"int","width");
    QUERY->add_arg(QUERY,"int[]","dimensions");
    return QUERY->end_class(QUERY) && registerFolio(QUERY);
}
