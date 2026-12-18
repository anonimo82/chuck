// KDN-16.02: change Video Source Out Point.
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
check(VideoTimelineEdit.setInOut(timeline,0,0,3,8),"end before source frame eight");
timeline.tracks[0].at(0) @=> MediaTimelineRegion region;
<<< "exclusive source out point",region.offset+region.length >>>;
