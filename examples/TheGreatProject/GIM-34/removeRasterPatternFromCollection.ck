// GIM-34.08: remove a pattern resource from a caller-owned collection.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage tileA,tileB;
check(tileA.create(2,2) && tileB.create(3,3),"create two pattern resources");
[tileA,tileB] @=> RasterImage patterns[];
check(patterns.size()==2,"store both tiles");
patterns.popBack();
check(patterns.size()==1 && patterns[0].width()==2,"remove the last collection entry");
<<< "remaining pattern count and width",patterns.size(),patterns[0].width() >>>;
