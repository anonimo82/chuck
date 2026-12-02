// AUD-15.02: sweep Wave Amplitude.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.sweep(audio,32,8000,2,200,600,0,1,1),"raise amplitude from zero to one");
<<< "first and last sample amplitudes",Math.fabs(audio.sampleAt(0,0)),Math.fabs(audio.sampleAt(31,0)) >>>;
