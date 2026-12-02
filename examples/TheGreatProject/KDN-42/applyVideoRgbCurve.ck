// KDN-42.01: apply Video Rgb Curve.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(128,64,32,255),"create a colored source frame");
float table[256];
check(MediaCurve.buildLUT([0.0,1.0],[1.0,0.0],0,1,1,table) &&
      VideoFrameColor.curves(source,result,null,table),"use an inverse curve for all channels");
<<< "RGB", result.pixelAt(0,0,0), result.pixelAt(0,0,1), result.pixelAt(0,0,2) >>>;
