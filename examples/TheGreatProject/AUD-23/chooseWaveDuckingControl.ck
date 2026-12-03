// AUD-23.03: choose Wave Ducking Control.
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
check(control.setSample(0,0,0) && control.setSample(1,0,1) &&
      AudioWaveDynamics.duck(audio,control,-6.1,20,0,0),"move attenuation to frame one");
<<< audio.sampleAt(0,0),audio.sampleAt(1,0) >>>;
