// KDN-33.04: animate Video Transition Mask.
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
RasterImage black, gray, white;
check(black.create(5,5) && black.fill(0,0,0,255) && gray.create(5,5) && gray.fill(128,128,128,255) &&
      white.create(5,5) && white.fill(255,255,255,255) && timeline.sequence([black,gray,white])==2,
      "register an animated matte");
VideoTimelineComposite.transition(timeline,0,1,2,0,0,0,3,5,0,0)=>int changed;
check(changed>=0,"sample the matte on each frame");
<<< "blue as the matte changes",timeline.sources[changed].frames[0].pixelAt(0,0,2),
    timeline.sources[changed].frames[1].pixelAt(0,0,2),timeline.sources[changed].frames[2].pixelAt(0,0,2) >>>;
