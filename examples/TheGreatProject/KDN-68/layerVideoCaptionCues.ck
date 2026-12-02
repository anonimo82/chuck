// KDN-68.05: layer Video Caption Cues.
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
check(graphic.addRect(0,0,64,32,0xff0000,1.0),"create red cue artwork");
VideoCaptionCue cue;
check(cue.configure(100,300,graphic,5,4,32,16),"set cue interval and rectangle");
VectorImage blue;
VideoCaptionCue later;
check(blue.create(8,8) && blue.addRect(0,0,8,8,0x0000ff,1.0) &&
      later.configure(200,400,blue,8,8,8,8) && VideoCaptionCue.render([cue,later],250,source,result),
      "render the later cue on top of the earlier one");
<<< "earlier red and overlap blue",result.pixelAt(5,4,0),result.pixelAt(8,8,2) >>>;
