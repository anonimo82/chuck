// KDN-44.02: apply Masked Video3d Lut.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source,result;
check(source.create(2,1) && source.fill(255,0,0,255),"create two red pixels");
RasterLUT lut;
check(lut.set(3,2,[0.0,0.0,0.0,0.0,1.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,
                  0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0]) &&
      VideoFrameColor.lut(source,result,[1.0,0.0],lut),"apply 3D LUT only on the left");
<<< "green channel left and right",result.pixelAt(0,0,1),result.pixelAt(1,0,1) >>>;
