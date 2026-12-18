// KDN-38.02: order Video Composite Tracks.
@import "../../../tools/multimedia/video/VideoTimelineComposite.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage red, blue, result;
check(red.create(5,5) && red.fill(255,0,0,255) && blue.create(5,5) &&
      blue.fill(0,0,255,255),"create two frames");
VideoTimeline timeline;
check(timeline.create(5,5,24,1,1,1,0) && timeline.still(red,6)==0 &&
      timeline.still(blue,6)==1,"register two sources");
check(timeline.addTrack()==0 && timeline.addTrack()==1 && timeline.addTrack()==2 &&
      timeline.place(0,0,0,0,6)==0 && timeline.place(1,1,0,3,3)==0,"place overlapping clips");
check(timeline.render(4,0,result),"render overlap with blue on top");
<<< "blue before reordering",result.pixelAt(0,0,2) >>>;
check(timeline.moveTrack(1,0) && timeline.render(4,0,result),"move blue below red");
<<< "blue after reordering",result.pixelAt(0,0,2) >>>;
