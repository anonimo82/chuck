// KDN-02.03: use Rational Video Frame Rate.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
check(timeline.create(16,8,30000,1001,1,1,0),"use 30000/1001 fps");
<<< "frame 101 in seconds",timeline.timeAt(101),timeline.frameAt(timeline.timeAt(101)) >>>;
