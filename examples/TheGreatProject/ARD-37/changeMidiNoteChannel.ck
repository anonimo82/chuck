// ARD-37.05: change Midi Note Channel.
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
check(seq.setNote(0,0,13,8,60,90,2),"move both messages to channel 3");
<<< seq.byteAt(0,1,0),seq.byteAt(0,2,0) >>>;
