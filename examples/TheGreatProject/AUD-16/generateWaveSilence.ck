// AUD-16.02: generate Wave Silence.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.create(800,8000,1),"allocate a tenth of a second of silence");
<<< "frames and peak",audio.frames(),audio.peak() >>>;
