// KDN-66.04: animate Video Title Opacity Curve.
@import "../../../tools/multimedia/video/VideoCaptionCue.ck";
@import "../../../tools/multimedia/video/VideoTimelineSync.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source,result;
check(source.create(64,32) && source.fill(0,0,0,255),"create black video frame");
VectorImage graphic;
check(graphic.create(64,32),"create overlay canvas");
check(graphic.addRect(6,5,40,20,0xff8822,1.0),"add a colored vector rectangle");
KeyframeCurve opacity;
check(opacity.add(0,0,"linear") && opacity.add(2,1,"linear"),"configure gradual overlay opacity");
opacity.valueAt(1)=>float mix;
check(VideoFrameGraphics.vectorOverlay(source,graphic,1,0,0,64,32,mix),"sample the animation parameter");
<<< "sampled opacity and red",mix,source.pixelAt(10,10,0) >>>;
