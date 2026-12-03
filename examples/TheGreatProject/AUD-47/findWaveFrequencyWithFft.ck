// AUD-47.01: find wave frequency with fft.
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
0 => int peakBin;
for(1 => int bin; bin < spectrum.size(); bin++)
    if(spectrum[bin]>spectrum[peakBin]) bin => peakBin;
check(peakBin==32,"find the dominant FFT bin");
<<< "dominant frequency in Hz",peakBin*8192.0/256 >>>;
