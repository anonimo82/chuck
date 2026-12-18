// AUD-25.03: filter Wave Chebyshev Two.
@import "../../../tools/multimedia/audio/AudioWaveEqualizer.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,2048,0.5),"generate a test tone");
check(AudioWaveEqualizer.filter(audio,256,0,2,4,512,0,40.0),"process the source buffer");
<<< "sample near the center after filtering",audio.sampleAt(1025,0) >>>;
