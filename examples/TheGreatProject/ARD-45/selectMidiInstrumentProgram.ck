// ARD-45.01: select Midi Instrument Program.
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0),"create a MIDI sequence");
check(seq.addProgram(0,0,1,40),"enqueue program change for channel two");
<<< "status and program",seq.byteAt(0,1,0),seq.byteAt(0,1,1) >>>;
