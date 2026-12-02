// KDN-38.01: associate Video Transition Sources.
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
VideoTimelineComposite.transition(timeline,0,1,-1,0,2,0,3,0,0,0)=>int blended;
check(blended>=0,"associate source zero at offset zero and source one at offset two");
<<< "transition frame count", timeline.sources[blended].length >>>;
