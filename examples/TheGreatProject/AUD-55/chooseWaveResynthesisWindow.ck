// AUD-55.02: choose wave resynthesis window.
@import "../../../tools/multimedia/audio/AudioWaveSpectral.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,2048,8192,0,512,0.5),"generate a test tone");
AudioBuffer sine;
check(sine.copyFrom(audio),"copy the tone");
[0.0,2048.0,0.0,4096.0,1.0] @=> float unity[];
check(AudioWaveSpectral.edit(audio,256,1,4,unity) &&
      AudioWaveSpectral.edit(sine,256,0,4,unity),"reconstruct with Hann and sine windows");
check(Math.fabs(audio.sampleAt(516,0)-0.5)<0.01 &&
      Math.fabs(sine.sampleAt(516,0)-0.5)<0.01,"preserve the tone in both reconstructions");
<<< "Hann and sine reconstructed samples",audio.sampleAt(516,0),sine.sampleAt(516,0) >>>;
