// BLD-20.07: project a mesh snapshot toward a sphere.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,1.0,0.0,0.5,0.0,1.0,1.0],[0,1,2]),"prepare a triangle that spans three Z levels");
@(0.0,0.0,0.0)=>vec3 pivot;
check(mesh.castFrom(source,0,0,2,pivot,2.0,1.0),"deform an independent mesh snapshot");
check(Math.fabs(mesh.vertexAt(0,2,1)-Math.sqrt(2.0))<0.00001 && source.vertexAt(0,2,2)==1,"verify the geometry");
<<< "result",mesh.vertexAt(0,2,1),mesh.vertexAt(0,2,2) >>>;
