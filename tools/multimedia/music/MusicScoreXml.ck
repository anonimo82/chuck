@import "MusicXMLIO";
@import "./MusicScore.ck";

public class MusicScoreXml {
    fun static int child(MusicXMLDocument doc, int parent, string name) {
        for(doc.firstChild(parent)=>int i; i>=0; doc.nextSibling(i)=>i)
            if(doc.name(i)==name) return i;
        return -1;
    }

    fun static string value(MusicXMLDocument doc, int parent, string name) {
        return doc.text(child(doc,parent,name));
    }

    fun static int whitespace(int code) { return code==32 || code==9 || code==13 || code==10; }

    fun static int integer(string text) {
        0=>int first;
        text.length()=>int end;
        while(first<end && whitespace(text.charAt(first))) first++;
        while(end>first && whitespace(text.charAt(end-1))) end--;
        if(first==end || end-first>10) return -2147483648;
        first=>int start;
        if(text.charAt(first)==45 || text.charAt(first)==43) start++;
        if(start==end) return -2147483648;
        0=>int result;
        for(start=>int i; i<end; i++) {
            text.charAt(i)-48=>int digit;
            if(digit<0 || digit>9) return -2147483648;
            result*10+digit=>result;
            if(result>2147483647) return -2147483648;
        }
        return (text.charAt(first)==45 ? -result : result);
    }

    fun static float decimal(string text) {
        0=>int first;
        text.length()=>int end;
        while(first<end && whitespace(text.charAt(first))) first++;
        while(end>first && whitespace(text.charAt(end-1))) end--;
        if(first==end || end-first>64) return Math.sqrt(-1.0);
        first=>int start;
        if(text.charAt(first)==45 || text.charAt(first)==43) start++;
        int digits, dot;
        for(start=>int i; i<end; i++) {
            text.charAt(i)=>int symbol;
            if(symbol==46 && !dot) 1=>dot;
            else if(symbol>=48 && symbol<=57) digits++;
            else return Math.sqrt(-1.0);
        }
        if(!digits) return Math.sqrt(-1.0);
        return Std.atof(text.substring(first,end-first));
    }

    fun static int readInt(MusicXMLDocument doc, int parent, string name, int fallback) {
        child(doc,parent,name)=>int node;
        if(node<0) return fallback;
        return integer(doc.text(node));
    }

    fun static void warn(string diagnostics[], string message) {
        if(diagnostics.size()<256) diagnostics << message;
    }

    fun static int typeIndex(string name) {
        ["whole","half","quarter","eighth","16th","32nd","64th","128th","256th","512th","1024th"] @=> string names[];
        for(0=>int i; i<names.size(); i++) if(names[i]==name) return 1<<i;
        return 0;
    }

    // Metadata is returned separately, never stored on a score object.
    fun static MusicScore read(MusicXMLDocument doc, string metadata[], string diagnostics[]) {
        if(doc==null || metadata==null || diagnostics==null ||
           (doc.name(0)!="score-partwise" && doc.name(0)!="score-timewise")) return null;
        MusicXMLDocument view;
        if(!view.parse(doc.xml()) || !view.convert(1)) return null;
        MusicScore score;
        string titles[0];
        titles << value(view,child(view,0,"work"),"work-title") << value(view,0,"movement-title");
        for(view.firstChild(0)=>int i; i>=0; view.nextSibling(i)=>i) {
            view.name(i)=>string name;
            if(name!="part-list" && name!="part" && name!="work" && name!="movement-title")
                warn(diagnostics,"Score header omitted: "+name);
        }
        int groupStart[0];
        string groupNames[0];
        child(view,0,"part-list")=>int list;
        for(view.firstChild(list)=>int i; i>=0; view.nextSibling(i)=>i) {
            view.name(i)=>string name;
            if(name=="part-group") {
                view.attribute(i,"number")=>string key;
                if(view.attribute(i,"type")=="start") {
                    score.parts.size()+1=>groupStart[key];
                    value(view,i,"group-name")=>groupNames[key];
                } else if(groupStart[key]>0) {
                    if(!score.group(groupNames[key],groupStart[key]-1,score.parts.size())) return null;
                    0=>groupStart[key];
                } else return null;
                continue;
            }
            if(name!="score-part") { warn(diagnostics,"Part list: "+name); continue; }
            view.attribute(i,"id")=>string id;
            -1=>int partNode;
            for(view.firstChild(0)=>int n; n>=0; view.nextSibling(n)=>n)
                if(view.name(n)=="part" && view.attribute(n,"id")==id) { n=>partNode; break; }
            if(partNode<0) return null;
            1=>int staffCount;
            for(view.firstChild(partNode)=>int n; n>=0; view.nextSibling(n)=>n)
                if(view.name(n)=="measure") {
                    readInt(view,child(view,n,"attributes"),"staves",1)=>int count;
                    if(count<1 || count>32) return null;
                    Math.max(staffCount,count) $ int=>staffCount;
                }
            score.part(id,value(view,i,"part-name"),staffCount) @=> ScorePart part;
            if(part==null) return null;
            child(view,i,"midi-instrument")=>int midi;
            readInt(view,midi,"midi-channel",0)-1=>part.midiChannel;
            if(part.midiChannel< -1 || part.midiChannel>15 ||
               !part.instrument(1,value(view,child(view,i,"score-instrument"),"instrument-name"),
                                readInt(view,midi,"midi-program",0)-1)) return null;
            if(!readPart(view,partNode,part,diagnostics)) return null;
        }
        metadata.clear();
        for(auto title : titles) metadata << title;
        return score;
    }

