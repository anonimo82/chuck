// AUD-17.02: synthesize Wave Drum.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.percussion(audio,256,8000,1,150,42),"render a drum model");
<<< "frames and peak",audio.frames(),audio.peak() >>>;
