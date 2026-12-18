// AUD-42.03: feed Back Wave Delay.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.0,0.0,0.0]),"create an impulse");
check(AudioWaveEffects.delay(audio,[2],[0.5],0.5,1.0,4),"process the source buffer");
<<< "first repeat and feedback",audio.sampleAt(2,0),audio.sampleAt(4,0) >>>;
