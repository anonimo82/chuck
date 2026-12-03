// ARD-61.01: analyze Media Audio Fft.
@import "../../../tools/multimedia/audio/AudioWaveMeter.ck";
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

SinOsc oscillator=>FFT fft=>blackhole;
256=>fft.size;
440=>oscillator.freq;
256::samp=>now;
fft.upchuck() @=> UAnaBlob spectrum;
check(spectrum!=null,"calculate the native FFT");
<<< "number of complex bins",spectrum.cvals().size() >>>;
