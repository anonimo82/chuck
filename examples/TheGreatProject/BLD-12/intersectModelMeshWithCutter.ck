// BLD-12.02: compute section segments limited to a cutter face.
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
check(cutter.createPolygonMesh([1.0,0.5,-1.0,1.0,1.5,-1.0,1.0,1.5,1.0,1.0,0.5,1.0],
      [4],[0,1,2,3]),"create a planar cutter in the same coordinate system");
float segments[12];
check(mesh.intersectCutter(0,cutter,0,0,segments)==2,"clip the section segments to the cutter");
check(segments[0]==1 && Math.min(segments[1],segments[4])==0.5 && Math.max(segments[7],segments[10])==1.5,"verify the geometry");
<<< "mesh result",segments[0],segments[1],segments[10] >>>;
