// AUD-54.04: filter wave spectral regions.
@import "../../../tools/multimedia/audio/AudioWaveSpectral.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer low, high;
check(AudioWaveGenerator.tone(low,2048,8192,0,512,0.25) &&
      AudioWaveGenerator.tone(high,2048,8192,0,1536,0.25),"create two tones");
float mixed[2048];
for(0=>int i;i<mixed.size();i++) low.sampleAt(i,0)+high.sampleAt(i,0)=>mixed[i];
AudioBuffer audio;
check(audio.importSamples(8192,1,mixed),"mix the tones");
check(AudioWaveSpectral.edit(audio,256,1,4,[0.0,2048.0,256.0,768.0,0.0]),"remove only the lower band");
float bins[129];
check(audio.analyzeSpectrum(0,512,256,0,bins) && bins[16]<0.01 && bins[48]>0.24,"retain the higher band");
<<< "magnitudes at 512 and 1536 Hz",bins[16],bins[48] >>>;
