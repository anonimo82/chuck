// BLD-17.03: sum two scalar sources before extracting one closed surface.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

float field[0];
for(0=>int z;z<5;z++) for(0=>int y;y<5;y++) for(0=>int x;x<5;x++) {
    (y-2)*(y-2)+(z-2)*(z-2)=>float radial;
    1.0/(1+(x-1)*(x-1)+radial)=>float left;
    1.0/(1+(x-3)*(x-3)+radial)=>float right;
    field<<(left+right);
}
Model3D mesh;
check(mesh.createImplicitSurface(field,5,5,5,@(0,0,0),@(1,1,1),0.9),"extract the surface of the combined field");
check(mesh.faces(0)>20 && 3*mesh.faces(0)==2*mesh.edges(0) && mesh.meshVertices(0)-mesh.edges(0)+mesh.faces(0)==2,"verify the geometry");
<<< "result",mesh.meshVertices(0),mesh.edges(0),mesh.faces(0) >>>;
