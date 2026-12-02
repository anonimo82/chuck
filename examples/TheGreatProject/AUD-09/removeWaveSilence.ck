// AUD-09.03: remove Wave Silence.
@import "../../../tools/multimedia/audio/AudioWaveEdit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
check(AudioWaveEdit.silence(audio,2,3,0) && AudioWaveEdit.shortenSilence(audio,0.0,3,0),"edit a quiet interval");
<<< "frame count and frame two",audio.frames(),audio.sampleAt(2,0) >>>;
