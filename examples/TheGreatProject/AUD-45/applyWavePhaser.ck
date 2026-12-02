// AUD-45.01: apply wave phaser.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5),"generate a test tone");
audio.sampleAt(1025,0) => float dry;
check(AudioWaveEffects.modulate(audio,1,3.0,200.0,1200.0,1.0),"sweep between 200 and 1200 Hz");
<<< "dry and modulated samples",dry,audio.sampleAt(1025,0) >>>;
