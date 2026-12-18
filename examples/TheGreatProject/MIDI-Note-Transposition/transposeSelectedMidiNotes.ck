// ARD-40.03: transpose Selected Midi Notes.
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
check(seq.transposeNotes(0,[0],12),"raise the first note only");
<<< seq.byteAt(0,1,1),seq.byteAt(0,3,1) >>>;
