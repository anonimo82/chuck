// KDN-90.01: reorder video effects.
@import "../../../tools/multimedia/video/VideoFrameChain.ck";

class LiftRed extends VideoFrameEffect {
    KeyframeCurve curve;
    fun int process(RasterImage frame, float seconds) {
        return frame.setPixel(0,0,frame.pixelAt(0,0,0)+curve.valueAt(seconds)$int,0,0,255);
    }
}
class DoubleRed extends VideoFrameEffect {
    fun int process(RasterImage frame, float seconds) {
        return frame.setPixel(0,0,2*frame.pixelAt(0,0,0),0,0,255);
    }
}

RasterImage source, result;
source.create(1,1);
source.fill(20,0,0,255);
LiftRed lift;
DoubleRed doubleRed;
lift.curve.add(0,0,"linear");
lift.curve.add(1,20,"linear");
VideoFrameChain chain;
chain.add(lift);
chain.add(doubleRed);
chain.render(source,0.5,result);
<<< "before moving", result.pixelAt(0,0,0) >>>;
chain.move(0,1);
chain.render(source,0.5,result);
<<< "source and rendered red", source.pixelAt(0,0,0), result.pixelAt(0,0,0) >>>;
