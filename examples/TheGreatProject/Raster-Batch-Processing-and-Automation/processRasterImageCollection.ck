// GIM-35.04: build and inspect an array of raster resources.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage warm,cool;
check(warm.importPixels(1,1,[200,50,20,255]) &&
      cool.importPixels(1,1,[20,50,200,255]),"build two image resources");
RasterImage collection[0];
collection<<warm<<cool;
0=>int redSum;
for(auto item : collection) item.pixelAt(0,0,0)+=>redSum;
check(collection.size()==2 && redSum==220,"aggregate data across the image collection");
<<< "image count and sum of red samples",collection.size(),redSum >>>;
