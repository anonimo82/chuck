// AUD-44.04: generate wave harmonics.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5),"generate a test tone");
check(AudioWaveEffects.shape(audio,2,2.0),"apply cubic shaping");
float magnitude[129];
check(audio.analyzeSpectrum(0,512,256,0,magnitude) && magnitude[48]>0.05,"detect the third harmonic");
<<< "fundamental and third harmonic",magnitude[16],magnitude[48] >>>;
