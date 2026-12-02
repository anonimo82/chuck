// AUD-46.03: measure wave absolute peak.
@import "../../../tools/multimedia/audio/AudioWaveAnalysis.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[-0.5,0.75,0.25,0.25]),"load known samples");
AudioWaveAnalysis.statistics(audio,0,0,4) @=> float stats[];
check(stats.size()==5,"analyze one channel over the selected interval");
<<< "absolute peak",stats[2] >>>;
