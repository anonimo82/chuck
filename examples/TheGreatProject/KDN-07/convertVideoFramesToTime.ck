// KDN-07.04: convert Video Frames To Time.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
check(timeline.create(16,8,24,1,1,1,0),"create video timeline");
<<< "seconds at frame 48 and frame at two seconds",timeline.timeAt(48),timeline.frameAt(2.0) >>>;
