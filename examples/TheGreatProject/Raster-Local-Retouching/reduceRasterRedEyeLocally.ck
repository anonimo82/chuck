// GIM-13.05: suppress excess red in a selected pixel.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage image;
check(image.importPixels(3,1,[255,0,0,255,255,0,0,255,0,0,0,255]),"prepare two strong red pixels");
check(image.retouchSelection([0.0,1.0,0.0],2,0,1.0,0.2),"reduce red excess in the middle pixel");
check(image.pixelAt(0,0,0)==255 && image.pixelAt(1,0,0)==0,"leave the unselected red pixel alone");
<<< "unselected and corrected red",image.pixelAt(0,0,0),image.pixelAt(1,0,0) >>>;
