// KDN-27.01: freeze Video Frame.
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
VideoTimelineRetime.freeze(timeline,0,1,90)=>int frozen;
check(frozen>=0,"hold source frame one for 90 timeline frames");
<<< "duration and blue channel",timeline.sources[frozen].length,
    timeline.sources[frozen].frames[0].pixelAt(0,0,2) >>>;
