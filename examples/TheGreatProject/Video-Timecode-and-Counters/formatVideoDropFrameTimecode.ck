// KDN-75.04: format Video Drop Frame Timecode.
@import "../../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "labels across one minute",VideoTimelineSync.timecodeLabel(1799,2),VideoTimelineSync.timecodeLabel(1800,2) >>>;
