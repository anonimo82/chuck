// KDN-22.01: synchronize Video Camera Origins.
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
<<< "synchronized second-camera source offset",timeline.tracks[0].at(1).offset >>>;
