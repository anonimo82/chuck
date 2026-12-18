// KDN-20.02: overwrite Video Frames Within Region.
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
VideoTimelineEdit.copy(timeline,0,0) @=> MediaTimelineRegion copied;
check(copied!=null,"copy the head region");
check(VideoTimelineEdit.paste(timeline,0,copied,2,1),"overwrite while preserving outside frames");
<<< "duration after editing",timeline.durationFrames() >>>;
