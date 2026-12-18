// KDN-84.01: render Multiple Video Intervals.
// Arguments: new-first.mkv:new-second.mkv.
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
check(VideoTimelineExport.movie(timeline,0,2,null,me.arg(0)) &&
      VideoTimelineExport.movie(timeline,2,2,null,me.arg(1)),"write two distinct intervals");
<<< me.arg(0),me.arg(1) >>>;
