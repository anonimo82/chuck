// ARD-41.01: join Midi Articulation Legato.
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
check(seq.articulateNote(0,0,1,0),"extend the first note to the next onset");
<<< seq.noteLength(0,0) >>>;
