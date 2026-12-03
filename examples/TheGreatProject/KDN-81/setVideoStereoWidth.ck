// KDN-81.03: set Video Stereo Width.
@import "../../../tools/multimedia/audio/AudioWaveSpatial.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio, result;
check(audio.importSamples(8000,2,[0.25,0.75,-0.5,0.5]),"create stereo PCM");
check(AudioWaveSpatial.stereo(audio,0.0,0.0,result),"collapse stereo width to the mid signal");
<<< "left and right",result.sampleAt(0,0),result.sampleAt(0,1) >>>;
