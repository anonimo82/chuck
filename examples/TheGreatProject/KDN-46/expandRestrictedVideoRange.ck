// KDN-46.02: expand Restricted Video Range.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source,result;
check(source.create(2,1) && source.fill(16,16,16,255) && source.fillRect(1,0,1,1,235,235,235,255),"create legal-range endpoints");
check(VideoFrameColor.sdr(source,result,2,1,2,0),"expand restricted range to full");
<<< "expanded endpoints",result.pixelAt(0,0,0),result.pixelAt(1,0,0) >>>;
