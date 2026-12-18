// BLD-20.09: displace mesh height according to a traveling coordinate.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,1.0,0.0,0.5,0.0,1.0,1.0],[0,1,2]),"prepare a triangle that spans three Z levels");
check(mesh.waveFrom(source,0,0,2,2.0,4.0,0.0),"deform an independent mesh snapshot");
check(mesh.vertexAt(0,1,2)==2.5 && mesh.vertexAt(0,2,2)==1 && source.vertexAt(0,2,2)==1,"verify the geometry");
<<< "result",mesh.vertexAt(0,1,2),mesh.vertexAt(0,2,2) >>>;
