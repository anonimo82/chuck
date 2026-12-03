// GIM-14.15: supply a custom palette for nearest-color indexing.
@import "MediaAnalysis";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

[255,0,0,255,0,0,255,255] @=> int palette[];
[250,0,0,255,0,0,240,255] @=> int pixels[];
int indices[2];

check(MediaPalette.encodeIndexed(2,1,pixels,palette,0,indices),"match input colors to a user-defined red and blue palette");
check(indices[0]==0 && indices[1]==1,"verify the result");
<<< "result",palette[4*indices[0]],palette[4*indices[1]+2] >>>;