    fun static int readPart(MusicXMLDocument doc, int partNode, ScorePart part, string diagnostics[]) {
        1=>int divisions;
        int ties[0], slurs[0], tieBars[0], slurBars[0];
        for(doc.firstChild(partNode)=>int barNode; barNode>=0; doc.nextSibling(barNode)=>barNode) {
            if(doc.name(barNode)!="measure") { warn(diagnostics,"Part: "+doc.name(barNode)); continue; }
            part.measure(doc.attribute(barNode,"number")) @=> ScoreMeasure bar;
            if(bar==null) return 0;
            part.measures.size()-1=>int barIndex;
            @(0,1)=>vec2 cursor;
            @(0,1)=>vec2 lastOnset;
            @(0,1)=>vec2 end;
            for(doc.firstChild(barNode)=>int node; node>=0; doc.nextSibling(node)=>node) {
                doc.name(node)=>string name;
                if(name=="attributes") {
                    readInt(doc,node,"divisions",divisions)=>divisions;
                    if(divisions<1 || divisions>1000000 || !readAttributes(doc,node,bar,diagnostics)) return 0;
                } else if(name=="backup" || name=="forward") {
                    readInt(doc,node,"duration",0)=>int count;
                    if(count<1) return 0;
                    ScoreTime.fraction(count,divisions)=>vec2 delta;
                    (name=="backup" ? ScoreTime.subtract(cursor,delta) : ScoreTime.add(cursor,delta))=>cursor;
                    if(!ScoreTime.valid(cursor)) return 0;
                    if(ScoreTime.compare(cursor,end)>0) cursor=>end;
                } else if(name=="note") {
                    if(child(doc,node,"grace")>=0 || child(doc,node,"unpitched")>=0) {
                        warn(diagnostics,"Grace or unpitched note omitted");
                        if(child(doc,node,"grace")<0 && child(doc,node,"chord")<0) {
                            ScoreTime.add(cursor,ScoreTime.fraction(readInt(doc,node,"duration",0),divisions))=>cursor;
                            if(!ScoreTime.valid(cursor)) return 0;
                            if(ScoreTime.compare(cursor,end)>0) cursor=>end;
                        }
                        continue;
                    }
                    ScoreNote note;
                    (child(doc,node,"rest")>=0)=>int isRest;
                    if(!isRest && !readPitch(doc,node,note)) return 0;
                    readInt(doc,node,"staff",1)=>int staff;
                    readInt(doc,node,"voice",1)=>int voice;
                    ScoreTime.fraction(readInt(doc,node,"duration",0),divisions)=>vec2 length;
                    if(length.x<=0) return 0;
                    (child(doc,node,"chord")>=0 ? lastOnset : cursor)=>vec2 onset;
                    if(child(doc,node,"chord")<0) {
                        onset=>lastOnset;
                        ScoreTime.add(cursor,length)=>cursor;
                    }
                    ScoreTime.add(onset,length)=>vec2 finish;
                    if(!ScoreTime.valid(finish)) return 0;
                    if(ScoreTime.compare(finish,end)>0) finish=>end;
                    if(ScoreTime.compare(finish,bar.span)>0) finish=>bar.span;
                    bar.add(note,staff,voice,onset,length,isRest)=>int index;
                    if(index<0 || !readNotation(doc,node,note,diagnostics)) return 0;
                    child(doc,node,"notations")=>int notations;
                    if(!readLinks(doc,node,part,barIndex,index,note,ties,tieBars,slurs,slurBars,notations,diagnostics))
                        return 0;
                } else if(name=="direction") {
                    if(!readDirection(doc,node,bar,cursor,divisions,diagnostics)) return 0;
                } else if(name=="harmony") {
                    offset(doc,node,cursor,divisions)=>vec2 onset;
                    child(doc,node,"kind")=>int kind;
                    doc.attribute(kind,"text")=>string symbol;
                    if(!symbol.length()) value(doc,child(doc,node,"root"),"root-step")+doc.text(kind)=>symbol;
                    if(!symbol.length() || !room(bar,onset) || !bar.direction(2,0,onset,symbol,0)) return 0;
                } else if(name=="barline") {
                    if(!readBarline(doc,node,bar)) return 0;
                } else warn(diagnostics,"Measure element omitted: "+name);
            }
            if(doc.attribute(barNode,"implicit")=="yes" && end.x>0 &&
               !bar.meter(bar.beats,bar.beatUnit,end)) return 0;
        }
        return part.measures.size()>0;
    }

