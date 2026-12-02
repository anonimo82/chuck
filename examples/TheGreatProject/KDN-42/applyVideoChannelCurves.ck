// KDN-42.02: apply Video Channel Curves.
@import "../../../tools/multimedia/video/VideoFrameEffects.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage source, result;
check(source.create(7,7) && source.fill(128,64,32,255),"create a colored source frame");
float table[768];
for(0=>int i;i<256;i++) {
    0.0=>table[i];
    i/255.0=>table[256+i];
    (255-i)/255.0=>table[512+i];
}
check(VideoFrameColor.curves(source,result,null,table),"use separate red, green and blue curves");
<<< "RGB", result.pixelAt(0,0,0), result.pixelAt(0,0,1), result.pixelAt(0,0,2) >>>;
