// KDN-37.04: animate Video Frame Transform.
@import "../../../tools/multimedia/video/VideoTimelineComposite.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage dot, result;
check(dot.create(5,5) && dot.fill(0,0,0,0) && dot.fillRect(2,1,1,1,255,0,0,255),"draw one red pixel");
KeyframeCurve x,y,rotation,zoom;
check(x.add(0,0,"linear") && x.add(1,1,"linear") && y.add(0,0,"linear") &&
      rotation.add(0,0,"linear") && zoom.add(0,1,"linear"),"build transform curves");
check(VideoFrameComposite.animated(dot,result,1,x,y,rotation,zoom),"sample after one second");
<<< "red one pixel to the right",result.pixelAt(3,1,0) >>>;
