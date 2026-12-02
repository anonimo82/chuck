// GIM-07.10: translate a path before rasterizing it.
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

VectorImage pathImage;
check(pathImage.create(8,8),"create the path canvas");
check(pathImage.addPath("M 1 1 L 3 1 L 3 3 L 1 3 Z",0xc05030,1.0),"create the path geometry");

int alpha[64];
check(pathImage.translateShape(0,4,0) && pathImage.exportAlpha(8,8,alpha) &&
      alpha[9]==0 && alpha[13]==255,"verify the translated path coverage");
<<< "alpha at the original and new points",alpha[9],alpha[13] >>>;
