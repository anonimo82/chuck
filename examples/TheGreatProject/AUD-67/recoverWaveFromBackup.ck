// AUD-67.03: recover wave from backup.
// Arguments: unused backup WAV path.
@import "AudioIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer original,recovered;
check(me.args()==1,"supply an unused WAV path");
check(original.importSamples(8000,1,[0.3,0.41,0.75]),"load the original samples");
check(original.saveBackup(me.arg(0)),"save a full-precision WAV backup");
check(original.setSample(1,0,0.0),"simulate an edit");
check(recovered.load(me.arg(0)) && recovered.sampleAt(1,0)==0.41,"recover the original sample");
<<< "edited and recovered samples",original.sampleAt(1,0),recovered.sampleAt(1,0) >>>;
