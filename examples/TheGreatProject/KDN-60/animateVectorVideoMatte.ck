// KDN-60.01: animate Vector Video Matte.
// Arguments: progress.curve. Use values in [0,1].
@import "../../../tools/multimedia/video/VideoFrameHistory.ck";
@import "../../../tools/multimedia/video/VideoFrameMotion.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(0,0,0,255) &&
      source.setPixel(2,3,200,30,10,255),"make a test frame");
check(source.fill(0,255,0,128) && source.setPixel(3,3,224,224,224,128),"create green and gray samples");
check(me.args()==1,"supply a normalized progress curve file");
VectorImage shape;
check(shape.create(7,7) && shape.addRect(0,0,2,2,0xffffff,1) &&
      shape.setMotionPath([0],"M 1 1 L 4 4",me.arg(0),0,16),"attach a motion path to the mask");
check(VideoFrameMatte.animated(source,result,shape,0),"sample start of matte");
<<< "start alpha at two landmarks",result.pixelAt(1,1,3),result.pixelAt(4,4,3) >>>;
check(VideoFrameMatte.animated(source,result,shape,2),"sample end of matte");
<<< "end alpha at the same landmarks",result.pixelAt(1,1,3),result.pixelAt(4,4,3) >>>;
