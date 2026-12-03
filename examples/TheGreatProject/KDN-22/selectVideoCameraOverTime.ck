// KDN-22.02: select Video Camera Over Time.
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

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
check(timeline.still(red,10)==0 && timeline.still(blue,10)==1 && timeline.addTrack()==0,
      "register two camera sources");
check(VideoTimelineSync.cameras(timeline,0,[0,1],[0,2],[0,4],8),
      "switch to camera one with a two-frame source offset");
RasterImage frame;
check(timeline.render(3,0,frame),"render before switch");
<<< "red before switch",frame.pixelAt(0,0,0) >>>;
check(timeline.render(4,0,frame),"render after switch");
<<< "blue after switch",frame.pixelAt(0,0,2) >>>;
