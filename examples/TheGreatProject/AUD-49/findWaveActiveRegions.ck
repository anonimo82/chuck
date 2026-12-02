// AUD-49.03: find wave active regions.
@import "../../../tools/multimedia/audio/AudioWaveAnalysis.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.rhythm(audio,null,8000,4000,[1,1,1,1]),"synthesize four pulses");
AudioWaveAnalysis.regions(audio,100,0.5) @=> int regions[];
check(regions.size()==24,"detect alternating active and silent spans");
for(0=>int i;i<regions.size();3+=>i) {
    if(regions[i+2]==0) continue;
    <<< "start, length, active",regions[i],regions[i+1],regions[i+2] >>>;
}
