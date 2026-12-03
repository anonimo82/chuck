// KDN-87.02: export Video Without Audio.
// Arguments: new.mkv.
@import "../../../tools/multimedia/video/VideoTimelineExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

VideoTimeline timeline;
RasterImage image;
check(image.create(16,16) && image.fill(255,0,0,128) &&
      timeline.create(16,16,4,1,1,1,0) && timeline.addTrack()==0 &&
      timeline.still(image,4)==0 && timeline.place(0,0,0,0,4)==0, "build a four-frame timeline");
check(VideoTimelineExport.movie(timeline,0,4,null,me.arg(0)), "write video without PCM");
<<< "video frames", timeline.durationFrames() >>>;
