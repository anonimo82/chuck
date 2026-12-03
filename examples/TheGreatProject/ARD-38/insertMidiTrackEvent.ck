// ARD-38.01: insert Midi Track Event.
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120) && seq.addEvent(0,50,[0xb0,7,64]),"add a volume event");
check(seq.addEvent(0,20,[0xc0,12]),"add a program change");
<<< "events including conductor tempo",seq.events(0) >>>;
