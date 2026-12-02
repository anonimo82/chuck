// ARD-63.01: normalize Media Sample Peak.
@import "../../../tools/multimedia/audio/AudioWaveMastering.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
float pcm[24000];
for(0=>int i;i<pcm.size();i++) 0.2*Math.sin(2*pi*1000*i/48000)=>pcm[i];
check(audio.importSamples(48000,1,pcm),"generate a tone");
check(audio.normalize(0.5),"normalize stored sample peak");
<<< "sample peak",audio.peak() >>>;
