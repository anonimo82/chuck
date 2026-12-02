// KDN-06.02: use Video Timeline Proxy.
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
check(timeline.addTrack()==0 && timeline.place(0,0,0,0,2)==0 &&
      timeline.render(1,1,result),"render with the proxy option enabled");
<<< "blue from the proxy", result.pixelAt(0,0,2) >>>;
