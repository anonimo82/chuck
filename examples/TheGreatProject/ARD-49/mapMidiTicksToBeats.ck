// ARD-49.03: map Midi Ticks To Beats.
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
map.beatAt(720)=>float beat;
<<< "beat and inverse tick",beat,map.tickAtBeat(beat) >>>;
