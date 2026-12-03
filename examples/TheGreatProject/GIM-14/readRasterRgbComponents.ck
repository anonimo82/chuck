// GIM-14.01: read an RGB tuple from a raster pixel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(1,1,[51,102,204,255]),"create a known RGB pixel");
float rgb[3];
for(0=>int channel;channel<3;channel++) image.pixelAt(0,0,channel)/255.0=>rgb[channel];
check(rgb[0]==0.2 && rgb[1]==0.4 && rgb[2]==0.8,"verify the result");
<<< "result",rgb[0],rgb[1],rgb[2] >>>;
