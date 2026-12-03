// KDN-38.03: composite Overlapping Video Tracks.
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
check(VideoTimelineComposite.between(timeline,0,0,1,0,2,-1,0,0,0)==0 &&
      timeline.render(4,0,result),"create a transition on a third track");
<<< "overlap onset and RGB",timeline.tracks[2].at(0).start,result.pixelAt(0,0,0),result.pixelAt(0,0,2) >>>;
