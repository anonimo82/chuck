// AUD-52.03: map wave spectrum on linear axis.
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
AudioWaveSpectral.map(audio,0,256,2,1,129,0.0) @=> float bins[];
check(bins.size()==129 && bins[16]>0.49,"locate the tone on a 32 Hz grid");
<<< "magnitude at 512 Hz",bins[16] >>>;
