// KDN-03.06: generate Video Timeline Graphic.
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
check(timeline.generated(graphic,4)==0 && timeline.addTrack()==0 &&
      timeline.place(0,0,0,0,4)==0 && timeline.render(2,0,result),"sample a vector generator");
<<< "generated green channel",result.pixelAt(0,0,1) >>>;
