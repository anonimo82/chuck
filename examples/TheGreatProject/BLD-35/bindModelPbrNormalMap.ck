// BLD-35.02: upload a normal texture to an existing PBR material.
@import "../../../tools/multimedia/model/ModelTextureMaps.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage normals;
check(normals.importPixels(2,1,[128,128,255,255,64,128,224,255]),"prepare the encoded normal texture");
PBRMaterial pbr;
check(ModelTextureMaps.bind(pbr,normals,null),"bind the normal texture");
check(pbr.normalMap()!=null && pbr.normalMap().width()==2,"verify the result");
<<< "result",pbr.normalMap().width() >>>;
