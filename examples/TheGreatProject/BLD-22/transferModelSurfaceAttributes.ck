// BLD-22.02: transfer UVs and colors by nearest surface sampling.
@import "ModelIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D source,mesh;
check(source.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]) &&
      source.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]) &&
      source.setColors(0,[1.0,0.0,0.0,1.0,0.0,1.0,0.0,1.0,0.0,0.0,1.0,1.0]),"prepare the source surface");
check(mesh.createMesh([0.25,0.25,0.5,0.5,0.25,0.5,0.25,0.5,0.5],[0,1,2]) &&
      mesh.transferAttributes(0,source,0,3,0.5),"interpolate source attributes onto the target");
float textureUV[6], colors[12];
check(mesh.exportUV(0,textureUV) && mesh.exportColors(0,colors),"read the transferred buffers");
check(textureUV[0]==0.25 && colors[0]==0.5 && mesh.vertexAt(0,0,2)==0.5,"verify the result");
<<< "result",textureUV[0],colors[0],mesh.vertexAt(0,0,2) >>>;
