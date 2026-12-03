// AUD-33.03: suppress Unwanted Wave Harmonics.
@import "../../../tools/multimedia/audio/AudioWaveRestoration.ck";
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.tone(audio,8000,8000,0,150,0.5),"generate the third harmonic of 50 Hz");
AudioBuffer fundamentalOnly;
check(fundamentalOnly.copyFrom(audio),"copy the source buffer");
check(AudioWaveRestoration.notch(fundamentalOnly,50,8,1) &&
      AudioWaveRestoration.notch(audio,50,8,3),"compare notches with and without harmonics");
Math.fabs(fundamentalOnly.sampleAt(4004,0)) => float before;
Math.fabs(audio.sampleAt(4004,0)) => float after;
check(after<before*0.1,"suppress the third harmonic");
<<< "sample magnitude with one and three notches",before,after >>>;
