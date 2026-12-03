// ARD-64.02: compare Media Export To Reference.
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
AudioBuffer decoded;
check(audio.saveBackup(me.arg(0)) && decoded.load(me.arg(0)),"export and decode WAV");
<<< "peak and RMS deviations and correlation",AudioWaveMeter.compare(audio,decoded) >>>;
