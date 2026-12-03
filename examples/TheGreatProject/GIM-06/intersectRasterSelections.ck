// GIM-06.10: retain pixels selected by both masks.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

[1.0,1.0,0.0] @=> float firstMask[];
[0.0,1.0,1.0] @=> float otherMask[];
float result[3];
check(RasterIO.combineSelections(3,1,firstMask,otherMask,result,1),"apply the selected coverage operation");
check(result[0]==0.0 && result[1]==1.0 && result[2]==0.0,"verify the three output values");
<<< "coverage after combination",result[0],result[1],result[2] >>>;
