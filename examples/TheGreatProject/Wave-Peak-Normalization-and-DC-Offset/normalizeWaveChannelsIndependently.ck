// AUD-19.03: normalize Wave Channels Independently.
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,2,[0.25,0.125,0.75,0.25]),"prepare two unequal channels");
check(AudioWaveLevels.normalize(audio,0.5,0,1),"process the source buffer");
<<< "peak in each channel",audio.sampleAt(1,0),audio.sampleAt(1,1) >>>;
