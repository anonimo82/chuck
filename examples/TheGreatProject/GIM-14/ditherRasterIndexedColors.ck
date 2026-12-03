// GIM-14.17: compare nearest palette matching with error diffusion.
@import "MediaAnalysis";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

[0,0,0,255,255,255,255,255] @=> int palette[];
[100,100,100,255,100,100,100,255,100,100,100,255,100,100,100,255] @=> int pixels[];
int plain[4],diffused[4];
check(MediaPalette.encodeIndexed(4,1,pixels,palette,0,plain) &&
      MediaPalette.encodeIndexed(4,1,pixels,palette,1,diffused),"encode a gray strip with two palette modes");
check(plain[0]+plain[1]+plain[2]+plain[3]==0 && diffused[0]+diffused[1]+diffused[2]+diffused[3]>0,"verify the result");
<<< "result",diffused[0],diffused[1],diffused[2],diffused[3] >>>;
