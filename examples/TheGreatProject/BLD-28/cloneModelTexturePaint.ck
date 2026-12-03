// BLD-28.04: clone a colored texel to another image position.
@import "../../../tools/multimedia/model/ModelTexturePaint.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(2,2),"allocate a texture canvas");

check(ModelTexturePaint.paint(image,@(1,1),@(1,0,0,1)) &&
      ModelTexturePaint.clone(image,@(0,0),image,@(1,1),1.0),"copy a texel within the texture");
check(image.pixelAt(0,0,0)==255 && image.pixelAt(1,1,0)==255,"verify the result");
<<< "result",image.pixelAt(0,0,0),image.pixelAt(1,1,0) >>>;
