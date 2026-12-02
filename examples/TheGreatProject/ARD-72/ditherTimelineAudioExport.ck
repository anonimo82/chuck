// ARD-72.04: dither Timeline Audio Export.
// Arguments: new.wav.
@import "AudioIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

AudioBuffer silence, decoded;
float samples[8192];
check(silence.importSamples(48000,1,samples) && silence.savePcm(me.arg(0),16,42) &&
      decoded.load(me.arg(0)), "export silence with seeded TPDF dither");
<<< "source and decoded peaks", silence.peak(), decoded.peak() >>>;
