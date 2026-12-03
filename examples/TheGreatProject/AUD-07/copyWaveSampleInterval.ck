// AUD-07.02: copy Wave Sample Interval.
@import "../../../tools/multimedia/audio/AudioWaveEdit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
AudioWaveClip clip;
check(clip.setRange(audio,1,2,0,"Copy"),"copy frames one and two");
<<< "source frames and copied first sample",audio.frames(),clip.audio.sampleAt(0,0) >>>;
