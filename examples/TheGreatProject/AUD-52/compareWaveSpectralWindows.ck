// AUD-52.02: compare wave spectral windows.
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
AudioWaveSpectral.map(audio,0,256,0,1,129,0.0) @=> float sine[];
AudioWaveSpectral.map(audio,0,256,1,1,129,0.0) @=> float hann[];
AudioWaveSpectral.map(audio,0,256,2,1,129,0.0) @=> float rectangular[];
check(sine.size()==129 && hann.size()==129 && rectangular.size()==129,"calculate three windows");
<<< "adjacent-bin amplitude with sine, Hann and rectangular windows",
    sine[17],hann[17],rectangular[17] >>>;
