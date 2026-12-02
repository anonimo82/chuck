// AUD-42.02: apply Multiple Wave Delay Taps.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,0.0,0.0,0.0]),"create an impulse");
check(AudioWaveEffects.delay(audio,[2,3],[0.5,0.25],0.0,1.0,4),"process the source buffer");
<<< "tap samples",audio.sampleAt(2,0),audio.sampleAt(3,0) >>>;
