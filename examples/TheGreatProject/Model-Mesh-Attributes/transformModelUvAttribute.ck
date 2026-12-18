// BLD-22.04: modify stored UV attributes using an affine matrix.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]),"assign one UV pair per vertex");

check(mesh.transformUV(0,[0.5,0.0,0.25,0.0,0.5,0.25]),"scale and offset the texture coordinates");
float coordinates[6];
check(mesh.exportUV(0,coordinates),"read the transformed UVs");
check(coordinates[0]==0.25 && coordinates[2]==0.75 && coordinates[5]==0.75,"verify the result");
<<< "result",coordinates[0],coordinates[2],coordinates[5] >>>;
