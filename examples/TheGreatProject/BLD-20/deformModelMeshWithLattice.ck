// BLD-20.05: interpolate control offsets across a three-dimensional lattice.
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
vec3 offsets[8];
for(4=>int i;i<8;i++) @(0,0,2)=>offsets[i];
check(mesh.latticeFrom(source,0,2,2,2,pivot,@(1,1,1),offsets),"deform an independent mesh snapshot");
check(mesh.vertexAt(0,0,2)==0 && mesh.vertexAt(0,1,2)==1.5 && mesh.vertexAt(0,2,2)==3 && source.vertexAt(0,2,2)==1,"verify the geometry");
<<< "result",mesh.vertexAt(0,0,2),mesh.vertexAt(0,1,2),mesh.vertexAt(0,2,2) >>>;
