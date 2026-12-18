// AUD-15.03: generate Linear Wave Sweep.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.sweep(audio,128,8000,0,200,1200,0.5,0.5,0),"use a linear frequency ramp");
<<< "early and late samples",audio.sampleAt(10,0),audio.sampleAt(90,0) >>>;
