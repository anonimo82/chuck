// GIM-03.03: use seeded binary coverage for a raster dissolve.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;

int source[32];
for(0=>int i;i<8;i++) {
    255=>source[4*i];
    255=>source[4*i+3];
}
RasterImage repeatImage;
check(image.create(8,1) && repeatImage.create(8,1) &&
      image.compositeDissolve(0,0,8,1,source,0.5,123) &&
      repeatImage.compositeDissolve(0,0,8,1,source,0.5,123),"apply the dissolve twice with the same seed");
0=>int opaque;
for(0=>int i;i<8;i++) {
    image.pixelAt(i,0,3)=>int alpha;
    check(alpha==repeatImage.pixelAt(i,0,3) && (alpha==0 || alpha==255),"verify repeatable binary coverage");
    if(alpha==255) opaque++;
}
check(opaque>0 && opaque<8,"retain only some of the source pixels");
<<< "opaque pixels out of eight",opaque >>>;
