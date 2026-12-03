// AUD-58.03: set wave playback speed.
@import "../../../tools/multimedia/audio/AudioWavePlayback.ck";
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio,recorded;
check(audio.importSamples((second/samp)$int,1,[0.25,0.5,0.75,1.0]),"load a sample ramp");
Gain bus;
spork ~ AudioWavePlayback.play(audio,0,4,2.0,1,0,[bus $ UGen]);
check(AudioWaveRecording.capture([bus $ UGen],now,2,0.1,0,recorded),"capture the playback internally");
check(recorded.sampleAt(1,0)==audio.sampleAt(2,0),"advance by two source frames per rendered frame");
<<< "samples at double speed",recorded.sampleAt(0,0),recorded.sampleAt(1,0) >>>;
