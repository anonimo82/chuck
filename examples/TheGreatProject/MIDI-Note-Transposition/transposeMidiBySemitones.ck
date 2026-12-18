// ARD-40.01: transpose Midi By Semitones.
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0) && seq.addNote(0,13,8,0,60,90) &&
      seq.addNote(0,36,8,0,62,80),"build two MIDI notes");
check(seq.transposeNotes(0,[0,1],2),"raise notes two semitones");
<<< seq.byteAt(0,1,1),seq.byteAt(0,3,1) >>>;
