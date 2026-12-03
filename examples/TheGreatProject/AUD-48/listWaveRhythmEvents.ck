// AUD-48.03: list wave rhythm events.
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
for(auto frame : onsets)
    <<< "rhythmic event at seconds",frame/8000.0 >>>;
