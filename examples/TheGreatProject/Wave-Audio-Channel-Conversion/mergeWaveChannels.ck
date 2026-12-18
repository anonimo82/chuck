// AUD-05.02: merge Wave Channels.
@import "../../../tools/multimedia/audio/AudioWaveChannels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
AudioBuffer right, result;
check(right.importSamples(8000,1,[0.5,0.25,0.125,0.0]) &&
      AudioWaveChannels.merge([audio,right],result),"combine independent mono buffers");
<<< result.channels(),result.sampleAt(0,1) >>>;
