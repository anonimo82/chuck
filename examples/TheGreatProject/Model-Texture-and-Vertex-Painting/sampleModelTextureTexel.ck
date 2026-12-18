// BLD-28.05: sample normalized color and alpha from a texture.
@import "../../../tools/multimedia/model/ModelTexturePaint.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(2,2),"allocate a texture canvas");

check(image.setPixel(1,0,255,128,0,64),"assign a sample texel");
ModelTexturePaint.sample(image,@(1,0))=>vec4 rgba;
check(rgba.x==1 && Math.fabs(rgba.y-128.0/255)<0.00001 && Math.fabs(rgba.w-64.0/255)<0.00001,"verify the result");
<<< "result",rgba >>>;
