// KDN-53.03: pixelate Video Frame.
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
VideoFrameColor.coverage(source,null) @=> float full[];
float empty[0];
check(result.filterSpatial(full,6,2,1.0,empty),"apply the frame effect");
<<< "output RGB",result.pixelAt(2,3,0),result.pixelAt(2,3,1),result.pixelAt(2,3,2) >>>;
