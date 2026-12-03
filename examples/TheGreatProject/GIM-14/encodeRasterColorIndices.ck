// GIM-14.03: encode pixels as palette indices and expand them back to RGBA.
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
int decoded[8];
check(MediaPalette.encodeIndexed(2,1,pixels,palette,0,indices) &&
      MediaPalette.decodeIndexed(indices,palette,decoded),"encode and expand two palette entries");
check(indices[0]==0 && indices[1]==1 && decoded[0]==255 && decoded[6]==255,"verify the result");
<<< "result",indices[0],indices[1] >>>;
