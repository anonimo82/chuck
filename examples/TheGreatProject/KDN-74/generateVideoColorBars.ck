// KDN-74.01: generate Video Color Bars.
@import "../../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage bars;
check(VideoFrameGraphics.colorBars(bars,8,2),"generate color bars");
<<< "red at stripe one and blue at stripe six",bars.pixelAt(1,0,0),bars.pixelAt(6,0,2) >>>;
