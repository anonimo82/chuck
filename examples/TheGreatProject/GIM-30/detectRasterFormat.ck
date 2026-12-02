// GIM-30.13: detect Raster Format.
// Arguments: input.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

RasterIO.detectFileFormat(me.arg(0)) => string format;
check(format.length()>0, "detect content signature");
<<< "detected format", format >>>;
