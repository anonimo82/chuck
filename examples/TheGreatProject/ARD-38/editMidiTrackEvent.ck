// ARD-38.05: edit Midi Track Event.
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120) && seq.addEvent(0,50,[0xb0,7,64]),"add a volume event");
check(seq.setEvent(0,1,55,[0xb0,7,90]),"change both tick and controller value");
<<< seq.tickAt(0,1),seq.byteAt(0,1,2) >>>;
