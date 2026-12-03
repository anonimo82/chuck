// KDN-14.03: categorize Video Timeline Marker.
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
check(timeline.addMarker(3,3,7)==0,"add timeline marker");
<<< "category", timeline.marks[0].category >>>;
