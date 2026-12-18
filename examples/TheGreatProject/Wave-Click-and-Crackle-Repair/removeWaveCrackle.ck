// AUD-30.02: remove Wave Crackle.
@import "../../../tools/multimedia/audio/AudioWaveRepair.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.1,0.1,1.0,-0.9,0.1,0.1]),"create a discontinuity");
check(AudioWaveRepair.declick(audio,0.5,2),"process the source buffer");
<<< "repaired interval",audio.sampleAt(2,0),audio.sampleAt(3,0) >>>;
