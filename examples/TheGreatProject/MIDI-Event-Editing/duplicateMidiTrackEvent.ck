// ARD-38.03: duplicate Midi Track Event.
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120) && seq.addEvent(0,50,[0xb0,7,64]),"add a volume event");
check(seq.duplicateEvent(0,1,60),"copy the volume event to tick 60");
<<< seq.tickAt(0,1),seq.tickAt(0,2) >>>;
