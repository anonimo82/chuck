// KDN-03.04: sample Vector Animation For Video.
@import "../../../tools/multimedia/video/VideoTimeline.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VideoTimeline timeline;
check(timeline.create(16,8,24,1,1,1,0),"create video timeline");
VectorImage graphic;
check(graphic.create(16,8) && graphic.addRect(0,0,8,8,0x00ff00,1.0)>=0,"build vector artwork");
RasterImage result;
check(graphic.setNodeCurve([0],0,me.dir()+"../data/vector-motion.curve") &&
      timeline.generated(graphic,32)==0 && timeline.addTrack()==0 &&
      timeline.place(0,0,0,0,32)==0,"place animated vector source");
check(timeline.render(0,0,result),"sample animation start");
<<< "green at left/H0", result.pixelAt(0,0,1) >>>;
check(timeline.render(24,0,result),"sample after one second");
<<< "green at left/H1", result.pixelAt(0,0,1) >>>;
