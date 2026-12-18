// KDN-03.05: add Video Timeline Image Sequence.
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
      timeline.place(0,0,0,0,2)==0 && timeline.render(1,0,result),"render image sequence frame 1");
<<< "blue channel",result.pixelAt(0,0,2) >>>;
