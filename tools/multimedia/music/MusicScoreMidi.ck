@import "./MusicScore.ck";
@import "./ScoreMidiPolicy.ck";
@import "../midi/MediaMusicalTime.ck";

public class MusicScoreMidi {
    fun static void warnOnce(string diagnostics[], string message) {
        if(diagnostics.size()>=256) return;
        for(auto existing : diagnostics) if(existing==message) return;
        diagnostics << message;
    }

    fun static int control(int number) {
        return number==1 || number==7 || number==10 || number==11 || number==64;
    }

    fun static int ticks(vec2 value, int ppq) {
        if(!ScoreTime.valid(value) || ppq<1 || ppq>32767) return -1;
        return Math.round(value.x*ppq/value.y) $ int;
    }

    fun static int position(int starts[], int tick) {
        for(starts.size()-2=>int i; i>=0; i--) if(tick>=starts[i]) return i;
        return 0;
    }

    fun static MusicScore fromMidi(MidiSequence input, int grid, float strength, string diagnostics[]) {
        if(input==null || input.tracks()<1 || input.tracks()>64 || diagnostics==null ||
           grid<0 || grid>268435455 || !(strength>=0 && strength<=1)) return null;
        MidiSequence source;
        if(!source.copyFrom(input)) return null;
        MediaMusicalTime map;
        if(!map.load(source)) return null;
        int maximum;
        for(0=>int track; track<source.tracks(); track++) {
            if(source.events(track)>65536 || source.notes(track)<0 ||
               source.notes(track)>4096) return null;
            if(grid && !source.quantize(track,grid,strength)) return null;
            if(source.events(track)>0)
                Math.max(maximum,source.tickAt(track,source.events(track)-1)) $ int=>maximum;
        }
        int starts[0];
        starts << 0;
        for(1=>int bar; starts[starts.size()-1]<maximum; bar++) {
            if(bar>4096) return null;
            map.tickAtBar(bar,0)=>float boundary;
            if(boundary<0 || boundary!=Math.floor(boundary)) return null;
            starts << (boundary $ int);
        }
        if(starts.size()<2) return null;
        MusicScore result;
        for(0=>int track; track<source.tracks(); track++) {
            int fields[5], channels[16];
            source.notes(track)=>int count;
            for(0=>int n; n<count; n++) {
                if(!source.noteData(track,n,fields)) return null;
                1=>channels[fields[2]];
            }
            for(0=>int channel; channel<16; channel++) {
                if(!channels[channel]) continue;
                if(!importPart(result,source,track,channel,map,starts,diagnostics)) return null;
            }
        }
        if(!result.parts.size()) return null;
        return result;
    }

