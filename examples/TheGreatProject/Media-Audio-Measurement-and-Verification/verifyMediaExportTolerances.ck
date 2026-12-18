// ARD-64.03: verify Media Export Tolerances.
// Arguments: new.wav.
@import "../../../tools/multimedia/audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply the paths listed in the header");

AudioBuffer audio;
float pcm[24000];
for(0=>int i;i<pcm.size();i++) 0.2*Math.sin(2*pi*1000*i/48000)=>pcm[i];
check(audio.importSamples(48000,1,pcm),"generate a tone");
check(audio.saveBackup(me.arg(0)) &&
      AudioWaveAudit.verifyExport(audio,me.arg(0),0.00007,0.00005),"compare decoded PCM against the reference");
<<< "peak and RMS tolerances met" >>>;
