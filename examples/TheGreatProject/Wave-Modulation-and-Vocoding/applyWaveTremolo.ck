// AUD-45.04: apply wave tremolo.
@import "../../../tools/multimedia/audio/AudioWaveEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[1.0,1.0,1.0,1.0]),"create a constant signal");
check(AudioWaveEffects.modulate(audio,0,50.0,0.0,0.0,1.0) &&
      audio.sampleAt(3,0)>audio.sampleAt(0,0),"modulate amplitude at 50 Hz");
<<< "first and last amplitudes",audio.sampleAt(0,0),audio.sampleAt(3,0) >>>;
