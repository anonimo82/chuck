// KDN-59.03: mask Video With Polygon.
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
check(source.fill(0,255,0,128) && source.setPixel(3,3,224,224,224,128),"create green and gray samples");
float mask[49];
check(RasterIO.selectPolygon(7,7,[1.0,1.0,6.0,1.0,1.0,6.0],mask),"rasterize the coverage mask");
check(VideoFrameMatte.apply(source,result,mask),"multiply the frame alpha by coverage");
<<< "corner, inner corner and center alpha",result.pixelAt(0,0,3),result.pixelAt(1,1,3),result.pixelAt(3,3,3) >>>;
