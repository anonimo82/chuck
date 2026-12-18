// GIM-14.16: reorder palette slots while keeping decoded colors stable.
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

check(MediaPalette.encodeIndexed(2,1,pixels,palette,0,indices) &&
      MediaPalette.reorderPalette(indices,palette,[1,0]),"swap palette entries and remap their indices");
check(indices[0]==1 && indices[1]==0 && palette[4]==255 && palette[2]==255,"verify the result");
<<< "result",indices[0],indices[1] >>>;
