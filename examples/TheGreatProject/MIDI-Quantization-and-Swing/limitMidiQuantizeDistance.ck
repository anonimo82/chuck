// ARD-39.03: limit Midi Quantize Distance.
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
check(seq.quantize(0,10,1.0,2,0.0),"only move notes within two ticks of the grid");
<<< seq.tickAt(0,1),seq.tickAt(0,3) >>>;
