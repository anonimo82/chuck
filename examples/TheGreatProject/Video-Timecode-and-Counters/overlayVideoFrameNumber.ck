// KDN-75.03: overlay Video Frame Number.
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
42=>int frameIndex;
check(graphic.addText(Std.itoa(frameIndex),"Sans",16.0,700,0,5.0,19.0,0xffffff,1.0),"convert the frame index to overlay text");
check(VideoFrameGraphics.vectorOverlay(source,graphic,0.0,0,0,64,32,1.0),"composite vector graphic");
int painted;
for(0=>int y;y<32;y++) for(0=>int x;x<64;x++)
    if(source.pixelAt(x,y,0)>0) painted++;
<<< "pixels with a red component",painted >>>;
