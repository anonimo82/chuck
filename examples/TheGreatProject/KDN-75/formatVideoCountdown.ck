// KDN-75.02: format Video Countdown.
@import "../../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "countdown two seconds after start",VideoFrameGraphics.counter(50,25,10,1) >>>;
