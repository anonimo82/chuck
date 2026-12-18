// KDN-39.01: brighten Video Frame.
@import "../../../tools/multimedia/video/VideoFrameComposite.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(128,64,32,255),"create a colored source frame");
check(VideoFrameComposite.grade(source,result,0,[0.15]),"grade the frame");
<<< "RGB", result.pixelAt(0,0,0), result.pixelAt(0,0,1), result.pixelAt(0,0,2) >>>;
