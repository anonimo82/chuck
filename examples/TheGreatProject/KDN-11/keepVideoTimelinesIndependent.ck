// KDN-11.01: keep Video Timelines Independent.
@import "../../../tools/multimedia/video/VideoTimelineEdit.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
RasterImage image;
check(timeline.create(16,8,24,1,1,1,0) && timeline.addTrack()==0 &&
      image.create(16,8) && image.fill(255,0,0,255) && timeline.still(image,40)==0,"build timeline and source");
check(timeline.place(0,0,3,0,10)==0,"place ten source frames");
VideoTimeline another;
check(another.create(16,8,24,1,1,1,0),"create a separate timeline");
<<< "durations",timeline.durationFrames(),another.durationFrames() >>>;
