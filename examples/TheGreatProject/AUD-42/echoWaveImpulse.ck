// AUD-42.01: echo Wave Impulse.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.0,0.0,0.0]),"create an impulse");
check(AudioWaveEffects.delay(audio,[2],[0.5],0.0,1.0,4),"process the source buffer");
<<< "echo sample",audio.sampleAt(2,0) >>>;
