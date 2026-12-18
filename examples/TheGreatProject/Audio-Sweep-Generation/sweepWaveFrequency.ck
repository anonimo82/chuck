// AUD-15.01: sweep Wave Frequency.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.sweep(audio,8000,8000,0,200,600,0.5,0.5,0),"sweep from 200 to 600 Hz");
<<< "frame count and peak",audio.frames(),audio.peak() >>>;
