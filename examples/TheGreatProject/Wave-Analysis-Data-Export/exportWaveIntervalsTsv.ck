// AUD-51.03: export wave intervals tsv.
// Arguments: unused output TSV path.
@import "../../../tools/multimedia/audio/AudioWaveExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply an unused output path");
check(AudioWaveExport.intervals([0,2,4,8],me.arg(0)),"export two frame intervals");
<<< "wrote",me.arg(0) >>>;
