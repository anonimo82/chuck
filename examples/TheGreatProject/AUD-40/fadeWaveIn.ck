// AUD-40.01: fade Wave In.
@import "../../../tools/multimedia/audio/AudioWaveTime.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.5,0.25,0.125]),"prepare PCM");
check(AudioWaveTime.fade(audio,0,4,1,0),"process the source buffer");
<<< "first and last samples",audio.sampleAt(0,0),audio.sampleAt(audio.frames()-1,0) >>>;
