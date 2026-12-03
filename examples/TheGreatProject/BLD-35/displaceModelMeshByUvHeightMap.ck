// BLD-35.03: sample a raster channel at mesh UVs to displace vertices.
@import "../../../tools/multimedia/model/ModelTextureMaps.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]),"assign one texture coordinate per vertex");

RasterImage height;
check(height.importPixels(2,2,[0,0,0,255,0,0,0,255,255,0,0,255,0,0,0,255]),"place one bright height sample at U = 0 and V = 0");
Model3D result;
check(ModelTextureMaps.displace(result,mesh,0,height,0,@(0,0,1),0.5),"displace along Z by the sampled height");
check(result.vertexAt(0,0,2)==0.5 && result.vertexAt(0,1,2)==0 && mesh.vertexAt(0,0,2)==0,"verify the result");
<<< "result",result.vertexAt(0,0,2),result.vertexAt(0,1,2) >>>;
