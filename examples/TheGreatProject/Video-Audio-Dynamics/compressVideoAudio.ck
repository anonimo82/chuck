// KDN-78.01: compress Video Audio.
@import "../../../tools/multimedia/audio/AudioWaveDynamics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.5,0.25]),"create PCM samples");
check(AudioWaveDynamics.compress(audio,-12.0411998266,2.0,0.0,0.0,0.0,0.0),"process the soundtrack");
<<< "output PCM",audio.valueAt(0,0),audio.valueAt(1,0),audio.valueAt(2,0) >>>;
