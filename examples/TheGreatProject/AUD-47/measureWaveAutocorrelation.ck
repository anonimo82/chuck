// AUD-47.04: measure wave autocorrelation.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,1024,0.5),"generate a test tone");
float spectrum[256];
check(audio.analyzeSpectrum(0,512,256,2,spectrum),"analyze a 256-frame window");
check(spectrum[8]>0.95,"compare the signal to itself one period later");
<<< "correlation at zero and eight samples",spectrum[0],spectrum[8] >>>;
