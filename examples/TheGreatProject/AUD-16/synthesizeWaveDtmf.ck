// AUD-16.01: synthesize Wave Dtmf.
@import "../../../tools/multimedia/audio/AudioWaveGenerator.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(AudioWaveGenerator.dtmf(audio,8,8000,"12",4),"synthesize two keypad tones separated by silence");
<<< "frame count, tone sample and gap",audio.frames(),audio.sampleAt(1,0),audio.sampleAt(10,0) >>>;
