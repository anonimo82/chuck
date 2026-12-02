// ARD-61.02: export Media Audio Spectrogram.
@import "../../../tools/multimedia/audio/AudioWaveMeter.ck";
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
float pcm[512];
for(0=>int i;i<pcm.size();i++) Math.sin(2*pi*440*i/8000)=>pcm[i];
int pixels[2*129*4];
check(audio.importSamples(8000,1,pcm) && audio.exportSpectrogram(0,2,256,-80,pixels),"render two FFT columns");
<<< "spectrogram RGBA count",pixels.size() >>>;
