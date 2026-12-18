// KDN-65.04: stroke Video Title Graphic.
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
check(graphic.addRect(6,5,40,20,0xff8822,1.0),"add a colored vector rectangle");
check(graphic.setShapeStroke(0,0x0000ff,1.0,2.0),"stroke the rectangle in blue");
check(VideoFrameGraphics.vectorOverlay(source,graphic,0.0,0,0,64,32,1.0),"render stroked shape");
<<< "border blue and interior blue",source.pixelAt(6,12,2),source.pixelAt(12,12,2) >>>;
