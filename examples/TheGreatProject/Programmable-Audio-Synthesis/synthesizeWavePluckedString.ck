// AUD-17.01: synthesize Wave Plucked String.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.percussion(audio,256,8000,0,250,42),"render a plucked-string model");
<<< "frames and peak",audio.frames(),audio.peak() >>>;
