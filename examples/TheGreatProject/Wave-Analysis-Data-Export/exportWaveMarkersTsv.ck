// AUD-51.02: export wave markers tsv.
// Arguments: unused output TSV path.
@import "../../../tools/multimedia/audio/AudioWaveExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply an unused output path");
check(AudioWaveExport.markers([0,5,12],me.arg(0)),"export three marker positions");
<<< "wrote",me.arg(0) >>>;
