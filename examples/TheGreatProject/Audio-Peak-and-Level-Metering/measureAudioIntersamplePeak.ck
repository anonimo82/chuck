// ARD-59.06: measure Audio Intersample Peak.
@import "../../../tools/multimedia/audio/AudioWaveMeter.ck";
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
float pcm[32];
for(0=>int index;index<pcm.size();index++) 0.7*Math.sin(pi*index/2+pi/4)=>pcm[index];
check(audio.importSamples(48000,1,pcm),"create an intersample peak");
<<< "sample peak and true peak",audio.peak(),AudioWaveMeter.truePeak(audio) >>>;
