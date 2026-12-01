#include "chuck_dl.h"
#include "../file_compat.h"
#include <libxml/tree.h>
#include <libxml/parser.h>
#if __has_include(<minizip/zip.h>)
#include <minizip/zip.h>
#include <minizip/unzip.h>
#else
#include <zip.h>
#include <unzip.h>
#endif
#include <algorithm>
#include <unordered_map>
#include <memory>
#include <string>
#include <unordered_set>
#include <vector>

namespace {
constexpr size_t limit = 8 * 1024 * 1024;
constexpr size_t nodeLimit = 200000;
using Doc = std::unique_ptr<xmlDoc, decltype(&xmlFreeDoc)>;
struct XmlString {
    xmlChar *value;
    ~XmlString() { xmlFree(value); }
    std::string str() const { return value ? reinterpret_cast<const char *>(value) : ""; }
};
const xmlChar *x(const std::string &value) { return BAD_CAST value.c_str(); }
bool named(xmlNode *node, const char *name) {
    return node && node->type == XML_ELEMENT_NODE && xmlStrEqual(node->name, BAD_CAST name);
}
xmlNode *child(xmlNode *node, const char *name) {
    if(node) for(auto *it = node->children; it; it = it->next) if(named(it, name)) return it;
    return nullptr;
}
std::string attr(xmlNode *node, const char *name) {
    return node ? XmlString{xmlGetProp(node, BAD_CAST name)}.str() : "";
}
Doc parse(const std::string &data) {
    Doc doc(nullptr, xmlFreeDoc);
    if(data.empty() || data.size() > limit || data.find(char(0)) != std::string::npos) return doc;
    doc.reset(xmlReadMemory(data.data(), static_cast<int>(data.size()), nullptr, nullptr,
        XML_PARSE_NONET | XML_PARSE_NO_XXE | XML_PARSE_NOERROR | XML_PARSE_NOWARNING));
    if(doc && ((doc->intSubset && doc->intSubset->children) || doc->extSubset)) doc.reset();
    return doc;
}
int orientation(xmlNode *root) {
    return named(root,"score-partwise") ? 1 : named(root,"score-timewise") ? 2 : 0;
}
std::vector<xmlNode *> children(xmlNode *node, const char *name) {
    std::vector<xmlNode *> result;
    if(node) for(auto *it=node->children;it;it=it->next) if(named(it,name)) result.push_back(it);
    return result;
}
bool scoreValid(xmlNode *root) {
    int form=orientation(root);
    if(!form || !child(root,"part-list")) return false;
    auto declared=children(child(root,"part-list"),"score-part");
    if(declared.empty() || declared.size()>256) return false;
    std::unordered_set<std::string> ids;
    for(auto *part : declared) {
        auto id=attr(part,"id");
        if(id.empty() || !child(part,"part-name") || !ids.insert(id).second) return false;
    }
    auto actualParts=[&](xmlNode *parent) {
        std::unordered_set<std::string> seen;
        for(auto *part:children(parent,"part")) {
            auto id=attr(part,"id");
            if(!ids.count(id)||!seen.insert(id).second) return false;
        }
        return seen.size()==ids.size();
    };
    if(form==1) {
        if(!actualParts(root)) return false;
        for(auto *part:children(root,"part")) {
            auto bars=children(part,"measure");
            if(bars.empty()||bars.size()>4096) return false;
            for(auto *bar:bars) if(attr(bar,"number").empty()) return false;
        }
    } else {
        auto bars=children(root,"measure");
        if(bars.empty()||bars.size()>4096) return false;
        for(auto *bar:bars) if(attr(bar,"number").empty()||!actualParts(bar)) return false;
    }
    return true;
}
bool indexNodes(xmlNode *node, std::vector<xmlNode *> &nodes, unsigned depth=0) {
    if(depth>128 || nodes.size()>=nodeLimit) return false;
    nodes.push_back(node);
    for(auto *it=node->children;it;it=it->next) {
        if(it->type==XML_ENTITY_REF_NODE) return false;
        if(it->type==XML_ELEMENT_NODE&&!indexNodes(it,nodes,depth+1)) return false;
    }
    return true;
}
struct State {
    Doc doc{nullptr,xmlFreeDoc};
    std::vector<xmlNode *> nodes;
    std::unordered_map<xmlNode *,size_t> indices;
    bool publish(Doc next) {
        if(!next) return false;
        auto *root=xmlDocGetRootElement(next.get());
        std::vector<xmlNode *> index;
        if(!scoreValid(root)||!indexNodes(root,index)) return false;
        std::unordered_map<xmlNode *,size_t> lookup;
        lookup.reserve(index.size());
        for(size_t i=0;i<index.size();++i) lookup.emplace(index[i],i);
        doc=std::move(next);
        nodes=std::move(index);
        indices=std::move(lookup);
        return true;
    }
    xmlNode *at(t_CKINT i) const {
        return i>=0&&static_cast<uint64_t>(i)<nodes.size()?nodes[i]:nullptr;
    }
};
std::string dump(xmlDoc *doc) {
    if(!doc) return {};
    xmlChar *buffer=nullptr;
    int size=0;
    xmlDocDumpMemoryEnc(doc,&buffer,&size,"UTF-8");
    XmlString owner{buffer};
    return buffer&&size>0&&static_cast<size_t>(size)<=limit?
        std::string(reinterpret_cast<const char *>(buffer),size):std::string{};
}
xmlNode *partById(xmlNode *parent,const std::string &id) {
    for(auto *node:children(parent,"part")) if(attr(node,"id")==id) return node;
    return nullptr;
}
void content(xmlDoc *doc,xmlNode *target,xmlNode *source) {
    for(auto *it=source->children;it;it=it->next) xmlAddChild(target,xmlDocCopyNode(it,doc,1));
}
void attributes(xmlNode *target,xmlNode *source) {
    for(auto *p=source->properties;p;p=p->next) {
        XmlString value{xmlNodeListGetString(source->doc,p->children,1)};
        xmlSetProp(target,p->name,value.value);
    }
}
bool equalAttributes(xmlNode *first,xmlNode *second) {
    auto count=[](xmlNode *node) {
        size_t n=0;
        for(auto *p=node->properties;p;p=p->next) ++n;
        return n;
    };
    if(count(first)!=count(second)) return false;
    for(auto *p=first->properties;p;p=p->next) {
        if(p->ns||!xmlHasProp(second,p->name)||
           attr(first,reinterpret_cast<const char *>(p->name))!=
               attr(second,reinterpret_cast<const char *>(p->name))) return false;
    }
    return true;
}
Doc reshape(xmlDoc *source,int target) {
    Doc result(nullptr,xmlFreeDoc);
    if(!source || (target!=1&&target!=2)) return result;
    auto *root=xmlDocGetRootElement(source);
    if(!scoreValid(root)) return result;
    if(orientation(root)==target) { result.reset(xmlCopyDoc(source,1)); return result; }
    result.reset(xmlNewDoc(BAD_CAST "1.0"));
    if(!result) return result;
    auto *out=xmlNewDocNode(result.get(),nullptr,
        BAD_CAST (target==1?"score-partwise":"score-timewise"),nullptr);
    xmlDocSetRootElement(result.get(),out);
    attributes(out,root);
    for(auto *it=root->children;it;it=it->next)
        if(!named(it,"part")&&!named(it,"measure")) xmlAddChild(out,xmlDocCopyNode(it,result.get(),1));
    auto declared=children(child(root,"part-list"),"score-part");
    if(target==2) {
        std::vector<std::vector<xmlNode *>> bars;
        for(auto *part:declared) bars.push_back(children(partById(root,attr(part,"id")),"measure"));
        for(auto &row:bars) if(row.size()!=bars.front().size()) { result.reset(); return result; }
        for(size_t bar=0;bar<bars.front().size();++bar) {
            auto *measure=xmlNewChild(out,nullptr,BAD_CAST "measure",nullptr);
            attributes(measure,bars.front()[bar]);
            for(size_t p=0;p<bars.size();++p) {
                if(!equalAttributes(bars[p][bar],bars.front()[bar])) {
                    result.reset(); return result;
                }
                auto *part=xmlNewChild(measure,nullptr,BAD_CAST "part",nullptr);
                xmlSetProp(part,BAD_CAST "id",x(attr(declared[p],"id")));
                content(result.get(),part,bars[p][bar]);
            }
        }
    } else {
        auto bars=children(root,"measure");
        for(auto *entry:declared) {
            auto id=attr(entry,"id");
            auto *part=xmlNewChild(out,nullptr,BAD_CAST "part",nullptr);
            xmlSetProp(part,BAD_CAST "id",x(id));
            for(auto *bar:bars) {
                auto *measure=xmlNewChild(part,nullptr,BAD_CAST "measure",nullptr);
                attributes(measure,bar);
                content(result.get(),measure,partById(bar,id));
            }
        }
    }
    return result;
}
bool archivePath(const std::string &path) {
    if(path.empty()||path.size()>1024||path.front()=='/'||path.find_first_of("\\:")!=std::string::npos)
        return false;
    for(size_t from=0;from<path.size();) {
        auto end=path.find('/',from);
        auto piece=path.substr(from,end==std::string::npos?end:end-from);
        if(piece.empty()||piece=="."||piece=="..") return false;
        if(end==std::string::npos) return true;
        from=end+1;
    }
    return false;
}
std::string zipRead(unzFile archive,const std::string &name) {
    if(!archivePath(name)||unzLocateFile(archive,name.c_str(),1)!=UNZ_OK) return {};
    unz_file_info64 info{};
    if(unzGetCurrentFileInfo64(archive,&info,nullptr,0,nullptr,0,nullptr,0)!=UNZ_OK||
       !info.uncompressed_size||info.uncompressed_size>limit||(info.flag&1)||
       unzOpenCurrentFile(archive)!=UNZ_OK) return {};
    std::string data(static_cast<size_t>(info.uncompressed_size),char(0));
    size_t read=0;
    while(read<data.size()) {
        auto count=unzReadCurrentFile(archive,data.data()+read,
            static_cast<unsigned>(data.size()-read));
        if(count<=0) break;
        read+=count;
    }
    char extra;
    int end=unzReadCurrentFile(archive,&extra,1);
    int status=unzCloseCurrentFile(archive);
    return read==data.size()&&end==0&&status==UNZ_OK?data:std::string{};
}
bool mxl(const std::string &path) {
    return path.size()>=4&&path.compare(path.size()-4,4,".mxl")==0;
}
std::string load(const std::string &path) {
    if(path.empty()||path.find(char(0))!=std::string::npos) return {};
    if(mxl(path)) {
        auto archive=std::unique_ptr<void,decltype(&unzClose)>(unzOpen64(path.c_str()),unzClose);
        unz_global_info64 info{};
        if(!archive||unzGetGlobalInfo64(archive.get(),&info)!=UNZ_OK||info.number_entry>4096) return {};
        auto container=parse(zipRead(archive.get(),"META-INF/container.xml"));
        if(!container) return {};
        auto *root=xmlDocGetRootElement(container.get());
        if(!named(root,"container")) return {};
        auto *entry=child(child(root,"rootfiles"),"rootfile");
        auto mime=attr(entry,"media-type");
        if(!mime.empty()&&mime!="application/vnd.recordare.musicxml+xml") return {};
        return zipRead(archive.get(),attr(entry,"full-path"));
    }
    auto file=std::unique_ptr<FILE,decltype(&fclose)>(std::fopen(path.c_str(),"rb"),fclose);
    if(!file) return {};
    std::string output;
    char data[4096];
    for(size_t n;(n=std::fread(data,1,sizeof data,file.get()))>0;) {
        if(n>limit-output.size()) return {};
        output.append(data,n);
    }
    return std::ferror(file.get())?std::string{}:output;
}
voidpf ZCALLBACK useFile(voidpf opaque,const char *,int) { return opaque; }
uLong ZCALLBACK writeFile(voidpf,voidpf file,const void *data,uLong size) {
    return static_cast<uLong>(std::fwrite(data,1,size,static_cast<FILE *>(file)));
}
long ZCALLBACK tellFile(voidpf,voidpf file) { return std::ftell(static_cast<FILE *>(file)); }
long ZCALLBACK seekFile(voidpf,voidpf file,uLong offset,int origin) {
    int mode=origin==ZLIB_FILEFUNC_SEEK_CUR?SEEK_CUR:origin==ZLIB_FILEFUNC_SEEK_END?SEEK_END:SEEK_SET;
    return std::fseek(static_cast<FILE *>(file),static_cast<long>(offset),mode);
}
int ZCALLBACK keepFile(voidpf,voidpf) { return 0; }
int ZCALLBACK errorFile(voidpf,voidpf file) { return std::ferror(static_cast<FILE *>(file)); }
bool save(const std::string &path,const std::string &xml) {
    if(xml.empty()||path.empty()||path.find(char(0))!=std::string::npos) return false;
    FILE *file=mediaio::openNew(path.c_str());
    if(!file) return false;
    bool ok=false;
    if(mxl(path)) {
        zlib_filefunc_def io{useFile,nullptr,writeFile,tellFile,seekFile,keepFile,errorFile,file};
        auto archive=zipOpen2(path.c_str(),APPEND_STATUS_CREATE,nullptr,&io);
        if(archive) {
            auto add=[&](const char *name,const std::string &data,int method) {
                if(zipOpenNewFileInZip(archive,name,nullptr,nullptr,0,nullptr,0,nullptr,
                    method,method?Z_DEFAULT_COMPRESSION:0)!=ZIP_OK) return false;
                int wrote=zipWriteInFileInZip(archive,data.data(),static_cast<unsigned>(data.size()));
                int closed=zipCloseFileInZip(archive);
                return wrote==ZIP_OK&&closed==ZIP_OK;
            };
            ok=add("mimetype","application/vnd.recordare.musicxml",0)&&
               add("META-INF/container.xml",
                  "<container><rootfiles><rootfile full-path='score.musicxml' "
                  "media-type='application/vnd.recordare.musicxml+xml'/></rootfiles></container>",Z_DEFLATED)&&
               add("score.musicxml",xml,Z_DEFLATED);
            if(zipClose(archive,nullptr)!=ZIP_OK) ok=false;
        }
    } else ok=std::fwrite(xml.data(),1,xml.size(),file)==xml.size();
    if(std::fclose(file)!=0) ok=false;
    if(!ok) std::remove(path.c_str());
    return ok;
}
t_CKUINT offset=0;
State *state(Chuck_Object *self,CK_DL_API API) {
    return reinterpret_cast<State *>(static_cast<uintptr_t>(OBJ_MEMBER_UINT(self,offset)));
}
}