    fun static int room(ScoreMeasure bar, vec2 at) {
        if(!ScoreTime.valid(at)) return 0;
        if(ScoreTime.compare(at,bar.span)>0) at=>bar.span;
        return 1;
    }

    fun static vec2 offset(MusicXMLDocument doc, int node, vec2 cursor, int divisions) {
        readInt(doc,node,"offset",0)=>int value;
        if(value<0) return ScoreTime.subtract(cursor,ScoreTime.fraction(-value,divisions));
        return ScoreTime.add(cursor,ScoreTime.fraction(value,divisions));
    }

    fun static int readAttributes(MusicXMLDocument doc, int node, ScoreMeasure bar, string diagnostics[]) {
        for(doc.firstChild(node)=>int i; i>=0; doc.nextSibling(i)=>i) {
            doc.name(i)=>string name;
            if(name=="time") {
                readInt(doc,i,"beats",4)=>int count;
                readInt(doc,i,"beat-type",4)=>int unit;
                if(!bar.meter(count,unit,ScoreTime.fraction(4*count,unit))) return 0;
                continue;
            }
            if(name=="divisions" || name=="staves") continue;
            doc.attribute(i,"number")=>string target;
            (target.length() ? integer(target) : 0)=>int staff;
            if(staff<0 || staff>bar.staves) return 0;
            for(1=>int s; s<=bar.staves; s++) {
                if(staff && staff!=s) continue;
                if(name=="key") {
                    if(!bar.key(s,readInt(doc,i,"fifths",0),value(doc,i,"mode"))) return 0;
                } else if(name=="clef") {
                    if(!bar.clef(s,value(doc,i,"sign"),readInt(doc,i,"line",0),
                                readInt(doc,i,"clef-octave-change",0))) return 0;
                } else if(name=="transpose") {
                    if(!bar.transpose(s,readInt(doc,i,"diatonic",0),readInt(doc,i,"chromatic",0),
                                     readInt(doc,i,"octave-change",0))) return 0;
                } else { warn(diagnostics,"Attribute omitted: "+name); break; }
            }
        }
        return 1;
    }

    fun static int readPitch(MusicXMLDocument doc, int node, ScoreNote note) {
        child(doc,node,"pitch")=>int pitch;
        value(doc,pitch,"step")=>string letter;
        if(letter.length()!=1) return 0;
        "CDEFGAB".find(letter)=>int step;
        value(doc,pitch,"alter")=>string alter;
        readInt(doc,pitch,"octave",-1)=>int octave;
        return octave>=0 && note.pitch(step,octave,(alter.length() ? decimal(alter) : 0.0),
                                       value(doc,node,"accidental"));
    }

