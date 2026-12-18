// KDN-65.05: shadow Video Title Graphic.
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
check(graphic.addRect(8,7,30,18,0x555555,1.0) && graphic.addRect(6,5,30,18,0xffffff,1.0),
      "place a dark offset duplicate behind the title block");
check(VideoFrameGraphics.vectorOverlay(source,graphic,0.0,0,0,64,32,1.0),"render shadow and shape");
<<< "shadow and foreground red",source.pixelAt(36,24,0),source.pixelAt(10,10,0) >>>;
