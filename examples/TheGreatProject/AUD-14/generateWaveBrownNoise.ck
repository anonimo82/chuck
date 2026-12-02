// AUD-14.03: generate Wave Brown Noise.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio, repeatNoise;
check(AudioWaveGenerator.noise(audio,128,8000,2,42) &&
      AudioWaveGenerator.noise(repeatNoise,128,8000,2,42),"render noise from a repeatable seed");
<<< "same sample from both buffers",audio.sampleAt(80,0),repeatNoise.sampleAt(80,0) >>>;
