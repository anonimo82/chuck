// KDN-26.01: remap Video Time With Keyframes.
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
KeyframeCurve mapping;
check(mapping.add(0,1,"linear") && mapping.add(1.0/24,0,"linear"),"map the first two output times to source frames one and zero");
VideoTimelineRetime.curve(timeline,0,mapping,2,0)=>int changed;
check(changed>=0,"sample the remap");
<<< "blue channel in resulting frames",timeline.sources[changed].frames[0].pixelAt(0,0,2),
    timeline.sources[changed].frames[1].pixelAt(0,0,2) >>>;