    fun static int importPart(MusicScore score, MidiSequence source, int track, int channel,
                              MediaMusicalTime map, int starts[], string diagnostics[]) {
        score.part("P"+Std.itoa(score.parts.size()+1),"Track "+Std.itoa(track+1),1) @=> ScorePart part;
        if(part==null) return 0;
        channel=>part.midiChannel;
        for(0=>int i; i<starts.size()-1; i++) {
            part.measure(Std.itoa(i+1)) @=> ScoreMeasure bar;
            if(bar==null) return 0;
            map.meters[map.indexAtTick(starts[i])]=>vec4 meter;
            if(!bar.meter(meter.z $ int,meter.w $ int,ScoreTime.fraction(starts[i+1]-starts[i],map.ppq))) return 0;
        }
        for(auto entry : map.tempos) {
            if(entry.x>=starts[starts.size()-1]) continue;
            position(starts,entry.x $ int)=>int at;
            if(!part.measures[at].direction(0,0,ScoreTime.fraction((entry.x $ int)-starts[at],map.ppq),
                                           "",60.0/(entry.z*map.ppq))) return 0;
        }
        int keyAt[starts.size()-1], hasKey[starts.size()-1];
        string modeAt[starts.size()-1];
        for(0=>int i; i<source.events(0); i++) {
            if(source.byteAt(0,i,0)!=255 || source.byteAt(0,i,1)!=89 || source.sizeAt(0,i)!=5) continue;
            source.tickAt(0,i)=>int tick;
            if(tick>=starts[starts.size()-1]) continue;
            position(starts,tick)=>int at;
            source.byteAt(0,i,3)=>int fifths;
            if(fifths>127) 256 -=> fifths;
            fifths=>keyAt[at];
            1=>hasKey[at];
            (source.byteAt(0,i,4)==1 ? "minor" : "major")=>modeAt[at];
            if(tick!=starts[at] && diagnostics.size()<256)
                diagnostics << "Key signature moved to measure start";
        }
        0=>int currentKey;
        ""=>string currentMode;
        for(0=>int i; i<keyAt.size(); i++) {
            if(hasKey[i]) { keyAt[i]=>currentKey; modeAt[i]=>currentMode; }
            if(!part.measures[i].key(1,currentKey,currentMode)) return 0;
        }
        for(0=>int i; i<source.events(track); i++) {
            source.byteAt(track,i,0)=>int status;
            source.tickAt(track,i)=>int tick;
            if((status&15)!=channel || tick>=starts[starts.size()-1]) continue;
            if((status&240)==192) {
                if(part.programs[0]<0) part.instrument(1,"MIDI",source.byteAt(track,i,1));
                else if(diagnostics.size()<256) diagnostics << "Later program change omitted";
            } else if((status&240)==176) {
                source.byteAt(track,i,1)=>int cc;
                position(starts,tick)=>int at;
                if(control(cc)) {
                    if(!part.measures[at].direction(5,1,ScoreTime.fraction(tick-starts[at],map.ppq),
                        Std.itoa(cc),source.byteAt(track,i,2))) return 0;
                } else if(diagnostics.size()<256) diagnostics << "Unsupported MIDI controller "+Std.itoa(cc);
            } else if((status&240)>=160 && (status&240)<=224 && diagnostics.size()<256)
                diagnostics << "Unsupported MIDI expression event";
        }
        int voiceStarts[0], voiceEnds[0];
        int fields[5];
        [0,0,1,1,2,3,3,4,4,5,5,6] @=> int steps[];
        [0,1,0,1,0,0,1,0,1,0,1,0] @=> int alters[];
        [0,1,1,2,2,3,4,4,5,5,6,6] @=> int flats[];
        [0,-1,0,-1,0,0,-1,0,-1,0,-1,0] @=> int flatAlters[];
        source.notes(track)=>int count;
        for(0=>int n; n<count; n++) {
            if(!source.noteData(track,n,fields)) return 0;
            if(fields[2]!=channel) continue;
            fields[0]=>int first;
            first+fields[1]=>int end;
            0=>int voice;
            while(voice<voiceEnds.size() && voiceEnds[voice]>first &&
                  (voiceStarts[voice]!=first || voiceEnds[voice]!=end)) voice++;
            if(voice>=256) return 0;
            if(voice==voiceEnds.size()) { voiceEnds << end; voiceStarts << first; }
            else { first=>voiceStarts[voice]; end=>voiceEnds[voice]; }
            fields[3]+source.transpose()=>int key;
            if(key<0 || key>127) return 0;
            key%12=>int pc;
            (part.measures[position(starts,first)].fifths[0]<0)=>int preferFlats;
            (preferFlats ? flats[pc] : steps[pc])=>int step;
            (preferFlats ? flatAlters[pc] : alters[pc])=>int alter;
            -1=>int prior;
            for(position(starts,first)=>int i; first<end; i++) {
                Math.min(end,starts[i+1]) $ int=>int stop;
                ScoreNote note;
                if(!note.pitch(step,key/12-1,alter,(alter>0 ? "sharp" : (alter<0 ? "flat" : "")))) return 0;
                Math.max(1,Math.min(127,Math.round(fields[4]*source.velocityGain()))) $ int=>note.velocity;
                part.measures[i].add(note,1,voice+1,ScoreTime.fraction(first-starts[i],map.ppq),
                                     ScoreTime.fraction(stop-first,map.ppq),0)=>int index;
                if(index<0 || (prior>=0 && !part.link(0,1,i-1,prior,i,index))) return 0;
                index=>prior;
                stop=>first;
            }
        }
        for(auto bar : part.measures) {
            for(1=>int voice; voice<=voiceEnds.size(); voice++) {
                bar.voiceNotes(1,voice) @=> ScoreNote notes[];
                @(0,1)=>vec2 cursor;
                for(auto note : notes) {
                    if(!restUntil(bar,voice,cursor,note.onset)) return 0;
                    ScoreTime.add(note.onset,note.length)=>vec2 next;
                    if(ScoreTime.compare(next,cursor)>0) next=>cursor;
                }
                if(!restUntil(bar,voice,cursor,bar.span)) return 0;
            }
        }
        return 1;
    }

    fun static int restUntil(ScoreMeasure bar, int voice, vec2 first, vec2 last) {
        if(ScoreTime.compare(first,last)>=0) return 1;
        ScoreTime.subtract(last,first)=>vec2 span;
        ScoreNote rest;
        return bar.add(rest,1,voice,first,span,1)>=0;
    }