    fun static int readNotation(MusicXMLDocument doc, int node, ScoreNote note, string diagnostics[]) {
        typeIndex(value(doc,node,"type"))=>int type;
        if(type) {
            int dots;
            for(doc.firstChild(node)=>int i; i>=0; doc.nextSibling(i)=>i) if(doc.name(i)=="dot") dots++;
            child(doc,node,"time-modification")=>int tuplet;
            if(!note.rhythm(type,dots,readInt(doc,tuplet,"actual-notes",1),
                            readInt(doc,tuplet,"normal-notes",1))) return 0;
        }
        child(doc,node,"notations")=>int marks;
        for(doc.firstChild(marks)=>int i; i>=0; doc.nextSibling(i)=>i) {
            doc.name(i)=>string name;
            -1=>int kind;
            if(name=="dynamics") 0=>kind;
            else if(name=="articulations") 1=>kind;
            else if(name=="ornaments") 2=>kind;
            if(kind>=0) {
                for(doc.firstChild(i)=>int j; j>=0; doc.nextSibling(j)=>j)
                    if(!note.expression(kind,(doc.name(j).find("other-")==0 ? doc.text(j) : doc.name(j)))) return 0;
            } else if(name!="tied" && name!="slur") warn(diagnostics,"Notation omitted: "+name);
        }
        for(doc.firstChild(node)=>int i; i>=0; doc.nextSibling(i)=>i) {
            doc.name(i)=>string name;
            if(name!="lyric") {
                if(name!="pitch" && name!="rest" && name!="duration" && name!="chord" &&
                   name!="voice" && name!="type" && name!="staff" && name!="dot" &&
                   name!="accidental" && name!="time-modification" && name!="notations" && name!="tie")
                    warn(diagnostics,"Note element omitted: "+name);
                continue;
            }
            doc.attribute(i,"number")=>string number;
            value(doc,i,"syllabic")=>string syllabic;
            if(!note.lyric((number.length() ? integer(number) : 1),value(doc,i,"text"),
                           (syllabic.length() ? syllabic : "single"))) return 0;
        }
        return 1;
    }

    fun static int readLinks(MusicXMLDocument doc, int node, ScorePart part, int bar, int index, ScoreNote note,
                             int ties[], int tieBars[], int slurs[], int slurBars[], int marks, string diagnostics[]) {
        Std.itoa(note.staff)+":"+Std.itoa(note.voice)+":"+Std.itoa(note.step)+":"+
            Std.itoa(note.octave)+":"+Std.ftoa(note.alter,6)=>string pitch;
        int tieStart, tieStop;
        for(doc.firstChild(node)=>int i; i>=0; doc.nextSibling(i)=>i) {
            if(doc.name(i)!="tie") continue;
            if(doc.attribute(i,"type")=="start") 1=>tieStart;
            if(doc.attribute(i,"type")=="stop") 1=>tieStop;
        }
        if(tieStop) {
            if(!ties[pitch] || !part.link(0,1,tieBars[pitch],ties[pitch]-1,bar,index))
                warn(diagnostics,"Unmatched or incompatible tie");
            0=>ties[pitch];
        }
        if(tieStart) { index+1=>ties[pitch]; bar=>tieBars[pitch]; }
        for(doc.firstChild(marks)=>int i; i>=0; doc.nextSibling(i)=>i) {
            if(doc.name(i)!="slur") continue;
            doc.attribute(i,"number")=>string key;
            if(!key.length()) "1"=>key;
            if(doc.attribute(i,"type")=="start") { index+1=>slurs[key]; bar=>slurBars[key]; }
            else if(doc.attribute(i,"type")=="stop") {
                if(!slurs[key] || !part.link(1,integer(key),slurBars[key],slurs[key]-1,bar,index))
                    warn(diagnostics,"Unmatched or incompatible slur");
                0=>slurs[key];
            }
        }
        return 1;
    }

