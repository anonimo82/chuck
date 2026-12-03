// KDN-79.02: filter Video Soundtrack.
@import "../../../tools/multimedia/audio/AudioWaveEqualizer.ck";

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
<<< "original sample at frame 6", audio.sampleAt(6,0) >>>;
check(AudioWaveEqualizer.filter(audio,32,0,0,2,500.0,1000.0,0.0),"filter the PCM");
<<< "filtered sample at frame 6",audio.sampleAt(6,0) >>>;
