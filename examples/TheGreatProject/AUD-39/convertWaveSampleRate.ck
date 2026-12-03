// AUD-39.04: convert Wave Sample Rate.
@import "../../../tools/multimedia/audio/AudioWaveTime.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.5,0.25,0.125]),"prepare PCM");
check(audio.resample(12000),"process the source buffer");
<<< "converted sample rate and frames",audio.sampleRate(),audio.frames() >>>;
