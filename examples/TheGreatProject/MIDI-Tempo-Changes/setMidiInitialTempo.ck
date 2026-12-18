// ARD-47.01: set Midi Initial Tempo.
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
MediaMusicalTime map;
check(map.load(seq),"read initial tempo");
<<< "seconds per beat at 120 BPM",map.secondsAt(480) >>>;
