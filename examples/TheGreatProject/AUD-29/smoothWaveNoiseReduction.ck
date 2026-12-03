// AUD-29.04: smooth Wave Noise Reduction.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5),"generate a test tone");
float profile[129];
check(audio.exportNoiseProfile(0,1024,profile),"learn the first 1024 samples");
check(audio.reduceNoise(profile,2.0,24.0,3),"process the source buffer");
<<< "sample near the center after filtering",audio.sampleAt(1025,0) >>>;
