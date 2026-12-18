// GLX-26.15: export Vector Movie.
// Arguments: new.mkv.
@import "../../../tools/multimedia/video/VideoTimelineExport.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the output argument listed in the header");
me.arg(0) => string output;

VectorImage image;
check(image.create(32,32) && image.addRect(1,1,8,8,0xff0000,1.0), "create vector rectangle");
check(image.setNodeCurve([0],0,me.dir()+"../data/vector-motion.curve"), "attach horizontal motion");

VideoTimeline timeline;
check(timeline.create(32,32,4,1,1,1,0) && timeline.addTrack()==0 &&
      timeline.generated(image,4)==0 && timeline.place(0,0,0,0,4)==0, "place an animated vector source");
check(VideoTimelineExport.movie(timeline,0,4,null,output), "export vector example");
<<< "output", output >>>;
