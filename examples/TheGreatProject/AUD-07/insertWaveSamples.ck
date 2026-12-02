// AUD-07.03: insert Wave Samples.
@import "../../../tools/multimedia/audio/AudioWaveEdit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
check(AudioWaveEdit.splice(audio,2,0,[0.4]),"insert at frame two");
<<< audio.frames(),audio.sampleAt(2,0) >>>;
