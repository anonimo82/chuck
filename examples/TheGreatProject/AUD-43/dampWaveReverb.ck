// AUD-43.04: damp wave reverb.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.0]),"create an impulse");
AudioBuffer undamped;
check(undamped.copyFrom(audio),"copy the impulse");
check(AudioWaveEffects.reverb(undamped,0,1.0,0.0,1.0,800) &&
      AudioWaveEffects.reverb(audio,0,1.0,0.8,1.0,800),"render two damping settings");
check(audio.sampleAt(476,0)<undamped.sampleAt(476,0),"soften the second reflection");
<<< "second reflection without and with damping",undamped.sampleAt(476,0),audio.sampleAt(476,0) >>>;
