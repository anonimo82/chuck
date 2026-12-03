// KDN-75.01: format Video Frame Counter.
@import "../../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "counter at frame 50",VideoFrameGraphics.counter(50,25,10,0) >>>;
