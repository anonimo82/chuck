// KDN-07.03: place Video Timeline Interval.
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
check(timeline.sequence([red,blue])==0 && timeline.addTrack()==0 &&
      timeline.place(0,0,1,4,1)==0 && timeline.render(4,0,result),"place source frame one at timeline frame four");
<<< "blue at timeline frame four",result.pixelAt(0,0,2) >>>;
