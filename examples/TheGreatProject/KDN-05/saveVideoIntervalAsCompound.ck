// KDN-05.02: save Video Interval As Compound.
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
check(timeline.addTrack()==0 && timeline.place(0,0,0,0,12)==0,"place the still on a video track");
check(timeline.still(blue,12)==1 && timeline.addTrack()==1 &&
      timeline.place(1,1,0,0,12)==0,"place blue above red");
timeline.compound(2,4)=>int snapshot;
check(snapshot==2 && timeline.showTrack(1,0) &&
      timeline.place(0,snapshot,0,12,4)==1 && timeline.render(12,0,result),"reuse the rendered snapshot");
<<< "blue in snapshot after hiding original",result.pixelAt(0,0,2) >>>;
