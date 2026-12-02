// KDN-39.05: set Video Frame Levels.
@import "../../../tools/multimedia/video/VideoFrameComposite.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(128,64,32,255),"create a colored source frame");
check(VideoFrameComposite.grade(source,result,4,[0.1,0.9,1.0,0.0,1.0]),"grade the frame");
<<< "RGB", result.pixelAt(0,0,0), result.pixelAt(0,0,1), result.pixelAt(0,0,2) >>>;
