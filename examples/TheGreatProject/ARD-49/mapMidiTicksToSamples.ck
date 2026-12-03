// ARD-49.01: map Midi Ticks To Samples.
@import "../../../tools/multimedia/midi/MediaMusicalTime.ck";
@import "MidiFileIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
check(seq.create(480,120.0),"create a MIDI sequence");
check(seq.addTempo(480,60.0),"slow down after the first beat");
MediaMusicalTime map;
check(map.load(seq),"load tempo map");
<<< "audio samples at tick 960",map.unitsAt(960,48000) >>>;
