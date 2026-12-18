// AUD-22.01: limit Wave Peaks.
@import "../../../tools/multimedia/audio/AudioWaveDynamics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.5,0.25,0.125]),"prepare PCM");
check(AudioWaveDynamics.limit(audio,-6.02059991328,0.02),"process the source buffer");
<<< "limited peak",audio.peak() >>>;
