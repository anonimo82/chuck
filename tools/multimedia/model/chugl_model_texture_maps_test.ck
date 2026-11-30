@import "ChuGL";
@import "ModelIO";
@import "RasterIO";
@import "./ModelTextureMaps.ck";

fun void check(int passed, string label) {
    if(passed) <<< "PASS", label >>>;
    else <<< "FAIL", label >>>;
}

RasterImage heightMap, normals, occlusion;
check(heightMap.importPixels(2,2,[255,0,0,255,255,0,0,255,255,0,0,255,255,0,0,255]) &&
      occlusion.importPixels(1,1,[128,128,128,255]), "map fixtures");
int normalPixels[16];
check(ModelTextureMaps.bump(heightMap,normals,0,4) && normals.exportPixels(normalPixels) &&
      normalPixels[2]==255 && normalPixels[0]>=127 && normalPixels[0]<=128, "flat bump");
PBRMaterial pbr;
check(ModelTextureMaps.bind(pbr,normals,occlusion) &&
      pbr.normalMap().width()==2 && pbr.aoMap().width()==1, "PBR map binding");
Model3D base, displaced;
check(base.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]) &&
      base.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]) &&
      ModelTextureMaps.displace(displaced,base,0,heightMap,0,@(0.0,0.0,1.0),0.5) &&
      displaced.vertexAt(0,0,2)==0.5 && base.vertexAt(0,0,2)==0.0, "UV displacement");
