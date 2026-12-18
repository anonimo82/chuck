// ARD-44.03: tune Midi Quarter Tone.
@import "../../../tools/multimedia/midi/MediaMidiScale.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "A4 at 432 Hz and a quarter-tone above",MediaMidiScale.frequency(6900,432),MediaMidiScale.frequency(6950,432) >>>;