    // A caller can supply a full itinerary for explicit coda/segno jumps.
    fun static int[] itinerary(ScorePart part) {
        int order[0];
        int first, pass, recentPass, jumped, codaTaken, steps;
        for(0=>int i; i<part.measures.size();) {
            if(++steps>32768) { order.clear(); return order; }
            part.measures[i] @=> ScoreMeasure bar;
            if(bar.forwardRepeat && pass==0) { i=>first; 1=>pass; }
            (pass>0 ? pass : (recentPass>0 ? recentPass : 1))=>int iteration;
            0=>int skip;
            if(bar.endingNumbers.size()) {
                1=>skip;
                for(auto ending : bar.endingNumbers) if(ending==iteration) 0=>skip;
                while(skip && i+1<part.measures.size() && bar.endingStopNumbers.size()==0 &&
                      bar.backwardRepeat==0) {
                    i++;
                    part.measures[i] @=> bar;
                }
            }
            if(!skip) order << i;
            if(order.size()>16384) { order.clear(); return order; }
            if(!skip && jumped && bar.fine) break;
            if(!skip && !jumped && (bar.daCapo || bar.dalSegno.length())) {
                (bar.daCapo ? 0 : label(part,bar.dalSegno,0))=>int target;
                if(target<0) { order.clear(); return order; }
                1=>jumped;
                0=>pass=>recentPass;
                target=>first=>i;
                continue;
            }
            if(!skip && jumped && !codaTaken && bar.toCoda.length()) {
                label(part,bar.toCoda,1)=>int target;
                if(target<0) { order.clear(); return order; }
                1=>codaTaken;
                0=>pass=>recentPass;
                target=>first=>i;
                continue;
            }
            if(bar.backwardRepeat) {
                if(iteration<bar.backwardRepeat) {
                    iteration+1=>pass;
                    first=>i;
                    continue;
                }
                iteration=>recentPass;
                0=>pass;
                i+1=>first;
            } else if(!bar.endingNumbers.size() && !bar.endingStopNumbers.size() && !pass) 0=>recentPass;
            i++;
        }
        return order;
    }

    fun static int label(ScorePart part, string text, int coda) {
        -1=>int match;
        for(0=>int i; i<part.measures.size(); i++) {
            part.measures[i] @=> ScoreMeasure bar;
            if((coda ? bar.coda : bar.segno)!=text) continue;
            if(match>=0) return -1;
            i=>match;
        }
        return match;
    }

    fun static int toMidi(MusicScore score, MidiSequence result, int ppq, int order[],
                          ScoreMidiPolicy policy, string diagnostics[]) {
        if(score==null || result==null || policy==null || diagnostics==null ||
           !score.parts.size() || score.parts.size()>16 || ppq<1 || ppq>32767 ||
           order==null || !order.size() || order.size()>16384) return 0;
        if(order[0]<0 || order[0]>=score.parts[0].measures.size()) return 0;
        score.initialBpm=>float initial;
        for(auto mark : score.parts[0].measures[order[0]].directions)
            if(mark.kind==0 && mark.onset.x==0) mark.value=>initial;
        MidiSequence staged;
        if(!staged.create(ppq,initial)) return 0;
        for(0=>int i; i<score.parts.size(); i++) {
            score.parts[i] @=> ScorePart part;
            if(part==null) return 0;
            (part.midiChannel>=0 ? part.midiChannel : i)=>int channel;
            if(channel>15 || !writePart(staged,part,i,channel,ppq,order,policy,diagnostics)) return 0;
        }
        return result.copyFrom(staged);
    }

