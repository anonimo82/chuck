@import "./ScoreMeasure.ck";
@import "./ScoreLink.ck";

public class ScorePart {
    string id;
    string name;
    int staves;
    -1=>int midiChannel;
    string instruments[0];
    int programs[0];
    ScoreMeasure @ measures[0];
    ScoreLink @ links[0];

    fun int setup(string identifier, string label, int count) {
        if(staves || identifier==null || !identifier.length() || identifier.length()>128 ||
           label==null || label.length()>128 || count<1 || count>32) return 0;
        identifier=>id;
        label=>name;
        count=>staves;
        repeat(count) { instruments << ""; programs << -1; }
        return 1;
    }

    fun int instrument(int staff, string label, int program) {
        if(staff<1 || staff>staves || label==null || label.length()>128 || program< -1 || program>127)
            return 0;
        label=>instruments[staff-1];
        program=>programs[staff-1];
        return 1;
    }

    fun ScoreMeasure measure(string label) {
        if(!staves || measures.size()>=4096) return null;
        ScoreMeasure item;
        if(!item.setup(label,staves)) return null;
        if(measures.size()) {
            measures[measures.size()-1] @=> ScoreMeasure prev;
            item.meter(prev.beats,prev.beatUnit,ScoreTime.fraction(4*prev.beats,prev.beatUnit));
            for(0=>int i; i<staves; i++) {
                item.key(i+1,prev.fifths[i],prev.modes[i]);
                if(prev.clefs[i].length())
                    item.clef(i+1,prev.clefs[i],prev.clefLines[i],prev.clefOctaves[i]);
                item.transpose(i+1,prev.diatonic[i],prev.chromatic[i],prev.transpositionOctaves[i]);
            }
        }
        measures << item;
        return item;
    }

    fun ScoreNote at(int measure, int index) {
        if(measure<0 || measure>=measures.size() || index<0 || index>=measures[measure].notes.size())
            return null;
        return measures[measure].notes[index];
    }

    // Link kinds 0 tie, 1 slur. Slurs have a caller-supplied number.
    fun int link(int kind, int number, int barA, int noteA, int barB, int noteB) {
        if(kind<0 || kind>1 || number<1 || number>128 || links.size()>=16384 || barB<barA)
            return 0;
        at(barA,noteA) @=> ScoreNote first;
        at(barB,noteB) @=> ScoreNote last;
        if(first==null || last==null || first.rest || last.rest ||
           (barA==barB && ScoreTime.compare(first.onset,last.onset)>=0)) return 0;
        if(kind==0) {
            if(first.step!=last.step || first.octave!=last.octave || first.alter!=last.alter ||
               first.staff!=last.staff || first.voice!=last.voice) return 0;
            ScoreTime.add(first.onset,first.length)=>vec2 finish;
            if(barA==barB) {
                if(ScoreTime.compare(finish,last.onset)!=0) return 0;
            } else if(barB!=barA+1 || last.onset.x!=0 ||
                      ScoreTime.compare(finish,measures[barA].span)!=0) return 0;
        }
        for(auto existing : links) {
            if(existing.kind!=kind) continue;
            (existing.fromMeasure==barA && existing.fromNote==noteA)=>int sameStart;
            (existing.toMeasure==barB && existing.toNote==noteB)=>int sameEnd;
            if(kind==0 && (sameStart || sameEnd)) return 0;
            if(kind==1 && existing.number==number && sameStart && sameEnd) return 0;
        }
        ScoreLink item;
        kind=>item.kind;
        number=>item.number;
        barA=>item.fromMeasure;
        noteA=>item.fromNote;
        barB=>item.toMeasure;
        noteB=>item.toNote;
        links << item;
        return 1;
    }

    fun int replaceNote(int bar, int index, ScoreNote replacement, int staff, int voice,
                        vec2 onset, vec2 length, int isRest) {
        at(bar,index) @=> ScoreNote original;
        if(original==null || replacement==null || replacement.staff!=0 ||
           (!isRest && !replacement.pitched)) return 0;
        for(auto link : links)
            if((link.fromMeasure==bar && link.fromNote==index) ||
               (link.toMeasure==bar && link.toNote==index)) return 0;
        measures[bar] @=> ScoreMeasure measure;
        if(!measure.fits(index,staff,voice,onset,length,isRest)) return 0;
        measure.place(replacement,staff,voice,onset,length,isRest);
        replacement @=> measure.notes[index];
        measure.refreshChords(original.staff,original.voice,original.onset);
        measure.refreshChords(staff,voice,onset);
        0=>original.staff=>original.chord;
        return 1;
    }

    fun int removeNote(int bar, int index) {
        at(bar,index) @=> ScoreNote removed;
        if(removed==null) return 0;
        measures[bar] @=> ScoreMeasure measure;
        measure.notes.erase(index);
        measure.refreshChords(removed.staff,removed.voice,removed.onset);
        0=>removed.staff=>removed.chord;
        for(links.size()-1=>int i; i>=0; i--) {
            links[i] @=> ScoreLink link;
            if((link.fromMeasure==bar && link.fromNote==index) ||
               (link.toMeasure==bar && link.toNote==index)) links.erase(i);
            else {
                if(link.fromMeasure==bar && link.fromNote>index) link.fromNote--;
                if(link.toMeasure==bar && link.toNote>index) link.toNote--;
            }
        }
        return 1;
    }

    fun float secondsAt(int bar, vec2 onset, float defaultBpm) {
        if(bar<0 || bar>=measures.size() || !ScoreTime.valid(onset) ||
           !(defaultBpm>=1 && defaultBpm<=1000) ||
           ScoreTime.compare(onset,measures[bar].span)>0) return -1.0;
        defaultBpm=>float bpm;
        0.0=>float elapsed;
        for(0=>int i; i<=bar; i++) {
            measures[i] @=> ScoreMeasure current;
            (i==bar ? onset : current.span)=>vec2 limit;
            0.0=>float previous;
            for(auto mark : current.directions) {
                if(ScoreTime.compare(mark.onset,limit)>0) break;
                if(mark.kind!=0) continue;
                mark.onset.x/mark.onset.y=>float position;
                (position-previous)*60.0/bpm +=> elapsed;
                position=>previous;
                mark.value=>bpm;
            }
            (limit.x/limit.y-previous)*60.0/bpm +=> elapsed;
        }
        return elapsed;
    }
}
