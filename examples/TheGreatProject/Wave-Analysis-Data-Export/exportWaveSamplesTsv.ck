// AUD-51.01: export wave samples tsv.
// Arguments: unused output TSV path.
@import "../../../tools/multimedia/audio/AudioWaveExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply an unused output path");
AudioBuffer audio;
check(audio.importSamples(8000,2,[0.25,0.5,-0.25,-0.5]),"load two stereo frames");
check(AudioWaveExport.samples(audio,0,2,me.arg(0)),"export two frames");
<<< "wrote",me.arg(0) >>>;
