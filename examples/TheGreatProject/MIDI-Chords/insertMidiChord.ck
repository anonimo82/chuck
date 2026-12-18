// ARD-42.01: insert Midi Chord.
@import "../../../tools/multimedia/midi/MediaMidiScale.ck";
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0),"create a MIDI sequence");
check(seq.addChord(0,0,120,0,[60,64,67],90),"add a C major chord");
<<< "notes at the shared onset",seq.notes(0) >>>;
