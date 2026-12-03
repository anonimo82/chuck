// KDN-88.03: number Exported Video Frames.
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
check(VideoTimelineExport.images(timeline,0,2,me.arg(0),17,4,".png",0)==2, "export numbered frames");
<<< "output files", me.arg(0)+"0017.png", me.arg(0)+"0018.png" >>>;
