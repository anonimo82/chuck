// KDN-81.02: balance Video Soundtrack.
@import "../../../tools/multimedia/audio/AudioWaveSpatial.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio, result;
check(audio.importSamples(8000,2,[0.25,0.75,-0.5,0.5]),"create stereo PCM");
check(audio.balance(0.5)==0.5,"favor the right channel");
<<< "left and right with balance",audio.valueAt(0,0),audio.valueAt(0,1) >>>;
