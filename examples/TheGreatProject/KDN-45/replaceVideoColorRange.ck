// KDN-45.01: replace Video Color Range.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source,result;
check(source.create(2,1) && source.fill(255,0,0,255),"create two red pixels");
check(source.fillRect(1,0,1,1,0,255,0,255) &&
      VideoFrameColor.colorRange(source,result,null,[1.0,0.0,0.0,0.0,0.0,1.0,0.05]),
      "replace red with blue while leaving green");
<<< "blue channel left and right",result.pixelAt(0,0,2),result.pixelAt(1,0,2) >>>;
