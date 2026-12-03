// GIM-28.12: place individual glyphs along a sampled curve.
@import "VectorIO";
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


VectorImage guide;
check(guide.create(96,48) && guide.addPath("M 8 28 Q 48 0 88 28 L 88 29 L 8 29 Z",0x000000,1),"create a curved letter guide");
float points[0];
guide.sampleClosedSubpath(0,0,10,points)=>int count;
check(count>=10,"query the sampled positions");
points.size(count*2);
check(guide.sampleClosedSubpath(0,0,10,points)==count,"sample the guide");
VectorImage lettering;
check(lettering.create(96,48),"create a canvas for glyphs");
["C","U","R","V","E"] @=> string letters[];
// Use every other sample along this quadratic segment.
for(0=>int i;i<letters.size();i++) {
    2*i=>int k;
    points[2*k]=>float x;
    -points[2*k+1]=>float y;
    Math.atan2(-points[2*k+3]-y,points[2*k+2]-x)*180.0/pi=>float angle;
    check(lettering.addText(letters[i],"Sans",12,400,0,x,y,0x203080,1.0) &&
          lettering.rotateShape(i,angle,x,y),"shape and orient each individual glyph");
}
int pixels[96*48*4];
RasterImage image;
check(lettering.shapes()==5 && lettering.exportPixels(96,48,pixels) &&
      image.importPixels(96,48,pixels),"rasterize the lettered curve");
<<< "placed glyphs",lettering.shapes() >>>;
