// KDN-66.02: transform Video Title Over Time.
@import "../../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source,result;
check(source.create(64,32) && source.fill(0,0,0,255),"create black video frame");
check(source.fillRect(10,12,4,4,255,255,255,255),"draw white title artwork");
KeyframeCurve x,y,rotation,zoom;
check(x.add(0,0,"linear") && x.add(1,8,"linear") && y.add(0,0,"linear") &&
      rotation.add(0,0,"linear") && zoom.add(0,1,"linear"),"build transform parameters");
check(VideoFrameComposite.animated(source,result,1,x,y,rotation,zoom),"sample the transform at one second");
<<< "old and new red",result.pixelAt(10,12,0),result.pixelAt(18,12,0) >>>;