    fun static int readDirection(MusicXMLDocument doc, int node, ScoreMeasure bar, vec2 cursor,
                                 int divisions, string diagnostics[]) {
        offset(doc,node,cursor,divisions)=>vec2 at;
        if(!room(bar,at)) return 0;
        readInt(doc,node,"staff",0)=>int staff;
        child(doc,node,"sound")=>int sound;
        doc.attribute(sound,"tempo")=>string tempo;
        if(tempo.length() && !bar.direction(0,staff,at,"",decimal(tempo))) return 0;
        doc.attribute(sound,"coda")=>string coda;
        doc.attribute(sound,"segno")=>string segno;
        if(coda.length() || segno.length())
            if(!bar.navigation((coda.length() ? coda : bar.coda),(segno.length() ? segno : bar.segno))) return 0;
        doc.attribute(sound,"dalsegno")=>string ds;
        doc.attribute(sound,"tocoda")=>string target;
        doc.attribute(sound,"dacapo")=>string dc;
        doc.attribute(sound,"fine")=>string fine;
        if(ds.length() || target.length() || dc.length() || fine.length()) {
            if(!bar.jumps((ds.length() ? ds : bar.dalSegno),(target.length() ? target : bar.toCoda),
                          (dc=="yes" || bar.daCapo),(fine.length()>0 || bar.fine))) return 0;
        }
        if(doc.attribute(sound,"damper-pedal").length() &&
           !bar.direction(5,staff,at,"64",(doc.attribute(sound,"damper-pedal")=="yes" ? 127 : 0))) return 0;
        for(doc.firstChild(node)=>int type; type>=0; doc.nextSibling(type)=>type) {
            if(doc.name(type)!="direction-type") continue;
            for(doc.firstChild(type)=>int i; i>=0; doc.nextSibling(i)=>i) {
                doc.name(i)=>string name;
                if(name=="words") {
                    if(doc.text(i)!=" " && !bar.direction(3,staff,at,doc.text(i),0)) return 0;
                } else if(name=="dynamics") {
                    for(doc.firstChild(i)=>int j; j>=0; doc.nextSibling(j)=>j)
                        if(!bar.direction(4,staff,at,(doc.name(j)=="other-dynamics" ? doc.text(j) : doc.name(j)),0)) return 0;
                } else if(name=="coda") bar.navigation(doc.attribute(i,"id"),bar.segno);
                else if(name=="segno") bar.navigation(bar.coda,doc.attribute(i,"id"));
                else warn(diagnostics,"Direction omitted: "+name);
            }
        }
        return 1;
    }

    fun static int readBarline(MusicXMLDocument doc, int node, ScoreMeasure bar) {
        child(doc,node,"repeat")=>int repeated;
        if(repeated>=0) {
            if(doc.attribute(repeated,"direction")=="forward") {
                if(!bar.repeats(1,bar.backwardRepeat)) return 0;
            } else {
                doc.attribute(repeated,"times")=>string times;
                if(!bar.repeats(bar.forwardRepeat,(times.length() ? integer(times) : 2))) return 0;
            }
        }
        child(doc,node,"ending")=>int ending;
        if(ending<0) return 1;
        doc.attribute(ending,"type")=>string type;
        doc.attribute(ending,"number")=>string list;
        int numbers[0];
        0=>int start;
        for(0=>int i; i<=list.length(); i++) {
            if(i<list.length() && list.charAt(i)!=44) continue;
            list.substring(start,i-start)=>string field;
            while(field.length() && field.charAt(0)==32) field.substring(1)=>field;
            numbers << integer(field);
            i+1=>start;
        }
        return bar.ending((type=="start" ? 1 : (type=="stop" ? 2 : 3)),numbers);
    }
    fun static string escaped(string input) {
        ""=>string output;
        for(0=>int i; i<input.length(); i++) {
            input.substring(i,1)=>string c;
            if(c=="&") "&amp;" +=> output;
            else if(c=="<") "&lt;" +=> output;
            else if(c==">") "&gt;" +=> output;
            else if(c=="'") "&apos;" +=> output;
            else c +=> output;
        }
        return output;
    }

    fun static string element(string tag, string text) {
        return "<"+tag+">"+escaped(text)+"</"+tag+">";
    }

    fun static string num(string tag, int value) { return element(tag,Std.itoa(value)); }

    fun static int lcm(int from, vec2 value) {
        if(!ScoreTime.valid(value)) return -1;
        from=>int a;
        value.y $ int=>int b;
        while(b>0) { a%b=>int v; b=>a; v=>b; }
        from/a*(value.y $ int)=>int result;
        return (result<=1000000 ? result : -1);
    }

    fun static int units(vec2 value, int divisions) {
        return (value.x $ int)*(divisions/(value.y $ int));
    }

