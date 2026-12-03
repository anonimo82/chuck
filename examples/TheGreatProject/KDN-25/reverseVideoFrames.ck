// KDN-25.01: reverse Video Frames.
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
VideoTimelineRetime.rate(timeline,0,0,4,-1,0)=>int changed;
check(changed>=0,"retime source frame order");
<<< "duration and first frame channels",timeline.sources[changed].length,
    timeline.sources[changed].frames[0].pixelAt(0,0,0),
    timeline.sources[changed].frames[0].pixelAt(0,0,2) >>>;
