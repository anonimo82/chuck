// AUD-47.02: measure wave spectrum amplitude.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,1024,0.5),"generate a test tone");
float spectrum[129];
check(audio.analyzeSpectrum(0,512,256,0,spectrum),"analyze a 256-frame window");
check(Math.fabs(spectrum[32]-0.5)<0.00001,"recover the tone amplitude");
<<< "spectral amplitude at 1024 Hz",spectrum[32] >>>;
