// KDN-65.02: add Video Title Background.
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
check(graphic.addRect(0,0,64,32,0x114422,1.0),"paint the backdrop");
check(graphic.addText("Title","Sans",16.0,400,0,5.0,19.0,0xffffff,1.0),"add styled title");
check(VideoFrameGraphics.vectorOverlay(source,graphic,0.0,0,0,64,32,1.0),"overlay backdrop and title");
<<< "green channel at backdrop corner",source.pixelAt(0,0,1) >>>;
