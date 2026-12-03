// BLD-19.06: replace polygon edges with joined geometric struts.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createPolygonMesh([0.0,0.0,0.0,2.0,0.0,0.0,2.0,2.0,0.0,0.0,2.0,0.0],
      [4],[0,1,2,3]),"create a square plate");

check(mesh.wireframeFrom(source,0,0.3,0.17),"sample round struts around each unique edge");
check(mesh.faces(0)>20 && 3*mesh.faces(0)==2*mesh.edges(0) && mesh.meshVertices(0)-mesh.edges(0)+mesh.faces(0)==0,"verify the geometry");
<<< "result",mesh.faces(0),mesh.edges(0) >>>;
