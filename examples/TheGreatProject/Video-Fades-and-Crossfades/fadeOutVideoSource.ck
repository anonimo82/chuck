// KDN-31.03: fade Out Video Source.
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
VideoTimelineComposite.fade(timeline,0,0,3,0,0)=>int faded;
check(faded>=0,"make an independent fade");
<<< "first and last red",timeline.sources[faded].frames[0].pixelAt(0,0,0),
    timeline.sources[faded].frames[2].pixelAt(0,0,0) >>>;
