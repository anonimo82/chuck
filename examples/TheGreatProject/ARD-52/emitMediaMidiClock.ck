// ARD-52.01: emit Media Midi Clock.
@import "../../../tools/multimedia/midi/MediaTimecode.ck";
@import "../../../tools/multimedia/midi/MediaClipLauncher.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MidiSequence seq;
MediaMusicalTime map;
check(seq.create(480,120.0) && seq.addNote(0,0,480,0,60,90) && map.load(seq),"create a 120 BPM map");
MediaMidiClock clock;
check(MediaMidiClock.play(map,2,clock) && clock.pulses==48,"emit 24 pulses per quarter note");
<<< "pulses and estimated tempo",clock.pulses,clock.bpm >>>;
