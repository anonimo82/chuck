// KDN-33.06: map Two Video Frames To Meshes.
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
PBRMaterial first, secondMaterial;
check(VideoTextureComposite.pair(first,red,secondMaterial,blue),"upload two independent frames");
PlaneGeometry plane;
GMesh left(plane,first), right(plane,secondMaterial);
check(first.colorMap()!=secondMaterial.colorMap(),"keep textures separate");
<<< "left and right texture widths",first.colorMap().width(),secondMaterial.colorMap().width() >>>;
