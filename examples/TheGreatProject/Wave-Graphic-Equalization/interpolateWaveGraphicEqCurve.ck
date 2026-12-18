// AUD-26.03: interpolate Wave Graphic Eq Curve.
@import "../../../tools/multimedia/audio/AudioWaveEqualizer.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5),"generate a test tone");
check(AudioWaveEqualizer.graphic(audio,256,[128.0,2048.0],[0.0,-12.0]),"process the source buffer");
<<< "sample near the center after filtering",audio.sampleAt(1025,0) >>>;
