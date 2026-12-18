// KDN-80.02: echo Video Soundtrack.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
float samples[512];
1.0=>samples[0];
check(audio.importSamples(8000,1,samples),"create an impulse");
check(AudioWaveEffects.delay(audio,[2],[0.5],0.5,1.0,8),"apply the time-domain effect");
<<< "output length and sampled response",audio.frames(),audio.sampleAt(4,0) >>>;
