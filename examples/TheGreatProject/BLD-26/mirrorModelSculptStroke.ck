// BLD-26.04: apply a grab stroke and its reflection across a sculpt plane.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


Model3D source,mesh;
check(source.createMesh([1.0,0.0,0.0,3.0,0.0,0.0,2.0,1.0,0.0],[0,1,2]),"create a triangle symmetric about X = 2");
check(mesh.sculptSymmetricFrom(source,0,5,@(3,0,0),2,0.25,@(1,0,0),0,1,@(2,0,0)),"reflect the brush across the chosen X plane");
check(mesh.vertexAt(0,0,0)==0.75 && mesh.vertexAt(0,1,0)==3.25 && mesh.vertexAt(0,2,0)==2,"verify the result");
<<< "result",mesh.vertexAt(0,0,0),mesh.vertexAt(0,1,0) >>>;
