// BLD-28.03: map an interpolated triangle hit to a texture pixel.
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
check(image.create(5,5),"allocate the texture");
ModelTexturePaint.pixel(mesh,0,0,@(0.0,0.5,0.5),image)=>vec2 pixel;
check(pixel.x==2 && pixel.y==2,"verify the result");
<<< "result",pixel >>>;
