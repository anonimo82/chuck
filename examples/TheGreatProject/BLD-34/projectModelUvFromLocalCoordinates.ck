// BLD-34.03: derive planar UVs from local mesh coordinates.
@import "../../../tools/multimedia/model/ModelUVLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");

float localFrame[0], coords[6];
check(ModelUVLayout.project(mesh,0,0,localFrame) && mesh.exportUV(0,coords),"project local X and Y onto U and V");
check(coords[0]==0 && coords[2]==1 && coords[5]==1,"verify the result");
<<< "result",coords[0],coords[2],coords[5] >>>;
