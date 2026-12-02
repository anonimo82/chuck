// ARD-61.03: compare Media Audio Signals.
@import "../../../tools/multimedia/audio/AudioWaveMeter.ck";
@import "../../../tools/multimedia/audio/AudioWaveLevels.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(48000,1,[0.125,-0.5,0.25,0.0]),"create PCM");
AudioBuffer quieter;
check(quieter.importSamples(48000,1,[0.0625,-0.25,0.125,0.0]),"make a half-gain copy");
<<< "peak error, RMS error and normalized product",AudioWaveMeter.compare(audio,quieter) >>>;
