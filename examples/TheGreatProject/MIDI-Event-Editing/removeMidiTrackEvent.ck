// ARD-38.02: remove Midi Track Event.
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120) && seq.addEvent(0,50,[0xb0,7,64]),"add a volume event");
check(seq.removeEvent(0,1),"remove the volume event");
<<< seq.events(0) >>>;
