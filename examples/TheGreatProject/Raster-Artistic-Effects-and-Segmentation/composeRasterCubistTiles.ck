// GIM-24.03: compose a cubist-style study with rotated polygons sampled from a source.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage source, image;
check(source.importPixels(2,2,[255,90,35,255,60,130,220,255,210,65,125,255,85,200,135,255]),
      "prepare a four-color source");
check(image.create(12,12) && image.fill(240,230,200,255), "create the background");
float tile[8];
float coverage[144];
[-2.2,-2.2, 2.2,-2.2, 2.2,2.2, -2.2,2.2] @=> float corners[];
for(0=>int i; i<4; i++) {
    3.0+6.0*(i%2)=>float cx;
    3.0+6.0*(i/2)=>float cy;
    (i%2==0?0.35:-0.35)=>float angle;
    for(0=>int k; k<8; 2 +=> k) {
        corners[k]*Math.cos(angle)-corners[k+1]*Math.sin(angle)+cx=>tile[k];
        corners[k]*Math.sin(angle)+corners[k+1]*Math.cos(angle)+cy=>tile[k+1];
    }
    check(RasterIO.selectPolygon(12,12,tile,coverage), "select the rotated tile");
    check(image.paintSelection(coverage,source.pixelAt(i%2,i/2,0),source.pixelAt(i%2,i/2,1),
          source.pixelAt(i%2,i/2,2),1.0,0), "paint the sampled tile color");
}
check(image.pixelAt(3,3,0)==255 && image.pixelAt(9,9,1)==200 && image.pixelAt(6,6,0)==240,
      "retain distinct tile centers and a gap");
<<< "tile colors and background", image.pixelAt(3,3,0),image.pixelAt(9,9,1),image.pixelAt(6,6,0) >>>;
