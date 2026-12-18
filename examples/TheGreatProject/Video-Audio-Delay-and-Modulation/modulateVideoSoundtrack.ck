// KDN-80.04: modulate Video Soundtrack.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
float samples[512];
for(0=>int index;index<samples.size();index++)
    (Math.sin(2*pi*250*index/8000)+Math.sin(2*pi*1000*index/8000))*0.2=>samples[index];
check(audio.importSamples(8000,1,samples),"create a two-tone source");
check(AudioWaveEffects.modulate(audio,0,2,0.1,0.9,0.5),"modulate the signal amplitude");
<<< "original and modulated sample at frame 6",samples[6],audio.sampleAt(6,0) >>>;