CK_DLL_CTOR(score_ctor) { OBJ_MEMBER_UINT(SELF,offset)=reinterpret_cast<uintptr_t>(new(std::nothrow) State); }
CK_DLL_DTOR(score_dtor) { delete state(SELF,API); OBJ_MEMBER_UINT(SELF,offset)=0; }
CK_DLL_MFUN(score_parse) {
    RETURN->v_int=0;
    try { if(auto *p=state(SELF,API)) RETURN->v_int=p->publish(parse(GET_NEXT_STRING_SAFE(ARGS))); }
    catch(...) {}
}
CK_DLL_MFUN(score_load) {
    RETURN->v_int=0;
    try { if(auto *p=state(SELF,API)) RETURN->v_int=p->publish(parse(load(GET_NEXT_STRING_SAFE(ARGS)))); }
    catch(...) {}
}
CK_DLL_MFUN(score_save) {
    RETURN->v_int=0;
    try { if(auto *p=state(SELF,API)) RETURN->v_int=save(GET_NEXT_STRING_SAFE(ARGS),dump(p->doc.get())); }
    catch(...) {}
}
CK_DLL_MFUN(score_xml) {
    std::string data;
    try { if(auto *p=state(SELF,API)) data=dump(p->doc.get()); } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,data.c_str(),FALSE);
}
CK_DLL_MFUN(score_convert) {
    RETURN->v_int=0;
    try {
        auto target=GET_NEXT_INT(ARGS);
        if(target!=1&&target!=2) return;
        if(auto *p=state(SELF,API)) RETURN->v_int=p->publish(reshape(p->doc.get(),static_cast<int>(target)));
    } catch(...) {}
}
CK_DLL_MFUN(score_name) {
    auto *p=state(SELF,API);
    auto *node=p?p->at(GET_NEXT_INT(ARGS)):nullptr;
    RETURN->v_string=API->object->create_string(VM,node?reinterpret_cast<const char *>(node->name):"",FALSE);
}
CK_DLL_MFUN(score_text) {
    std::string value;
    try {
        auto *p=state(SELF,API);
        auto *node=p?p->at(GET_NEXT_INT(ARGS)):nullptr;
        if(node) value=XmlString{xmlNodeGetContent(node)}.str();
    } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,value.c_str(),FALSE);
}
CK_DLL_MFUN(score_attr) {
    std::string value;
    try {
        auto *p=state(SELF,API);
        auto i=GET_NEXT_INT(ARGS);
        auto key=GET_NEXT_STRING_SAFE(ARGS);
        if(p&&key.find(char(0))==std::string::npos) value=attr(p->at(i),key.c_str());
    } catch(...) {}
    RETURN->v_string=API->object->create_string(VM,value.c_str(),FALSE);
}
CK_DLL_MFUN(score_first) {
    RETURN->v_int=-1;
    if(auto *p=state(SELF,API)) {
        auto i=GET_NEXT_INT(ARGS);
        if(i>=0&&static_cast<uint64_t>(i)+1<p->nodes.size()&&p->nodes[i+1]->parent==p->nodes[i])
            RETURN->v_int=i+1;
    }
}
CK_DLL_MFUN(score_next) {
    RETURN->v_int=-1;
    if(auto *p=state(SELF,API)) {
        auto i=GET_NEXT_INT(ARGS);
        if(auto *node=p->at(i)) {
            for(auto *next=node->next;next;next=next->next) {
                if(next->type!=XML_ELEMENT_NODE) continue;
                auto it=p->indices.find(next);
                if(it!=p->indices.end()) RETURN->v_int=it->second;
                break;
            }
        }
    }
}
CK_DLL_QUERY(MusicXMLIO) {
    QUERY->setname(QUERY,"MusicXMLIO");
    QUERY->begin_class(QUERY,"MusicXMLDocument","Object");
    offset=QUERY->add_mvar(QUERY,"int","@document",FALSE);
    if(offset==CK_INVALID_OFFSET) return FALSE;
    QUERY->add_ctor(QUERY,score_ctor);
    QUERY->add_dtor(QUERY,score_dtor);
    QUERY->add_mfun(QUERY,score_parse,"int","parse");
    QUERY->add_arg(QUERY,"string","xml");
    QUERY->add_mfun(QUERY,score_load,"int","load");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,score_save,"int","save");
    QUERY->add_arg(QUERY,"string","path");
    QUERY->add_mfun(QUERY,score_xml,"string","xml");
    QUERY->add_mfun(QUERY,score_convert,"int","convert");
    QUERY->add_arg(QUERY,"int","orientation");
    QUERY->add_mfun(QUERY,score_name,"string","name");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_mfun(QUERY,score_text,"string","text");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_mfun(QUERY,score_attr,"string","attribute");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_arg(QUERY,"string","key");
    QUERY->add_mfun(QUERY,score_first,"int","firstChild");
    QUERY->add_arg(QUERY,"int","node");
    QUERY->add_mfun(QUERY,score_next,"int","nextSibling");
    QUERY->add_arg(QUERY,"int","node");
    return QUERY->end_class(QUERY);
}