    fun static int write(MusicScore score, MusicXMLDocument doc, int form,
                         string metadata[], string diagnostics[]) {
        if(score==null || doc==null || metadata==null || diagnostics==null ||
           !score.parts.size() || (form!=1 && form!=2)) return 0;
        "<?xml version='1.0' encoding='UTF-8'?><score-partwise version='4.0'>"=>string xml;
        if(metadata.size()>0 && metadata[0].length()) "<work>"+element("work-title",metadata[0])+"</work>" +=> xml;
        if(metadata.size()>1 && metadata[1].length()) element("movement-title",metadata[1]) +=> xml;
        "<part-list>" +=> xml;
        for(0=>int i; i<score.parts.size(); i++) {
            for(0=>int group; group<score.groupNames.size(); group++)
                if(score.groupFirst[group]==i)
                    "<part-group type='start' number='"+Std.itoa(group+1)+"'>"+
                       element("group-name",score.groupNames[group])+"</part-group>" +=> xml;
            score.parts[i] @=> ScorePart part;
            if(part==null || !part.measures.size()) return 0;
            "<score-part id='"+escaped(part.id)+"'>"+element("part-name",part.name) +=> xml;
            if(part.instruments[0].length() || part.programs[0]>=0 || part.midiChannel>=0) {
                escaped(part.id)+"-I1"=>string id;
                "<score-instrument id='"+id+"'>"+element("instrument-name",part.instruments[0])+
                    "</score-instrument>" +=> xml;
                if(part.midiChannel>=0 || part.programs[0]>=0) {
                    "<midi-instrument id='"+id+"'>" +=> xml;
                    if(part.midiChannel>=0) num("midi-channel",part.midiChannel+1) +=> xml;
                    if(part.programs[0]>=0) num("midi-program",part.programs[0]+1) +=> xml;
                    "</midi-instrument>" +=> xml;
                }
            }
            for(1=>int staff; staff<part.staves; staff++)
                if(part.instruments[staff].length() || part.programs[staff]>=0)
                    warn(diagnostics,"Additional staff instrument omitted");
            "</score-part>" +=> xml;
            for(score.groupNames.size()-1=>int group; group>=0; group--)
                if(score.groupLast[group]==i+1)
                    "<part-group type='stop' number='"+Std.itoa(group+1)+"'/>" +=> xml;
        }
        "</part-list>" +=> xml;
        for(auto part : score.parts) {
            "<part id='"+escaped(part.id)+"'>" +=> xml;
            for(0=>int i; i<part.measures.size(); i++) {
                writeBar(part,i,(i==0 ? score.initialBpm : 0.0),diagnostics)=>string bar;
                if(!bar.length() || xml.length()+bar.length()>8000000) return 0;
                bar +=> xml;
            }
            "</part>" +=> xml;
        }
        "</score-partwise>" +=> xml;
        MusicXMLDocument staged;
        return staged.parse(xml) && staged.convert(form) && doc.parse(staged.xml());
    }

