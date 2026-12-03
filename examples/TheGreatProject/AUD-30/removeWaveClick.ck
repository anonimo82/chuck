// AUD-30.01: remove Wave Click.
@import "../../../tools/multimedia/audio/AudioWaveRepair.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.1,0.1,1.0,0.1,0.1,0.1]),"create a discontinuity");
check(AudioWaveRepair.declick(audio,0.5,1),"process the source buffer");
check(Math.fabs(audio.sampleAt(2,0)-0.1)<0.0001,"bridge the isolated spike");
<<< "repaired sample",audio.sampleAt(2,0) >>>;
