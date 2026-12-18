// AUD-42.04: repeat Wave Impulse Rhythmically.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.0,0.0,0.0]),"create an impulse");
check(AudioWaveEffects.delay(audio,[2,4,6],[0.5,0.5,0.5],0.0,1.0,8),"process the source buffer");
<<< "evenly spaced taps",audio.sampleAt(2,0),audio.sampleAt(4,0),audio.sampleAt(6,0) >>>;
