@import "./ScoreNote.ck";
@import "./ScoreDirection.ck";

public class ScoreMeasure {
    string number;
    int staves;
    4=>int beats;
    4=>int beatUnit;
    @(4,1)=>vec2 span;
    ScoreNote @ notes[0];
    ScoreDirection @ directions[0];
    int fifths[0];
    string modes[0];
    string clefs[0];
    int clefLines[0];
    int clefOctaves[0];
    int diatonic[0];
    int chromatic[0];
    int transpositionOctaves[0];
    int forwardRepeat;
    int backwardRepeat;
    int endingNumbers[0];
    int endingType;
    int endingStopNumbers[0];
    string coda;
    string segno;

    fun int setup(string label, int count) {
        if(label==null || !label.length() || label.length()>128 || count<1 || count>32 ||
           staves) return 0;
        label=>number;
        count=>staves;
        repeat(count) {
            fifths << 0;
            modes << "";
            clefs << "";
            clefLines << 0;
            clefOctaves << 0;
            diatonic << 0;
            chromatic << 0;
            transpositionOctaves << 0;
        }
        return 1;
    }

    fun int meter(int count, int unit, vec2 actualSpan) {
        if(count<1 || count>128 || unit<1 || unit>128 || (unit&(unit-1)) ||
           !ScoreTime.valid(actualSpan) || actualSpan.x<=0) return 0;
        for(auto note : notes)
            if(ScoreTime.compare(ScoreTime.add(note.onset,note.length),actualSpan)>0) return 0;
        for(auto mark : directions)
            if(ScoreTime.compare(mark.onset,actualSpan)>0) return 0;
        count=>beats;
        unit=>beatUnit;
        ScoreTime.fraction(actualSpan.x $ int,actualSpan.y $ int)=>span;
        return 1;
    }

    fun int key(int staff, int count, string mode) {
        if(staff<1 || staff>staves || count< -14 || count>14 || mode==null || mode.length()>32) return 0;
        count=>fifths[staff-1];
        mode=>modes[staff-1];
        return 1;
    }

    fun int clef(int staff, string sign, int line, int octaveShift) {
        if(staff<1 || staff>staves || sign==null || !sign.length() || sign.length()>16 ||
           line<0 || line>8 || octaveShift< -4 || octaveShift>4) return 0;
        sign=>clefs[staff-1];
        line=>clefLines[staff-1];
        octaveShift=>clefOctaves[staff-1];
        return 1;
    }

    fun int transpose(int staff, int diatonicSteps, int semitones, int octaves) {
        if(staff<1 || staff>staves || diatonicSteps< -127 || diatonicSteps>127 ||
           semitones< -127 || semitones>127 || octaves< -8 || octaves>8) return 0;
        diatonicSteps=>diatonic[staff-1];
        semitones=>chromatic[staff-1];
        octaves=>transpositionOctaves[staff-1];
        return 1;
    }

    fun int add(ScoreNote note, int staff, int voice, vec2 onset, vec2 length, int isRest) {
        if(note==null || staff<1 || staff>staves || voice<1 || voice>256 ||
           (isRest!=0 && isRest!=1) || !ScoreTime.valid(onset) || !ScoreTime.valid(length) ||
           length.x==0 || notes.size()>=4096 || note.staff!=0 || (!isRest && !note.pitched)) return -1;
        ScoreTime.add(onset,length)=>vec2 finish;
        if(finish.x<0 || ScoreTime.compare(finish,span)>0) return -1;
        int chordMember;
        for(auto item : notes) {
            if(item.staff!=staff || item.voice!=voice) continue;
            if(ScoreTime.compare(onset,item.onset)==0 && !isRest && !item.rest) {
                1=>chordMember;
                continue;
            }
            if(ScoreTime.compare(onset,ScoreTime.add(item.onset,item.length))<0 &&
               ScoreTime.compare(item.onset,finish)<0) return -1;
        }
        ScoreTime.fraction(onset.x $ int,onset.y $ int)=>note.onset;
        ScoreTime.fraction(length.x $ int,length.y $ int)=>note.length;
        staff=>note.staff;
        voice=>note.voice;
        isRest=>note.rest;
        chordMember=>note.chord;
        notes << note;
        return notes.size()-1;
    }

    fun ScoreNote[] voiceNotes(int staff, int voice) {
        ScoreNote @ selected[0];
        if(staff<1 || staff>staves || voice<1 || voice>256) return selected;
        for(auto note : notes) {
            if(note.staff!=staff || note.voice!=voice) continue;
            selected << note;
            selected.size()-1=>int i;
            while(i>0 && ScoreTime.compare(selected[i-1].onset,note.onset)>0) {
                selected[i-1] @=> selected[i];
                i--;
            }
            note @=> selected[i];
        }
        return selected;
    }

    // 0 tempo BPM, 1 agogic text, 2 harmony symbol, 3 general text, 4 dynamic.
    fun int direction(int kind, int staff, vec2 onset, string text, float value) {
        if(kind<0 || kind>4 || staff<0 || staff>staves || !ScoreTime.valid(onset) ||
           ScoreTime.compare(onset,span)>0 || directions.size()>=4096 || text==null ||
           text.length()>4096 || (kind==0 && !(value>=1 && value<=1000)) ||
           (kind!=0 && (!text.length() || value!=0))) return 0;
        if(kind==0)
            for(auto mark : directions)
                if(mark.kind==0 && ScoreTime.compare(mark.onset,onset)==0) return 0;
        ScoreDirection mark;
        kind=>mark.kind;
        staff=>mark.staff;
        ScoreTime.fraction(onset.x $ int,onset.y $ int)=>mark.onset;
        text=>mark.text;
        value=>mark.value;
        directions << mark;
        directions.size()-1=>int i;
        while(i>0 && ScoreTime.compare(directions[i-1].onset,onset)>0) {
            directions[i-1] @=> directions[i];
            i--;
        }
        mark @=> directions[i];
        return 1;
    }

    fun int repeats(int forward, int backwardTimes) {
        if((forward!=0 && forward!=1) || backwardTimes<0 ||
           backwardTimes==1 || backwardTimes>128) return 0;
        forward=>forwardRepeat;
        backwardTimes=>backwardRepeat;
        return 1;
    }

    // Ending type: 0 none, 1 start, 2 stop, 3 discontinue.
    fun int ending(int kind, int numbers[]) {
        if(kind<0 || kind>3 || numbers==null || numbers.size()>128 ||
           (kind!=0 && !numbers.size()) || (kind==0 && numbers.size())) return 0;
        int staged[0], used[129];
        for(auto value : numbers) {
            if(value<1 || value>128 || used[value]) return 0;
            1=>used[value];
            staged << value;
        }
        if(kind==0 || kind==1) staged @=> endingNumbers;
        if(kind==0 || kind>=2) {
            staged @=> endingStopNumbers;
            kind=>endingType;
        }
        return 1;
    }

    fun int navigation(string codaLabel, string segnoLabel) {
        if(codaLabel==null || segnoLabel==null || codaLabel.length()>128 || segnoLabel.length()>128)
            return 0;
        codaLabel=>coda;
        segnoLabel=>segno;
        return 1;
    }
}
