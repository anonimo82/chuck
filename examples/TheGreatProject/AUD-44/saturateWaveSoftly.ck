// AUD-44.02: saturate wave softly.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[-0.8,-0.25,0.25,0.8]),"create an amplitude ramp");
check(AudioWaveEffects.shape(audio,1,2.0),"apply soft saturation");
<<< "positive samples after processing",audio.sampleAt(2,0),audio.sampleAt(3,0) >>>;
