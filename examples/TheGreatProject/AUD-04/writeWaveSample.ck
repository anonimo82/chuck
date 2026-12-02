// AUD-04.03: write Wave Sample.
@import "../../../tools/multimedia/audio/AudioWaveEdit.ck";
@import "../../../tools/multimedia/audio/AudioWaveSamples.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
check(audio.setSample(0,0,0.8),"write a single sample");
<<< audio.sampleAt(0,0) >>>;
