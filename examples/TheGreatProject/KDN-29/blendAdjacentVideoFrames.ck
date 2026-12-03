// KDN-29.02: blend Adjacent Video Frames.
@import "../../../tools/multimedia/video/VideoTimelineRetime.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
RasterImage red, blue;
check(timeline.create(16,8,24,1,1,1,0) && red.create(16,8) && red.fill(255,0,0,255) &&
      blue.create(16,8) && blue.fill(0,0,255,255),"build two source images");
check(timeline.sequence([red,blue,red,blue])==0,"make an alternating frame sequence");
VideoTimelineRetime.remap(timeline,0,[0.5],1)=>int blend;
check(blend>=0,"blend halfway between red and blue");
timeline.sources[blend].frames[0] @=> RasterImage frame;
<<< "blended red and blue",frame.pixelAt(0,0,0),frame.pixelAt(0,0,2) >>>;
