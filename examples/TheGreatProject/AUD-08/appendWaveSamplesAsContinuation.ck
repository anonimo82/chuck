// AUD-08.04: append Wave Samples As Continuation.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
check(audio.appendSamples([0.8,0.9]),"append two PCM samples");
<<< audio.frames(),audio.sampleAt(5,0) >>>;
