// BLD-12.04: split triangles using a finite convex cutter.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0] @=> float vertices[];
check(mesh.createMesh(vertices,[0,1,2,0,2,3]),"create a square from two triangles");
Model3D cutter;
check(cutter.createPolygonMesh([1.0,-1.0,-1.0,1.0,3.0,-1.0,1.0,3.0,1.0,1.0,-1.0,1.0],
      [4],[0,1,2,3]),"create a planar cutter in the same coordinate system");

check(mesh.cutWithGeometry(0,cutter,0,0)==2,"split all segments covered by the cutter");
check(mesh.faces(0)==4 && cutter.faces(0)==1,"verify the geometry");
<<< "mesh result",mesh.faces(0),cutter.faces(0) >>>;
