// AUD-04.04: replace Wave Samples.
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
check(AudioWaveEdit.replace(audio,[0.1,0.2,0.3,0.4]),"replace the raw samples");
<<< audio.sampleAt(3,0) >>>;
