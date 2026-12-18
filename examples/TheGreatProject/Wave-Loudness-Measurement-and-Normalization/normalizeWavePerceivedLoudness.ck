// AUD-20.03: normalize Wave Perceived Loudness.
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,48000,48000,0,997,0.5),"generate a test tone");
check(AudioWaveLevels.normalizeLoudness(audio,-16.0),"process the source buffer");
<<< "LUFS after normalization",AudioWaveLevels.lufs(audio) >>>;
