// AUD-07.05: duplicate Wave Samples.
@import "../../../tools/multimedia/audio/AudioWaveEdit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
check(AudioWaveEdit.duplicate(audio,0,2,4),"append a copy of the first two frames");
<<< audio.frames(),audio.sampleAt(5,0) >>>;
