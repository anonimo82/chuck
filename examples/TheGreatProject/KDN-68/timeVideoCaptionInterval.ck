// KDN-68.01: time Video Caption Interval.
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
check(VideoCaptionCue.render([cue],100,source,result),"render at inclusive start");
<<< "red at start",result.pixelAt(5,4,0) >>>;
check(VideoCaptionCue.render([cue],300,source,result),"render at exclusive end");
<<< "red at end",result.pixelAt(5,4,0) >>>;
