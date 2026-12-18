// BLD-19.05: build closed volume around a graph of branches.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
[@(0,0,0),@(1,0,0),@(2,0,0),@(1,1,0)] @=> vec3 points[];
check(mesh.skinGraph(points,[0,1,1,2,1,3],[0.5,0.6,0.7,0.5],0.23),"sample the skinned branch volume");
check(mesh.faces(0)>20 && 3*mesh.faces(0)==2*mesh.edges(0),"verify the geometry");
<<< "result",mesh.faces(0),mesh.edges(0) >>>;
