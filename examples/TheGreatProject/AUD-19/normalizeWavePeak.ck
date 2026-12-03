// AUD-19.01: normalize Wave Peak.
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,2,[0.25,0.125,0.75,0.25]),"prepare two unequal channels");
check(AudioWaveLevels.normalize(audio,0.5,0,0),"process the source buffer");
<<< "normalized peak",audio.peak() >>>;
