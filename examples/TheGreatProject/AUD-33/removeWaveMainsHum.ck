// AUD-33.01: remove Wave Mains Hum.
@import "../../../tools/multimedia/audio/AudioWaveRestoration.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,8000,8000,0,50,0.5),"generate a test tone");
check(AudioWaveRestoration.notch(audio,50,8,3),"process the source buffer");
<<< "sample near the center after filtering",audio.sampleAt(1025,0) >>>;
