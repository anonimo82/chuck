// KDN-12.01: nest Video Timeline.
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
VideoTimeline parent;
RasterImage rendered;
check(parent.create(16,8,24,1,1,1,0) && parent.addTrack()==0 && parent.nest(timeline)==0 &&
      parent.place(0,0,2,1,4)==0 && parent.render(1,0,rendered),"render nested footage");
<<< "nested frame red",rendered.pixelAt(0,0,0) >>>;
