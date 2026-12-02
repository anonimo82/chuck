// KDN-68.04: position Video Caption Cue.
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
check(VideoCaptionCue.render([cue],150,source,result),"render the active cue at its configured position");
<<< "before and at cue origin",result.pixelAt(4,4,0),result.pixelAt(5,4,0) >>>;
