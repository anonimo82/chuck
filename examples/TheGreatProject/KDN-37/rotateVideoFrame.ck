// KDN-37.02: rotate Video Frame.
@import "../../../tools/multimedia/video/VideoTimelineComposite.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage dot, result;
check(dot.create(5,5) && dot.fill(0,0,0,0) && dot.fillRect(2,1,1,1,255,0,0,255),"draw one red pixel");
check(VideoFrameComposite.transform(dot,result,0,0,90,1),"transform the frame around its center");
<<< "red at predicted position",result.pixelAt(3,2,0) >>>;
