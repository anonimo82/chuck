// AUD-34.01: attenuate Wave Sibilance.
@import "../../../tools/multimedia/audio/AudioWaveRestoration.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,8000,16000,0,5000,0.5),"generate a test tone");
check(AudioWaveRestoration.deEss(audio,3000,7000,0.015,0.9),"process the source buffer");
<<< "late sample",audio.sampleAt(7996,0) >>>;
