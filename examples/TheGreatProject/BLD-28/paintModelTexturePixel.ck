// BLD-28.01: paint a texture pixel at a mesh UV hit.
@import "../../../tools/multimedia/model/ModelTexturePaint.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

Model3D mesh;
check(mesh.createMesh([0.0,0.0,0.0,1.0,0.0,0.0,0.0,1.0,0.0],[0,1,2]),"create a planar triangle");
check(mesh.setUV(0,[0.0,0.0,1.0,0.0,0.0,1.0]),"assign one texture coordinate per vertex");
RasterImage image;
check(image.create(2,2),"allocate a texture canvas");

ModelTexturePaint.pixel(mesh,0,0,@(0,1,0),image)=>vec2 pixel;
check(ModelTexturePaint.paint(image,pixel,@(1,0,0,1)),"paint the hit texture pixel red");
check(image.pixelAt(1,1,0)==255 && image.pixelAt(0,0,3)==0,"verify the result");
<<< "result",image.pixelAt(1,1,0),image.pixelAt(0,0,3) >>>;
