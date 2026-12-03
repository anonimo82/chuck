// AUD-43.03: set wave reverb decay.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.0]),"create an impulse");
AudioBuffer shortTail;
check(shortTail.copyFrom(audio),"copy the impulse");
check(AudioWaveEffects.reverb(shortTail,0,0.08,0.0,1.0,800) &&
      AudioWaveEffects.reverb(audio,0,1.0,0.0,1.0,800),"render two decay times");
check(audio.sampleAt(476,0)>shortTail.sampleAt(476,0),"retain more of the second reflection");
<<< "second reflection with short and long decay",shortTail.sampleAt(476,0),audio.sampleAt(476,0) >>>;
