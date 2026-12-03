// BLD-20.03: vary radial scale along the Z axis.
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
check(mesh.deformAxialFrom(source,0,2,2,pivot,1.0),"deform an independent mesh snapshot");
check(mesh.vertexAt(0,1,0)==1.5 && mesh.vertexAt(0,2,1)==2 && source.vertexAt(0,2,2)==1,"verify the geometry");
<<< "result",mesh.vertexAt(0,1,0),mesh.vertexAt(0,2,1) >>>;
