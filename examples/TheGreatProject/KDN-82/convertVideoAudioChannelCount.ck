// KDN-82.04: convert Video Audio Channel Count.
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
check(audio.convertChannels(2),"convert mono to stereo");
<<< "channels and first two values",audio.channels(),audio.sampleAt(0,0),audio.sampleAt(0,1) >>>;
