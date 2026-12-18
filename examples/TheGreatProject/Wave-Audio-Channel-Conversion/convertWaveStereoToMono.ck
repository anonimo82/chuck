// AUD-05.05: convert Wave Stereo To Mono.
@import "../../../tools/multimedia/audio/AudioWaveChannels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,2,[0.25,0.75,0.5,1.0]),"create stereo PCM");
check(audio.convertChannels(1),"reduce stereo to one channel");
<<< audio.channels(),audio.sampleAt(0,0) >>>;
