// BLD-16.01: build a mesh sampled from a rational control net.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D surface;
[@(0,0,0),@(1,0,0),@(0,1,0),@(1,1,1)] @=> vec3 net[];
check(surface.createNurbsSurface(net,[1.0,1.0,1.0,3.0],[0.0,0.0,1.0,1.0],
      [0.0,0.0,1.0,1.0],2,1,1,3,3),"sample a weighted bilinear NURBS patch");
check(surface.meshVertices(0)==9 && Math.fabs(surface.vertexAt(0,4,0)-2.0/3)<0.0001 && surface.vertexAt(0,4,2)==0.5,"verify the geometry");
<<< "result",surface.vertexAt(0,4,0),surface.vertexAt(0,4,2) >>>;
