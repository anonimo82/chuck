// KDN-28.01: convert Video Source Frame Rate.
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
VideoTimelineRetime.convert(timeline,0,0,4,12,1,0)=>int changed;
check(changed>=0,"map four frames from 12 to 24 fps");
<<< "converted frame count",timeline.sources[changed].length >>>;
