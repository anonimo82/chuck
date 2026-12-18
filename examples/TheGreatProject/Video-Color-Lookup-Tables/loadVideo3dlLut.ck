// KDN-44.04: load Video3dl Lut.
// Arguments: input.3dl.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply a local .3dl LUT");
RasterImage source,result;
RasterLUT lut;
check(source.create(1,1) && source.fill(255,0,0,255),"create a red test pixel");
check(lut.load(me.arg(0)) && VideoFrameColor.lut(source,result,null,lut),"load and apply the LUT");
<<< "RGB", result.pixelAt(0,0,0), result.pixelAt(0,0,1), result.pixelAt(0,0,2) >>>;
