// KDN-06.01: generate Video Timeline Proxy.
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
check(timeline.sequence([red,blue])==0 && timeline.makeProxy(0,8,4,1),"make half-size proxies");
<<< "original and proxy widths",timeline.sources[0].frames[0].width(),timeline.sources[0].proxies[0].width() >>>;
