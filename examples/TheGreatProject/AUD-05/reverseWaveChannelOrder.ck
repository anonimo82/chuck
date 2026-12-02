// AUD-05.03: reverse Wave Channel Order.
@import "../../../tools/multimedia/audio/AudioWaveChannels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,2,[0.25,0.75,0.5,1.0]),"create stereo PCM");
check(AudioWaveChannels.reorder(audio,[1,0]),"swap the channels");
<<< audio.sampleAt(0,0),audio.sampleAt(0,1) >>>;
