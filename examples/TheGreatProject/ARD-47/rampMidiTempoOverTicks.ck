// ARD-47.03: ramp Midi Tempo Over Ticks.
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
check(seq.addTempoRamp(480,1440,60,120,2),"approximate a ramp with discrete tempo events");
MediaMusicalTime map;
check(map.load(seq),"read the resulting tempo map");
<<< "times at start and end",map.secondsAt(480),map.secondsAt(1440) >>>;
