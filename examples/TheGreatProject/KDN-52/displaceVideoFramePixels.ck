// KDN-52.04: displace Video Frame Pixels.
@import "../../../tools/multimedia/video/VideoFrameHistory.ck";
@import "../../../tools/multimedia/video/VideoFrameMotion.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(0,0,0,255) &&
      source.setPixel(2,3,200,30,10,255),"make a test frame");
check(result.copyFrom(source,1),"stage a copy");
float offsets[98];
for(0=>int index;index<offsets.size();2+=>index) -1.0=>offsets[index];
check(result.warpDisplacement(7,7,offsets,0,0),"sample one pixel left of each output point");
<<< "red shifted right",result.pixelAt(3,3,0) >>>;
