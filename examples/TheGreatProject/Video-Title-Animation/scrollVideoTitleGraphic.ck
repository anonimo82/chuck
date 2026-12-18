// KDN-66.01: scroll Video Title Graphic.
// Arguments: progress.curve.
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
VectorImage graphic;
check(graphic.create(64,32),"create overlay canvas");
check(me.args()==1,"supply a normalized progress curve");
check(graphic.addRect(0,0,4,4,0xffffff,1.0) &&
      graphic.setMotionPath([0],"M 1 1 L 20 1",me.arg(0),0,16),"move a graphic along a line");
check(VideoFrameGraphics.vectorOverlay(source,graphic,2,0,0,64,32,1),"sample the scrolled position");
<<< "old and new red",source.pixelAt(1,1,0),source.pixelAt(20,1,0) >>>;
