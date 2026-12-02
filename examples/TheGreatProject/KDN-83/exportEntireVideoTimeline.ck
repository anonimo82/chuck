// KDN-83.01: export Entire Video Timeline.
// Arguments: new.mkv.
@import "../../../tools/multimedia/video/VideoTimelineExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply the paths listed in the header");

VideoTimeline timeline;
RasterImage image;
check(image.create(8,8) && image.fill(160,20,20,255) &&
      timeline.create(8,8,4,1,1,1,0) && timeline.addTrack()==0 &&
      timeline.still(image,4)==0 && timeline.place(0,0,0,0,4)==0,"build a four-frame sequence");
check(VideoTimelineExport.movie(timeline,0,timeline.durationFrames(),null,me.arg(0)),"export whole timeline");
<<< "frames requested",timeline.durationFrames() >>>;
