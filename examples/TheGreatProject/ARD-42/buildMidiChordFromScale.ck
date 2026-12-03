// ARD-42.03: build Midi Chord From Scale.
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
MediaMidiScale scale;
check(scale.configure(0,0xab5) && scale.addChord(seq,0,240,120,1,62,80,[0,2,4]),"build a diatonic chord on D");
<<< "notes in scale chord",seq.notes(0) >>>;
