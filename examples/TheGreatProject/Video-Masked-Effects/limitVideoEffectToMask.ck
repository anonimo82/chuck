// KDN-63.01: limit Video Effect To Mask.
@import "../../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source,processed,result;
check(source.create(2,1) && source.fill(20,40,60,255) &&
      processed.create(2,1) && processed.fill(220,0,0,128),"create original and processed frames");
check(VideoFrameGraphics.maskedEffect(source,processed,[0.0,1.0],result),"apply effect only under mask");
<<< "red without and with effect",result.pixelAt(0,0,0),result.pixelAt(1,0,0) >>>;
