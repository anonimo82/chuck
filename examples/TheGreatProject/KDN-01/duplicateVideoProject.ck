// KDN-01.04: duplicate Video Project.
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
timeline.duplicate() @=> VideoTimeline copy;
check(copy!=null && copy.showTrack(0,0),"hide the copied track only");
check(timeline.render(0,0,result),"render original after editing copy");
<<< "original red and copy duration",result.pixelAt(0,0,0),copy.durationFrames() >>>;
