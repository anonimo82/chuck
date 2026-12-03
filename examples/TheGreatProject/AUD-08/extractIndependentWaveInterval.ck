// AUD-08.03: extract Independent Wave Interval.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
AudioWaveClip segment;
check(segment.setRange(audio,1,2,12,"Segment") && audio.setSample(1,0,0),"extract a separate named interval");
<<< segment.start,segment.audio.sampleAt(0,0) >>>;
