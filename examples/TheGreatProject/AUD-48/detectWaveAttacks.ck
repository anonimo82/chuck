// AUD-48.01: detect wave attacks.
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
AudioWaveAnalysis.attacks(audio,0,100,0.09,1000) @=> int onsets[];
check(onsets.size()==4,"find four attacks");
<<< "first attack frame",onsets[0] >>>;
