// ARD-64.01: audit Media Audio Statistics.
@import "../../../tools/multimedia/audio/AudioWaveAudit.ck";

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
AudioWaveAudit.statistics(audio) @=> float totals[];
check(totals.size()==5,"collect five per-channel statistics");
<<< "peak and mean absolute level",totals[2],totals[3] >>>;
