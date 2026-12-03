// ARD-62.01: find Media Audio Attacks.
@import "../../../tools/multimedia/audio/AudioWaveAudit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
float pcm[16000];
for(0=>int beat;beat<4;beat++) for(0=>int index;index<100;index++) 0.6=>pcm[1000+4000*beat+index];
check(audio.importSamples(8000,1,pcm),"create four attacks");
AudioWaveAnalysis.attacks(audio,0,100,0.2,1000) @=> int attacks[];
check(attacks.size()==4,"detect four transients");
for(auto frame : attacks) <<< "attack frame",frame >>>;
