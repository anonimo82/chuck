// GIM-36.13: use layer bounds as the alignment reference for a raster marker.
@import "MediaGeometry";
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage marker;
RasterLayers layers;
check(marker.create(4,2) && marker.fill(200,40,20,255) &&
      layers.addLayer(marker,"Reference",10,8)==0,"place a reference layer");
int bounds[4];
check(layers.layerBounds(1,bounds),"retrieve visible bounds in world coordinates");
bounds[0]+bounds[2]/2.0=>float center;
MediaGeometry.align(center,marker.width(),0.5)=>float x;
check(x==10 && center==12,"derive consistent anchor coordinates from the reference");
<<< "world bound center and aligned origin",center,x >>>;
