// KDN-10.03: offset Video Timeline Region Source.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
check(timeline.create(16,8,24,1,1,1,0),"create video timeline");
RasterImage red, blue, result;
check(red.create(16,8) && red.fill(255,0,0,255) &&
      blue.create(16,8) && blue.fill(0,0,255,255),"create two stills");
check(timeline.still(red,12)==0,"register a still source");
check(timeline.addTrack()==0 && timeline.place(0,0,3,7,2)==0,"use two frames beginning at source frame three");
timeline.tracks[0].at(0) @=> MediaTimelineRegion region;
<<< "source offset and timeline frame",region.offset, region.start >>>;
