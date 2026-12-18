// AUD-06.02: select Wave Frequency Bins.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";
@import "../../../tools/multimedia/audio/AudioWaveSamples.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
AudioWaveSamples.frequencyBins(audio,8,900.0,2100.0) @=> int bins[];
for(auto bin : bins) <<< "FFT bin within band",bin >>>;
