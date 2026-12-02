// AUD-04.05: interpolate Wave Sample.
@import "../../../tools/multimedia/audio/AudioWaveEdit.ck";
@import "../../../tools/multimedia/audio/AudioWaveSamples.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
<<< "linear and cubic at frame 0.5",AudioWaveSamples.interpolate(audio,0.5,0,0),AudioWaveSamples.interpolate(audio,0.5,0,1) >>>;
