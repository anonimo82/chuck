#pragma once
#include "../file_compat.h"
#include <glib.h>
#include <fstream>
#include <string>
#include <vector>
#include <cstdio>
#include <cstdint>
#include <algorithm>
namespace subtitles {
struct Cue { int64_t start=0,end=0; std::string text; };
inline bool plainText(const std::string &text) {
    return !text.empty() && text.size()<=16384 && text.front()!='\n' && text.back()!='\n' &&
        text.find("\n\n")==std::string::npos && text.find("-->")==std::string::npos &&
        text.find_first_of("\r<>&")==std::string::npos &&
        g_utf8_validate(text.data(),static_cast<gssize>(text.size()),nullptr);
}
inline int format(const std::string &p) {
    if(p.size()>=4 && p.substr(p.size()-4)==".srt") return 1;
    if(p.size()>=4 && p.substr(p.size()-4)==".vtt") return 2;
    if(p.size()>=4 && p.substr(p.size()-4)==".ass") return 3;
    return 0;
}
inline bool timestamp(const std::string &s,int fmt,int64_t &ms) {
    size_t pos=0;
    auto digits=[&](int n,int &v) {
        v=0;
        for(int i=0;i<n;++i) {
            if(pos>=s.size() || s[pos]<'0' || s[pos]>'9') return false;
            v=v*10+s[pos++]-'0';
        }
        return true;
    };
    auto sep=[&](char c){return pos<s.size() && s[pos++]==c;};
    int h=0,m=0,sec=0,f=0;
    if(fmt==3) {
        if(!digits(s.size()==10?1:2,h)||!sep(':')||!digits(2,m)||!sep(':')||
           !digits(2,sec)||!sep('.')||!digits(2,f)||pos!=s.size()||m>=60||sec>=60) return false;
        ms=((h*60LL+m)*60+sec)*1000+f*10;
        return true;
    }
    if(fmt==2 && s.size()==9) {
        if(!digits(2,m)) return false;
    } else if(!digits(2,h)||!sep(':')||!digits(2,m)) return false;
    if(!sep(':')||!digits(2,sec)||!sep(fmt==1?',':'.')||!digits(3,f)||
       pos!=s.size() || m>=60 || sec>=60) return false;
    ms=((h*60LL+m)*60+sec)*1000+f;
    return true;
}
inline constexpr const char *assStyle =
    "Style: Default,Arial,24,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,2,0,2,10,10,10,1";
inline constexpr const char *assEventFormat =
    "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text";
inline bool loadAss(const std::vector<std::string> &lines,std::vector<Cue> &cues,bool &loss) {
    bool events=false, validFormat=false;
    for(const auto &line:lines) {
        if(line.empty() || line[0]==';') continue;
        if(line[0]=='[') { events=line=="[Events]"; validFormat=false; continue; }
        if(!events) {
            if((line.compare(0,7,"Style: ")==0 && line!=assStyle) ||
               (line.compare(0,10,"PlayResX: ")==0 || line.compare(0,10,"PlayResY: ")==0)) loss=true;
            continue;
        }
        if(line==assEventFormat) { validFormat=true; continue; }
        if(!validFormat || line.compare(0,10,"Dialogue: ")!=0 || cues.size()>=100000) return false;
        std::string fields[9];
        size_t pos=10;
        for(auto &field:fields) {
            const auto comma=line.find(',',pos);
            if(comma==std::string::npos) return false;
            field=line.substr(pos,comma-pos);
            pos=comma+1;
        }
        Cue cue;
        if(!timestamp(fields[1],3,cue.start)||!timestamp(fields[2],3,cue.end)||cue.start>=cue.end) return false;
        if(fields[0]!="0" || fields[3]!="Default" || !fields[4].empty() ||
           fields[5]!="0" || fields[6]!="0" || fields[7]!="0" || !fields[8].empty()) loss=true;
        while(pos<line.size()) {
            const char ch=line[pos++];
            if(ch=='{' || ch=='}') return false;
            if(ch!='\\') { cue.text+=ch; continue; }
            if(pos==line.size()) return false;
            const char escape=line[pos++];
            if(escape=='N') cue.text+='\n';
            else return false;
        }
        if(!plainText(cue.text)) return false;
        cues.push_back(std::move(cue));
    }
    std::stable_sort(cues.begin(),cues.end(),[](const Cue &a,const Cue &b){return a.start<b.start;});
    return !cues.empty();
}
inline bool load(const std::string &path,std::vector<Cue> &cues,bool *allowLoss=nullptr) {
    int fmt=format(path);
    if(!fmt) return false;
    std::ifstream in(path,std::ios::binary);
    if(!in) return false;
    in.seekg(0,std::ios::end);
    auto size=in.tellg();
    if(size<=0 || size>16*1024*1024) return false;
    in.seekg(0,std::ios::beg);
    std::string data(static_cast<size_t>(size),'\0');
    if(!in.read(&data[0],size)) return false;
    if(data.compare(0,3,"\xef\xbb\xbf")==0) data.erase(0,3);
    if(!g_utf8_validate(data.data(),static_cast<gssize>(data.size()),nullptr)) return false;
    std::vector<std::string> lines;
    size_t at=0;
    while(at<data.size()) {
        size_t e=data.find('\n',at);
        if(e==std::string::npos) e=data.size();
        std::string line=data.substr(at,e-at);
        if(!line.empty() && line.back()=='\r') line.pop_back();
        if(line.find('\r')!=std::string::npos) return false;
        lines.push_back(std::move(line));
        at=e+1;
    }
    if(fmt==3) {
        bool loss=false;
        if(!loadAss(lines,cues,loss) || (loss && !allowLoss)) return false;
        if(allowLoss) *allowLoss=loss;
        return true;
    }
    size_t i=0;
    if(fmt==2) {
        if(lines.empty() || lines[0]!="WEBVTT") return false;
        ++i;
        if(i<lines.size() && !lines[i].empty()) return false;
    }
    while(i<lines.size()) {
        while(i<lines.size() && lines[i].empty()) ++i;
        if(i==lines.size()) break;
        if(cues.size()>=100000) return false;
        if(fmt==1) {
            if(lines[i].empty() || lines[i].find_first_not_of("0123456789")!=std::string::npos) return false;
            ++i;
        }
        // Deliberately accept plain WebVTT cues only, no IDs/settings/NOTE/STYLE.
        if(i==lines.size()) return false;
        const auto &timing=lines[i++];
        auto arrow=timing.find(" --> ");
        Cue cue;
        if(arrow==std::string::npos || !timestamp(timing.substr(0,arrow),fmt,cue.start) ||
           !timestamp(timing.substr(arrow+5),fmt,cue.end) || cue.end<=cue.start ||
           (!cues.empty() && cue.start<cues.back().start)) return false;
        while(i<lines.size() && !lines[i].empty()) {
            if(lines[i].find("-->")!=std::string::npos ||
               lines[i].find('<')!=std::string::npos || lines[i].find('>')!=std::string::npos ||
               lines[i].find('&')!=std::string::npos) return false;
            if(!cue.text.empty()) cue.text+='\n';
            cue.text+=lines[i++];
            if(cue.text.size()>16384) return false;
        }
        if(cue.text.empty()) return false;
        cues.push_back(std::move(cue));
    }
    return !cues.empty();
}
inline std::string stamp(int64_t ms,int fmt) {
    char buf[32];
    if(fmt==3) {
        std::snprintf(buf,sizeof(buf),"%d:%02d:%02d.%02d",
            int(ms/3600000),int(ms/60000%60),int(ms/1000%60),int(ms/10%100));
        return buf;
    }
    std::snprintf(buf,sizeof(buf),"%02d:%02d:%02d%c%03d",
        int(ms/3600000),int(ms/60000%60),int(ms/1000%60),fmt==1?',':'.',int(ms%1000));
    return buf;
}
inline bool save(const std::string &path,const std::vector<Cue> &cues,bool *allowLoss=nullptr) {
    int fmt=format(path);
    if(!fmt || cues.empty()) return false;
    std::string data=fmt==2?"WEBVTT\n\n":"";
    if(fmt==3) {
        data="[Script Info]\nScriptType: v4.00+\n\n[V4+ Styles]\n"
             "Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, "
             "Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, "
             "Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\n";
        data+=std::string(assStyle)+"\n\n[Events]\n"+assEventFormat+"\n";
    }
    for(size_t i=0;i<cues.size();++i) {
        const auto &c=cues[i];
        if(fmt==3) {
            if(c.text.find_first_of("\\{}")!=std::string::npos) return false;
            if(c.start%10 || c.end%10) {
                if(!allowLoss || c.end/10<=c.start/10) return false;
                *allowLoss=true;
            }
            data+="Dialogue: 0,"+stamp(c.start,fmt)+","+stamp(c.end,fmt)+",Default,,0,0,0,,";
            for(char ch:c.text) {
                if(ch=='\n') data+="\\N";
                else data+=ch;
            }
            data+='\n';
            if(data.size()>16*1024*1024) return false;
            continue;
        }
        if(fmt==1) data+=std::to_string(i+1)+"\n";
        data+=stamp(c.start,fmt)+" --> "+stamp(c.end,fmt)+"\n"+c.text+"\n\n";
    }
    if(data.size()>16*1024*1024) return false;
    FILE *f=mediaio::openNew(path.c_str());
    if(!f) return false;
    bool ok=std::fwrite(data.data(),1,data.size(),f)==data.size();
    if(std::fclose(f)!=0) ok=false;
    if(!ok) std::remove(path.c_str());
    return ok;
}
}
