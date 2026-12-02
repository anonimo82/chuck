// KDN-91.01: keyframe video effect.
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
for(0 => int frame; frame < 3; frame++) {
    frame * 0.5 => float seconds;
    chain.render(source,seconds,result);
    <<< seconds, result.pixelAt(0,0,0) >>>;
}
chain.render(source,0.5,result);
<<< "source and rendered red", source.pixelAt(0,0,0), result.pixelAt(0,0,0) >>>;