    fun static int writePart(MidiSequence sequence, ScorePart part, int partIndex, int channel,
                             int ppq, int order[], ScoreMidiPolicy policy, string diagnostics[]) {
        sequence.addTrack()=>int track;
        if(track<1) return 0;
        if(part.programs.size() && part.programs[0]>=0 &&
           !sequence.addProgram(track,0,channel,part.programs[0])) return 0;
        for(auto link : part.links)
            if(link.kind==1) warnOnce(diagnostics,"Slurs are not emitted as MIDI events");
        for(1=>int staff; staff<part.staves; staff++)
            if(part.programs[staff]>=0) warnOnce(diagnostics,"Additional staff program omitted in MIDI");
        int start;
        int notesWritten;
        0=>int lastTempo;
        ""=>string dynamic;
        for(0=>int slot; slot<order.size(); slot++) {
            order[slot]=>int barIndex;
            if(barIndex<0 || barIndex>=part.measures.size()) return 0;
            part.measures[barIndex] @=> ScoreMeasure bar;
            ticks(bar.span,ppq)=>int length;
            if(length<1 || start>268435455-length) return 0;
            if(partIndex==0) {
                0=>int power;
                for(bar.beatUnit=>int den; den>1; den/2=>den) power++;
                if(!sequence.addEvent(0,start,[255,88,4,bar.beats,power,24,8])) return 0;
                if(bar.modes[0].length()) {
                    if(bar.fifths[0]< -7 || bar.fifths[0]>7 ||
                       (bar.modes[0]!="major" && bar.modes[0]!="minor")) {
                        if(diagnostics.size()<256) diagnostics << "Key signature omitted in MIDI";
                    } else if(!sequence.addEvent(0,start,[255,89,2,bar.fifths[0]&255,(bar.modes[0]=="minor")]))
                        return 0;
                }
            }
            for(auto mark : bar.directions) {
                start+ticks(mark.onset,ppq)=>int at;
                if(mark.kind==0 && partIndex==0) {
                    if(at>0 && at!=lastTempo && !sequence.addTempo(at,mark.value)) return 0;
                    at=>lastTempo;
                } else if(mark.kind==5) {
                    Std.atoi(mark.text)=>int cc;
                    if(!control(cc) || !sequence.addCC(track,at,channel,cc,mark.value $ int)) return 0;
                } else if(mark.kind>=1 && mark.kind<=3)
                    warnOnce(diagnostics,"Text and harmony markings omitted in MIDI");
            }
            for(0=>int index; index<bar.notes.size(); index++) {
                bar.notes[index] @=> ScoreNote note;
                if(note.lyrics.size()) warnOnce(diagnostics,"Lyric syllables omitted in MIDI");
                if(note.rest) continue;
                int incoming;
                for(auto link : part.links)
                    if(link.kind==0 && link.toMeasure==barIndex && link.toNote==index &&
                       (link.fromMeasure==barIndex || (slot>0 && link.fromMeasure==order[slot-1]))) 1=>incoming;
                if(incoming) continue;
                start+ticks(note.onset,ppq)=>int at;
                ticks(ScoreTime.add(note.onset,note.length),ppq)-ticks(note.onset,ppq)=>int duration;
                barIndex=>int refBar;
                index=>int refNote;
                slot=>int refSlot;
                for(0=>int depth; depth<4096; depth++) {
                    0=>int found;
                    for(auto link : part.links) {
                        if(link.kind!=0 || link.fromMeasure!=refBar || link.fromNote!=refNote) continue;
                        if(link.toMeasure!=refBar) {
                            if(refSlot+1>=order.size() || order[refSlot+1]!=link.toMeasure) break;
                            refSlot++;
                        }
                        part.at(link.toMeasure,link.toNote) @=> ScoreNote target;
                        ticks(ScoreTime.add(target.onset,target.length),ppq)-ticks(target.onset,ppq) +=> duration;
                        link.toMeasure=>refBar;
                        link.toNote=>refNote;
                        1=>found;
                        break;
                    }
                    if(!found) break;
                }
                note.soundingPitch(bar.chromatic[note.staff-1],bar.transpositionOctaves[note.staff-1])=>float pitch;
                Math.round(pitch) $ int=>int key;
                if(pitch!=key && diagnostics.size()<256) diagnostics << "Fractional pitch rounded to a MIDI key";
                dynamic=>string atDynamic;
                for(auto mark : bar.directions)
                    if(mark.kind==4 && (mark.staff==0 || mark.staff==note.staff) &&
                       ScoreTime.compare(mark.onset,note.onset)<=0) mark.text=>atDynamic;
                policy.velocityAt(note,atDynamic)=>int velocity;
                policy.gate(note,duration)=>int gate;
                policy.strokes(note,gate,ppq)=>int strokes;
                if(key<0 || key>127 || gate<1 || gate>duration || strokes<1 ||
                   strokes>gate || strokes>32 || notesWritten+strokes>4096) return 0;
                for(0=>int stroke; stroke<strokes; stroke++) {
                    (stroke%2==1 && key<127 ? key+1 : key)=>int sounding;
                    if(!sequence.addNote(track,at+stroke*gate/strokes,
                        (stroke+1)*gate/strokes-stroke*gate/strokes,channel,sounding,velocity))
                        return 0;
                }
                strokes +=> notesWritten;
            }
            for(auto mark : bar.directions) if(mark.kind==4) mark.text=>dynamic;
            length +=> start;
        }
        // Keep a harmless conductor end marker so trailing silence remains measurable.
        return sequence.addEvent(0,start,[255,6,0]) && sequence.notes(track)>=0;
    }
}
