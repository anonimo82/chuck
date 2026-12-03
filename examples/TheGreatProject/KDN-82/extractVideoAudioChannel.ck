// KDN-82.01: extract Video Audio Channel.
@import "../../../tools/multimedia/audio/AudioWaveSpatial.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio, result;
check(audio.importSamples(8000,2,[0.25,0.75,-0.5,0.5]),"create stereo PCM");
check(AudioWaveChannels.separate(audio,1,result),"extract the right channel");
<<< "channels and first sample",result.channels(),result.sampleAt(0,0) >>>;
