// ARD-63.02: normalize Media Integrated Loudness.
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
check(AudioWaveMastering.normalize(audio,0,-18,-3),"target -18 LUFS with a true-peak ceiling");
<<< "integrated LUFS",AudioWaveLevels.lufs(audio) >>>;
