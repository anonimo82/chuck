// ARD-43.03: transpose Midi Note Group Atomically.
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0),"create a MIDI sequence");
check(seq.addNote(0,0,120,0,60,90) && seq.addNote(0,0,120,0,64,90),"add two pitches");
int note[5];
check(seq.setNotes(0,[0,0,120,0,62,90,1,0,120,0,66,90]) && seq.noteData(0,0,note),"raise both pitches");
<<< "new first pitch",note[3] >>>;
