// KDN-95.01: queue Video Renders.
// Arguments: new-first.mkv:new-second.mkv.
@import "../../../tools/multimedia/video/VideoTimelineBatch.ck";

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
int rendered;
VideoTimelineBatch.movies(timeline,[0,2],[2,2],null,[me.arg(0),me.arg(1)])=>rendered;
check(rendered==2,"render both queued jobs");
<<< "rendered jobs",rendered >>>;
