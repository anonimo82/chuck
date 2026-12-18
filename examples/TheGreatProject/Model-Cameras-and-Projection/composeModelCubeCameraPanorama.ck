// BLD-38.03: compose synthetic cube camera views into an equirectangular image.
@import "../../../tools/multimedia/model/ModelSceneOptics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterImage faces[6],panorama;
for(0=>int i;i<faces.size();i++)
    check(faces[i].importPixels(1,1,[i*30,0,0,255]),"assign a distinct color to each synthetic view");
check(ModelSceneOptics.panorama(faces,panorama,9,5),"join the six cube directions");
check(panorama.width()==9 && panorama.height()==5 && panorama.pixelAt(4,2,0)==120,"verify the result");
<<< "result",panorama.width(),panorama.height(),panorama.pixelAt(4,2,0) >>>;
