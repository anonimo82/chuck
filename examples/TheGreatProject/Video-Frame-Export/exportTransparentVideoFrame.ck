// KDN-88.02: export Transparent Video Frame.
// Arguments: new-prefix-.
@import "../../../tools/multimedia/video/VideoTimelineExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

VideoTimeline timeline;
RasterImage image;
check(image.create(16,16) && image.fill(255,0,0,128) &&
      timeline.create(16,16,4,1,1,1,0) && timeline.addTrack()==0 &&
      timeline.still(image,4)==0 && timeline.place(0,0,0,0,4)==0, "build a four-frame timeline");
check(VideoTimelineExport.images(timeline,0,1,me.arg(0),0,2,".png",0)==1, "export RGBA frame");
RasterImage decoded;
check(decoded.load(me.arg(0)+"00.png"), "reload frame");
<<< "pixel alpha", decoded.pixelAt(0,0,3) >>>;
