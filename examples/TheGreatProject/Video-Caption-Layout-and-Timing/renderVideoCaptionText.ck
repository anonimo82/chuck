// KDN-68.02: render Video Caption Text.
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
check(graphic.addText("Caption","Sans",16.0,400,0,5.0,19.0,0xffffff,1.0),"add styled title");
VideoCaptionCue cue;
check(cue.configure(100,300,graphic,0,0,64,32) &&
      VideoCaptionCue.render([cue],150,source,result),"render active text cue");
int ink;
for(0=>int y;y<32;y++) for(0=>int x;x<64;x++) if(result.pixelAt(x,y,0)>0) ink++;
<<< "caption ink pixels",ink >>>;
