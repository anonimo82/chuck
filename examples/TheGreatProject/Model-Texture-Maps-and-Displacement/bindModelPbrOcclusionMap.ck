// BLD-35.04: upload an ambient occlusion texture to a PBR material.
@import "../../../tools/multimedia/model/ModelTextureMaps.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterImage occlusion;
check(occlusion.importPixels(3,1,[64,64,64,255,128,128,128,255,255,255,255,255]),"prepare three occlusion values");
PBRMaterial pbr;
check(ModelTextureMaps.bind(pbr,null,occlusion),"bind the occlusion texture");
check(pbr.aoMap()!=null && pbr.aoMap().width()==3,"verify the result");
<<< "result",pbr.aoMap().width() >>>;
