// BLD-35.01: derive a tangent-space normal map from a raster height ramp.
@import "../../../tools/multimedia/model/ModelTextureMaps.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage height,normals;
check(height.importPixels(3,1,[0,0,0,255,128,0,0,255,255,0,0,255]),"build a scalar height ramp");
check(ModelTextureMaps.bump(height,normals,0,4),"convert height differences to encoded normals");
check(normals.width()==3 && normals.pixelAt(1,0,0)<127 && normals.pixelAt(1,0,2)>127,"verify the result");
<<< "result",normals.pixelAt(1,0,0),normals.pixelAt(1,0,2) >>>;
