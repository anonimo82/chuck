// KDN-81.04: spatialize Video Audio Binaurally.
@import "../../../tools/multimedia/audio/AudioWaveSpatial.ck";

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
AudioBuffer result;
check(AudioWaveSpatial.binaural(audio,[0.5,0.0],[0.0,0.25],result),"apply separate ear responses");
<<< "left at frame 0, right at frame 1",result.sampleAt(0,0),result.sampleAt(1,1) >>>;
