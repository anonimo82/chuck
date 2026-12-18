// GIM-06.17: restore saved selection coverage.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

[0.0,0.0,0.0,0.0,0.75,0.0,0.0,0.0,0.0] @=> float saved[];
float selection[9];
check(RasterIO.copySelection(3,3,saved,selection) && selection[4]==0.75,"restore the saved fractional selection");
<<< "restored center coverage",selection[4] >>>;
