// KDN-52.03: deform Video Frame.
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
check(result.distortGeometry(5,[3.0,3.0,3.0,1.0,0.5],1,1),"apply geometric distortion");
int changed;
for(0=>int y;y<7;y++) for(0=>int x;x<7;x++)
    if(source.pixelAt(x,y,0)!=result.pixelAt(x,y,0)) changed++;
<<< "changed red pixels",changed >>>;
