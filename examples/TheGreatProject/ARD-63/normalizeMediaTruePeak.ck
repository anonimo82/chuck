// ARD-63.03: normalize Media True Peak.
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
check(AudioWaveMastering.normalize(audio,1,-6,-5),"set a -6 dBTP target");
<<< "true peak dBTP",20*Math.log10(AudioWaveMeter.truePeak(audio)) >>>;
