// KDN-81.01: pan Video Soundtrack.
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
check(AudioWaveSpatial.stereo(audio,-1.0,1.0,result),"pan mono to the left");
<<< "left and right",result.sampleAt(0,0),result.sampleAt(0,1) >>>;
