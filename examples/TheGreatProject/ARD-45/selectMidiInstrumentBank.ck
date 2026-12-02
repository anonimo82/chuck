// ARD-45.02: select Midi Instrument Bank.
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0),"create a MIDI sequence");
check(seq.addCC(0,1,1,0,12) && seq.addCC(0,1,1,32,34),"set Bank Select MSB and LSB");
<<< "bank components",seq.byteAt(0,1,2),seq.byteAt(0,2,2) >>>;
