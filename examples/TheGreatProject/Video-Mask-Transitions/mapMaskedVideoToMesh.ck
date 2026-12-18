// KDN-33.05: map Masked Video To Mesh.
@import "../../../tools/multimedia/video/VideoTextureComposite.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage red, blue, result;
check(red.create(5,5) && red.fill(255,0,0,255) && blue.create(5,5) &&
      blue.fill(0,0,255,255),"create two frames");
RasterImage matte;
check(matte.create(5,5) && matte.fill(0,0,0,255) &&
      matte.fillRect(1,0,1,5,128,128,128,255) &&
      matte.fillRect(2,0,3,5,255,255,255,255),"make a three-zone mask");
PBRMaterial material;
check(VideoTextureComposite.masked(material,red,blue,matte),"bind a masked video blend to a material");
PlaneGeometry plane;
GMesh screen(plane,material);
<<< "mesh texture width",material.colorMap().width() >>>;
