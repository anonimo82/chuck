// ARD-41.04: join Adjacent Midi Notes.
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
check(seq.splitNote(0,0,18) && seq.joinNotes(0,0,1),"recombine neighboring notes of the same pitch");
<<< seq.notes(0),seq.noteLength(0,0) >>>;
