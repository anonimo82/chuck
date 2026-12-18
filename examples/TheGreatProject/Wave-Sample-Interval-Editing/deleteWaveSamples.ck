// AUD-07.04: delete Wave Samples.
@import "../../../tools/multimedia/audio/AudioWaveEdit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
float empty[0];
check(AudioWaveEdit.splice(audio,1,2,empty),"delete frames one and two");
<<< audio.frames(),audio.sampleAt(1,0) >>>;
