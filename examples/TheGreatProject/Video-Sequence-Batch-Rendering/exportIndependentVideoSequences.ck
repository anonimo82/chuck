// KDN-84.02: export Independent Video Sequences.
// Arguments: new-red.mkv:new-blue.mkv.
@import "../../../tools/multimedia/video/VideoTimelineExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"supply the paths listed in the header");

VideoTimeline timeline;
RasterImage image;
check(image.create(8,8) && image.fill(160,20,20,255) &&
      timeline.create(8,8,4,1,1,1,0) && timeline.addTrack()==0 &&
      timeline.still(image,4)==0 && timeline.place(0,0,0,0,4)==0,"build a four-frame sequence");
VideoTimeline another;
check(image.fill(20,20,160,255) && another.create(8,8,4,1,1,1,0) &&
      another.addTrack()==0 && another.still(image,2)==0 && another.place(0,0,0,0,2)==0,
      "create a separate two-frame blue sequence");
check(VideoTimelineExport.movie(timeline,0,4,null,me.arg(0)) &&
      VideoTimelineExport.movie(another,0,2,null,me.arg(1)),"export both sequences");
<<< "independent durations",timeline.durationFrames(),another.durationFrames() >>>;
