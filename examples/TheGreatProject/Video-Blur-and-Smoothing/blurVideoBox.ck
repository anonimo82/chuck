// KDN-47.02: blur Video Box.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(32,32,32,255) &&
      source.fillRect(3,3,1,1,200,200,200,255),"create a bright impulse");
float empty[0];
check(VideoFrameEffects.blur(source,result,null,1,2,1,empty),"filter the impulse");
<<< "center and neighboring red",result.pixelAt(3,3,0),result.pixelAt(2,3,0),result.pixelAt(3,2,0) >>>;
