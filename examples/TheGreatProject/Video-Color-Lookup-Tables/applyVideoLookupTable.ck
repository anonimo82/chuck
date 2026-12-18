// KDN-44.01: apply Video Lookup Table.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(128,64,32,255),"create a colored source frame");
RasterLUT lut;
check(lut.set(1,2,[1.0,1.0,1.0,0.0,0.0,0.0]) &&
      VideoFrameColor.lut(source,result,null,lut),"apply an in-memory 1D inverse LUT");
<<< "RGB", result.pixelAt(0,0,0), result.pixelAt(0,0,1), result.pixelAt(0,0,2) >>>;