    fun static string writeBar(ScorePart part, int index, float initialBpm, string diagnostics[]) {
        part.measures[index] @=> ScoreMeasure bar;
        lcm(1,bar.span)=>int divisions;
        for(auto note : bar.notes) {
            if(!note.rest && note.octave<0) {
                warn(diagnostics,"Pitch octave outside MusicXML range");
                return "";
            }
            lcm(divisions,note.onset)=>divisions;
            lcm(divisions,note.length)=>divisions;
            if(divisions<1) return "";
        }
        for(auto mark : bar.directions) {
            lcm(divisions,mark.onset)=>divisions;
            if(divisions<1) return "";
        }
        if(divisions<1) return "";
        "<measure number='"+escaped(bar.number)+"'"=>string xml;
        if(ScoreTime.compare(bar.span,ScoreTime.fraction(4*bar.beats,bar.beatUnit))!=0) " implicit='yes'" +=> xml;
        "><attributes>"+num("divisions",divisions) +=> xml;
        for(0=>int staff; staff<bar.staves; staff++) {
            "<key number='"+Std.itoa(staff+1)+"'>"+num("fifths",bar.fifths[staff]) +=> xml;
            if(bar.modes[staff].length()) element("mode",bar.modes[staff]) +=> xml;
            "</key>" +=> xml;
        }
        "<time>"+num("beats",bar.beats)+num("beat-type",bar.beatUnit)+"</time>"+
            num("staves",bar.staves) +=> xml;
        for(0=>int staff; staff<bar.staves; staff++) {
            if(!bar.clefs[staff].length()) continue;
            "<clef number='"+Std.itoa(staff+1)+"'>"+element("sign",bar.clefs[staff]) +=> xml;
            if(bar.clefLines[staff]) num("line",bar.clefLines[staff]) +=> xml;
            if(bar.clefOctaves[staff]) num("clef-octave-change",bar.clefOctaves[staff]) +=> xml;
            "</clef>" +=> xml;
        }
        for(0=>int staff; staff<bar.staves; staff++)
            if(bar.diatonic[staff] || bar.chromatic[staff] || bar.transpositionOctaves[staff])
                "<transpose number='"+Std.itoa(staff+1)+"'>"+num("diatonic",bar.diatonic[staff])+
                    num("chromatic",bar.chromatic[staff])+num("octave-change",bar.transpositionOctaves[staff])+
                    "</transpose>" +=> xml;
        "</attributes>" +=> xml;
        if(bar.forwardRepeat || bar.endingNumbers.size()) {
            "<barline location='left'>"+writeEnding(bar.endingNumbers,"start") +=> xml;
            if(bar.forwardRepeat) "<repeat direction='forward'/>" +=> xml;
            "</barline>" +=> xml;
        }
        for(auto mark : bar.directions)
            if(mark.kind==0 && mark.onset.x==0) 0.0=>initialBpm;
        if(initialBpm>0) "<direction><direction-type><words> </words></direction-type><sound tempo='"+
                          Std.ftoa(initialBpm,6)+"'/></direction>" +=> xml;
        if(bar.coda.length()) "<direction><direction-type><coda id='"+escaped(bar.coda)+"'/></direction-type></direction>" +=> xml;
        if(bar.segno.length()) "<direction><direction-type><segno id='"+escaped(bar.segno)+"'/></direction-type></direction>" +=> xml;
        for(auto mark : bar.directions) {
            units(mark.onset,divisions)=>int at;
            if(mark.kind==2) {
                if(!mark.text.length() || "CDEFGAB".find(mark.text.substring(0,1))<0) {
                    warn(diagnostics,"Harmony symbol omitted: "+mark.text);
                    continue;
                }
                "<harmony><root>"+element("root-step",mark.text.substring(0,1))+"</root>"+
                   "<kind text='"+escaped(mark.text)+"'>other</kind>"+num("offset",at)+"</harmony>" +=> xml;
                continue;
            }
            if(mark.kind==5 && mark.text!="64") {
                warn(diagnostics,"Controller omitted from XML: "+mark.text);
                continue;
            }
            "<direction><direction-type>" +=> xml;
            if(mark.kind==4) "<dynamics>"+element("other-dynamics",mark.text)+"</dynamics>" +=> xml;
            else if(mark.kind==1 || mark.kind==3) {
                if(mark.kind==1) warn(diagnostics,"Agogic marking exported as words");
                element("words",mark.text) +=> xml;
            }
            else "<words> </words>" +=> xml;
            "</direction-type>"+num("offset",at) +=> xml;
            if(mark.staff) num("staff",mark.staff) +=> xml;
            if(mark.kind==0) "<sound tempo='"+Std.ftoa(mark.value,6)+"'/>" +=> xml;
            if(mark.kind==5) "<sound damper-pedal='"+(mark.value>=64 ? "yes" : "no")+"'/>" +=> xml;
            "</direction>" +=> xml;
        }
        if(bar.dalSegno.length() || bar.toCoda.length() || bar.daCapo || bar.fine) {
            "<direction><direction-type><words> </words></direction-type>"+
                num("offset",units(bar.span,divisions))+"<sound" +=> xml;
            if(bar.dalSegno.length()) " dalsegno='"+escaped(bar.dalSegno)+"'" +=> xml;
            if(bar.toCoda.length()) " tocoda='"+escaped(bar.toCoda)+"'" +=> xml;
            if(bar.daCapo) " dacapo='yes'" +=> xml;
            if(bar.fine) " fine='yes'" +=> xml;
            "/></direction>" +=> xml;
        }
        0=>int cursor;
        for(1=>int staff; staff<=bar.staves; staff++) {
            int voices[0];
            int seen[257];
            for(auto note : bar.notes)
                if(note.staff==staff && !seen[note.voice]) {
                    voices << note.voice;
                    1=>seen[note.voice];
                }
            for(auto voice : voices) {
                for(auto note : bar.voiceNotes(staff,voice)) {
                    units(note.onset,divisions)=>int at;
                    if(!note.chord) {
                        if(at<cursor) "<backup>"+num("duration",cursor-at)+"</backup>" +=> xml;
                        if(at>cursor) "<forward>"+num("duration",at-cursor)+"</forward>" +=> xml;
                        at+units(note.length,divisions)=>cursor;
                    }
                    writeNote(part,index,note,divisions,diagnostics) +=> xml;
                }
            }
        }
        units(bar.span,divisions)=>int total;
        if(cursor<total) "<forward>"+num("duration",total-cursor)+"</forward>" +=> xml;
        if(bar.backwardRepeat || bar.endingStopNumbers.size()) {
            "<barline location='right'>"+
                writeEnding(bar.endingStopNumbers,(bar.endingType==3 ? "discontinue" : "stop")) +=> xml;
            if(bar.backwardRepeat) "<repeat direction='backward' times='"+Std.itoa(bar.backwardRepeat)+"'/>" +=> xml;
            "</barline>" +=> xml;
        }
        return xml+"</measure>";
    }

