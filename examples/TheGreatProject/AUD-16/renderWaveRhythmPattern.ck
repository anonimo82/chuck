// AUD-16.03: render Wave Rhythm Pattern.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.rhythm(audio,null,8000,4,[1,0,1]),"render two beats with a rest");
<<< audio.sampleAt(0,0),audio.sampleAt(4,0),audio.sampleAt(8,0) >>>;
