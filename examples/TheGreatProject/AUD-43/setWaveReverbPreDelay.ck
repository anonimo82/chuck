// AUD-43.02: set wave reverb pre delay.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.0]),"create an impulse");
8 => int preDelay;
check(AudioWaveEffects.reverb(audio,preDelay,1.0,0.25,1.0,800),"delay the wet signal");
check(audio.sampleAt(245,0)==0.0 && audio.sampleAt(246,0)>0.0,"move the first reflection by eight frames");
<<< "samples before and at the first reflection",audio.sampleAt(245,0),audio.sampleAt(246,0) >>>;
