// GIM-06.06: set every pixel to selected.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float selection[9];
check(RasterIO.fillSelection(3,3,1.0,selection) && selection[0]==1 && selection[8]==1,"fill the whole selection");
<<< "coverage at opposite corners",selection[0],selection[8] >>>;
