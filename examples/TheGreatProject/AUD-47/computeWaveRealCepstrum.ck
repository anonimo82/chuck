// AUD-47.05: compute wave real cepstrum.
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
check(audio.analyzeSpectrum(0,512,256,3,spectrum),"analyze a 256-frame window");
<<< "real cepstrum at quefrencies of zero and eight samples",spectrum[0],spectrum[8] >>>;
