// KDN-82.03: duplicate Video Audio Channel.
@import "../../../tools/multimedia/audio/AudioWaveSpatial.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio, result;
check(audio.importSamples(8000,2,[0.25,0.75,-0.5,0.5]),"create stereo PCM");
check(AudioWaveSpatial.route(audio,[1,0,1],result),"repeat the right channel");
<<< "channels and repeated values",result.channels(),result.sampleAt(0,0),result.sampleAt(0,2) >>>;
