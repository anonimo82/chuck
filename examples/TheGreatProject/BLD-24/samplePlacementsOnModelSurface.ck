// BLD-24.04: sample surface positions and orientation normals.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,2.0,0.0,0.0,0.0,2.0,0.0],[0,1,2]),"create a planar triangle");

vec3 points[8],normals[8];
check(mesh.sampleSurfacePlacements(0,412,0.0,points,normals),"sample eight surface locations");
for(0=>int i;i<points.size();i++)
    check(points[i].z==0 && points[i].x>=0 && points[i].y>=0 && points[i].x+points[i].y<=2.00001 &&
          normals[i]==@(0,0,1),"check each location and face normal");
<<< "sample location and normal",points[0],normals[0] >>>;
