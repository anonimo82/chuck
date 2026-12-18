// GIM-10.13: sample a vector path into a raster brush trajectory.
@import "RasterIO";
@import "VectorIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.create(16,16),"create a transparent canvas");
RasterImage tip;
check(tip.create(1,1) && tip.fill(255,255,255,255),"create a solid brush tip");
VectorImage guide;
float points[0];
check(guide.create(16,16) && guide.addPath("M 3 3 L 12 3 L 12 12 L 3 12 Z",0xffffff,1.0),"create a closed path");
guide.sampleClosedSubpath(0,0,4,points)=>int count;
check(count>=4,"query the number of path vertices");
points.size(count*2);
check(guide.sampleClosedSubpath(0,0,4,points)==count,"sample into an exactly sized array");
float stroke[0];
// Contour sampling uses an upward Y axis. Restore raster coordinates.
for(0=>int i;i<count;i++) stroke<<points[2*i]<<(-points[2*i+1]);
stroke<<points[0]<<(-points[1]);
check(image.brushStroke(tip,stroke,1,0.0,1,1,0,0),"paint the stroke");
check(image.pixelAt(8,3,3)==255 && image.pixelAt(8,8,3)==0,"verify the painted pixels");
<<< "sampled pixel values",image.pixelAt(8,3,3),image.pixelAt(8,8,3) >>>;
