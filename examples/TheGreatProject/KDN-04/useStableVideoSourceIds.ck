// KDN-04.02: use Stable Video Source Ids.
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
check(timeline.still(red,12)==0,"register a still source");
check(timeline.still(blue,2)==1 && timeline.folder("Stills",-1)==0 &&
      timeline.setFolder(0,0),"move source zero into a folder");
check(timeline.addTrack()==0 && timeline.place(0,0,0,0,1)==0 &&
      timeline.render(0,0,result),"resolve source zero after reorganizing it");
<<< "red channel",result.pixelAt(0,0,0) >>>;
