// AUD-51.04: export wave numeric results tsv.
// Arguments: unused output TSV path.
@import "../../../tools/multimedia/audio/AudioWaveExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply an unused output path");
check(AudioIO.writeNumericTable(me.arg(0),2,[1.5,2.25,3.0,4.5]),"export two numeric columns");
<<< "wrote",me.arg(0) >>>;
