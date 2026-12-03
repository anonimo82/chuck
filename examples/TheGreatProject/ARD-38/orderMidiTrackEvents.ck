// ARD-38.04: order Midi Track Events.
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120) && seq.addEvent(0,50,[0xb0,7,64]),"add a volume event");
check(seq.addEvent(0,10,[0xd0,20]),"insert an earlier event after a later event");
<<< seq.tickAt(0,1),seq.tickAt(0,2) >>>;
