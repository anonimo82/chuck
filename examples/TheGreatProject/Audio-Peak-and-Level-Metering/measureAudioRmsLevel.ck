// ARD-59.02: measure Audio Rms Level.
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
<<< "RMS level",AudioWaveLevels.rms(audio) >>>;
