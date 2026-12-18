// KDN-29.01: hold Source Video Frames.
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
VideoTimelineRetime.remap(timeline,0,[0.0,0.5,1.0],0)=>int held;
check(held>=0,"use frame hold for fractional source coordinates");
<<< "blue in three output frames",timeline.sources[held].frames[0].pixelAt(0,0,2),
    timeline.sources[held].frames[1].pixelAt(0,0,2),timeline.sources[held].frames[2].pixelAt(0,0,2) >>>;
