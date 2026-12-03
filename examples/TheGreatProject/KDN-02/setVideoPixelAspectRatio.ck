// KDN-02.02: set Video Pixel Aspect Ratio.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
check(timeline.create(16,8,24,1,2,1,0),"use a two-to-one pixel aspect ratio");
<<< "display aspect ratio",timeline.imageAspect() >>>;
