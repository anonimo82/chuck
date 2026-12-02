// KDN-74.03: generate Uniform Video Frame.
@import "../../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage frame;
check(frame.create(8,8) && frame.fill(30,60,90,255),"fill a flat color frame");
<<< "red at both corners",frame.pixelAt(0,0,0),frame.pixelAt(7,7,0) >>>;
