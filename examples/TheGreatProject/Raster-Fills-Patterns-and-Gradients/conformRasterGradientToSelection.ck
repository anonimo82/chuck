// GIM-12.14: use distance to a selected rectangle edge as the gradient field.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
[0.0,1.0,0.0,0.0,1.0,1.0,0.0,0.0,1.0,1.0] @=> float stops[];

float coverage[49],distance[49];
check(image.create(7,7) && RasterIO.selectShape(7,7,1,1,5,5,0,coverage),"select the inner five-by-five square");
for(1=>int y;y<=5;y++) for(1=>int x;x<=5;x++) {
    Math.min(Math.min(x-1,5-x),Math.min(y-1,5-y))/2.0=>distance[y*7+x];
}
check(image.paintGradient(coverage,stops,distance,7,0,0,0,1.0,0),"color by distance from the selected border");
check(image.pixelAt(1,1,0)==255 && image.pixelAt(3,3,2)==255 && image.pixelAt(0,0,3)==0,
      "paint the rim red and center blue");
<<< "rim red, center blue and outside alpha",image.pixelAt(1,1,0),image.pixelAt(3,3,2),image.pixelAt(0,0,3) >>>;
