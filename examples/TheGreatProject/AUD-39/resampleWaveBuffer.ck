// AUD-39.03: resample Wave Buffer.
@import "../../../tools/multimedia/audio/AudioWaveTime.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.5,0.25,0.125]),"prepare PCM");
check(audio.resample(16000),"process the source buffer");
<<< "new frame count",audio.frames() >>>;
