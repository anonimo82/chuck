// AUD-48.02: estimate wave beat grid.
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
AudioWaveAnalysis.beats(onsets,audio.frames(),8000) @=> int beats[];
check(beats.size()>=4 && beats[3]==12000,"infer a regular grid");
<<< "estimated beat spacing in frames",beats[1]-beats[0] >>>;
