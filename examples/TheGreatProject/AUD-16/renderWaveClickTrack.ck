// AUD-16.04: render Wave Click Track.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.rhythm(audio,null,8000,4000,[1,1,1,1]),"build four impulse clicks half a second apart");
<<< audio.sampleAt(0,0),audio.sampleAt(3999,0),audio.sampleAt(4000,0) >>>;
