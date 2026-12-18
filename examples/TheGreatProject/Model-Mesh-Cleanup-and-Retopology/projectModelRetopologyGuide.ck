// BLD-11.05: project a guide mesh without changing its connectivity.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0] @=> float vertices[];
check(mesh.createPolygonMesh(vertices,[4],[0,1,2,3]),"create a square quad");
Model3D guide;
check(guide.createPolygonMesh([0.25,0.25,0.5,1.75,0.25,0.5,1.75,1.75,0.5,0.25,1.75,0.5],
      [4],[0,1,2,3]),"create a quad above the surface");
check(guide.projectTopology(0,mesh,0,0.6),"project to the nearest surface positions");
check(guide.vertexAt(0,2,2)==0 && guide.faceSize(0,0)==4,"verify the geometry");
<<< "mesh result",guide.vertexAt(0,2,2),guide.faceSize(0,0) >>>;
