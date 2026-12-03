// AUD-29.01: learn Wave Noise Profile.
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
<<< "profile at the test tone",profile[16] >>>;
