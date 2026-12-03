// AUD-05.04: convert Wave Mono To Stereo.
@import "../../../tools/multimedia/audio/AudioWaveChannels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
check(audio.convertChannels(2),"expand mono to two channels");
<<< audio.channels(),audio.sampleAt(2,0),audio.sampleAt(2,1) >>>;
