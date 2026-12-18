// AUD-29.03: set Wave Noise Sensitivity.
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
AudioBuffer lowSensitivity;
check(lowSensitivity.copyFrom(audio),"copy the source buffer");
check(lowSensitivity.reduceNoise(profile,0.2,24.0,1) &&
      audio.reduceNoise(profile,0.8,24.0,1),"apply two sensitivity settings");
Math.fabs(lowSensitivity.sampleAt(1025,0)) => float weak;
Math.fabs(audio.sampleAt(1025,0)) => float strong;
check(strong < weak,"compare attenuation from the two settings");
<<< "sample magnitude at low and high sensitivity",weak,strong >>>;
