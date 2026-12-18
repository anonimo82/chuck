// AUD-05.01: separate Wave Channel.
@import "../../../tools/multimedia/audio/AudioWaveChannels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,2,[0.25,0.75,0.5,1.0]),"create stereo PCM");
AudioBuffer right;
check(AudioWaveChannels.separate(audio,1,right),"extract the right channel");
<<< right.channels(),right.sampleAt(0,0) >>>;
