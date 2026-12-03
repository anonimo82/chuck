// ARD-44.02: convert Midi Tuning Frequency.
@import "../../../tools/multimedia/midi/MediaMidiScale.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaMidiScale.frequency(6900,440)=>float hz;
<<< "frequency and inverse cents",hz,MediaMidiScale.centsAt(hz,440) >>>;
