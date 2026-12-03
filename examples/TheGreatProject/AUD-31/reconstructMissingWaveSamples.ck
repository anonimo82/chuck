// AUD-31.01: reconstruct Missing Wave Samples.
@import "../../../tools/multimedia/audio/AudioWaveRepair.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,-0.5,-0.5,0.75]) && AudioWaveRepair.interpolate(audio,1,2),"reconstruct two missing samples");
<<< audio.sampleAt(1,0),audio.sampleAt(2,0) >>>;