    fun static string writeEnding(int numbers[], string type) {
        if(!numbers.size()) return "";
        Std.itoa(numbers[0])=>string list;
        for(1=>int i; i<numbers.size(); i++) ","+Std.itoa(numbers[i]) +=> list;
        return "<ending number='"+list+"' type='"+type+"'/>";
    }

    fun static string writeNote(ScorePart part, int bar, ScoreNote note, int divisions, string diagnostics[]) {
        "<note>"=>string xml;
        if(note.chord) "<chord/>" +=> xml;
        if(note.rest) "<rest/>" +=> xml;
        else {
            "<pitch>"+element("step","CDEFGAB".substring(note.step,1)) +=> xml;
            if(note.alter) element("alter",Std.ftoa(note.alter,6)) +=> xml;
            num("octave",note.octave)+"</pitch>" +=> xml;
        }
        num("duration",units(note.length,divisions)) +=> xml;
        ""=>string links;
        for(auto link : part.links) {
            ""=>string type;
            if(link.toMeasure==bar && part.at(bar,link.toNote)==note) "stop"=>type;
            else if(link.fromMeasure==bar && part.at(bar,link.fromNote)==note) "start"=>type;
            if(!type.length()) continue;
            if(link.kind==0) {
                "<tie type='"+type+"'/>" +=> xml;
                "<tied type='"+type+"'/>" +=> links;
            } else "<slur number='"+Std.itoa(link.number)+"' type='"+type+"'/>" +=> links;
        }
        num("voice",note.voice) +=> xml;
        ["whole","half","quarter","eighth","16th","32nd","64th","128th","256th","512th","1024th"] @=> string types[];
        for(0=>int i; i<types.size(); i++)
            if(note.noteType==(1<<i)) element("type",types[i]) +=> xml;
        repeat(note.dots) "<dot/>" +=> xml;
        if(note.accidental.length()) element("accidental",note.accidental) +=> xml;
        if(note.actualNotes>0 && note.normalNotes>0 && note.actualNotes!=note.normalNotes)
            "<time-modification>"+num("actual-notes",note.actualNotes)+num("normal-notes",note.normalNotes)+
                "</time-modification>" +=> xml;
        num("staff",note.staff) +=> xml;
        if(note.dynamics.size()) {
            "<dynamics>" +=> links;
            for(auto mark : note.dynamics) element("other-dynamics",mark) +=> links;
            "</dynamics>" +=> links;
        }
        if(note.articulations.size()) {
            "<articulations>" +=> links;
            for(auto mark : note.articulations) element("other-articulation",mark) +=> links;
            "</articulations>" +=> links;
        }
        if(note.ornaments.size()) {
            "<ornaments>" +=> links;
            for(auto mark : note.ornaments) element("other-ornament",mark) +=> links;
            "</ornaments>" +=> links;
        }
        if(links.length()) "<notations>"+links+"</notations>" +=> xml;
        for(0=>int i; i<note.lyrics.size(); i++)
            "<lyric number='"+Std.itoa(note.verses[i])+"'>"+element("syllabic",note.syllabics[i])+
                element("text",note.lyrics[i])+"</lyric>" +=> xml;
        if(note.velocity>0) warn(diagnostics,"MIDI velocity omitted from XML");
        return xml+"</note>";
    }
}
