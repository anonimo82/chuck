// KDN-65.03: gradient Video Title Graphic.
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
check(graphic.setGradient(0,0,0,[0.0,0.0,1.0,0.0],[0.0,0.0,1.0,1.0,16777215.0,1.0]),"set a left-to-right gradient");
check(VideoFrameGraphics.vectorOverlay(source,graphic,0.0,0,0,64,32,1.0),"render gradient");
<<< "red near left and right edges",source.pixelAt(8,10,0),source.pixelAt(43,10,0) >>>;
