// KDN-64.04: format Video Title Text.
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
check(graphic.addText("Title","Sans",20.0,700,1,5.0,21.0,0xffcc66,1.0),"add styled title");
check(VideoFrameGraphics.vectorOverlay(source,graphic,0.0,0,0,64,32,1.0),"composite vector graphic");
int painted;
for(0=>int y;y<32;y++) for(0=>int x;x<64;x++)
    if(source.pixelAt(x,y,0)>0) painted++;
<<< "pixels with a red component",painted >>>;
