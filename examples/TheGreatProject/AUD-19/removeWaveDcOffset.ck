// AUD-19.02: remove Wave Dc Offset.
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,2,[0.25,0.125,0.75,0.25]),"prepare two unequal channels");
check(AudioWaveLevels.normalize(audio,0.5,1,1),"process the source buffer");
<<< "left mean after centering",(audio.sampleAt(0,0)+audio.sampleAt(1,0))/2 >>>;
