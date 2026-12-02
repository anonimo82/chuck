// KDN-64.02: position Video Title Text.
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
check(graphic.addText("Title","Sans",16.0,400,0,21.0,24.0,0xffffff,1.0),"add styled title");
check(VideoFrameGraphics.vectorOverlay(source,graphic,0.0,0,0,64,32,1.0),"render at the chosen baseline");
int minX;
for(0=>int x;x<64;x++) {
    for(0=>int y;y<32;y++) if(source.pixelAt(x,y,0)>0) { x=>minX; break; }
    if(minX>0) break;
}
<<< "first visible x",minX >>>;
