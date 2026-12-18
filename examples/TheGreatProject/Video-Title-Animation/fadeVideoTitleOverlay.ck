// KDN-66.03: fade Video Title Overlay.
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
check(VideoFrameGraphics.vectorOverlay(source,graphic,0.0,0,0,64,32,0.5),"render at half opacity");
<<< "half-strength red",source.pixelAt(10,10,0) >>>;
