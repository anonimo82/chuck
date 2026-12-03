// ARD-53.02: compensate Recorded Media Offset.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";
@import "../../../tools/multimedia/audio/AudioPathAlignment.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer take, base, mixed;
check(take.importSamples(48000,1,[0.0,0.0,0.5,0.0]) &&
      base.importSamples(48000,1,[0.0,0.0,0.0,0.0]),"prepare the recorded take");
AudioWaveRecording.latency(take,0,0,0.25)=>int delayFrames;
check(delayFrames==2 && AudioWaveRecording.overdub(base,take,1,delayFrames,1.0,mixed),"compensate recorded latency");
<<< "aligned sample at frame one",mixed.sampleAt(1,0) >>>;
