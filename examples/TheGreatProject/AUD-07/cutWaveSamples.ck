// AUD-07.01: cut Wave Samples.
@import "../../../tools/multimedia/audio/AudioWaveEdit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
AudioWaveEdit.cut(audio,1,2) @=> AudioWaveClip removed;
check(removed!=null,"cut two samples");
<<< "remaining and extracted frames",audio.frames(),removed.audio.frames() >>>;
