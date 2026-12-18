// KDN-80.01: reverb Video Soundtrack.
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
check(AudioWaveEffects.reverb(audio,0,0.5,0.3,1.0,64),"apply the time-domain effect");
<<< "output length and sampled response",audio.frames(),audio.sampleAt(8,0) >>>;
