// KDN-18.01: roll Video Edit Point.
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
check(VideoTimelineEdit.split(timeline,0,0,4),"split at frame four");
check(VideoTimelineEdit.roll(timeline,0,0,1,2),"move the shared edit two frames later");
<<< "new joint and unchanged end",timeline.tracks[0].at(1).start,timeline.durationFrames() >>>;
