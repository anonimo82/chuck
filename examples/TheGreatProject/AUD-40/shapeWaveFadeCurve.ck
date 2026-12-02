// AUD-40.03: shape Wave Fade Curve.
@import "../../../tools/multimedia/audio/AudioWaveTime.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.5,0.25,0.125]),"prepare PCM");
check(AudioWaveTime.fade(audio,0,4,0,2),"process the source buffer");
<<< "equal-power middle samples",audio.sampleAt(1,0),audio.sampleAt(2,0) >>>;
