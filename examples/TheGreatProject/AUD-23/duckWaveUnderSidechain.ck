// AUD-23.02: duck Wave Under Sidechain.
@import "../../../tools/multimedia/audio/AudioWaveDynamics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.5,0.25,0.125]),"prepare PCM");
AudioBuffer control;
check(control.importSamples(8000,1,[1.0,0.0,0.0,0.0]),"create a separate sidechain signal");
check(AudioWaveDynamics.duck(audio,control,-6.1,20.0,0.0,0.0),"process the source buffer");
<<< "first and last samples",audio.sampleAt(0,0),audio.sampleAt(audio.frames()-1,0) >>>;
