@import "RasterIO";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

RasterLayers layers;
RasterImage image;
int position[2];
verify(layers.loadPSD("layers.psd") && layers.layerCount()==2 &&
       layers.layerPosition(0,position) && layers.getLayerImage(0,image,1),
       "decode independent PSD pixel layers");
1=>int overlay;
verify(layers.layerName(0)=="Base" && layers.layerName(overlay)=="Top" && layers.layerPosition(overlay,position) &&
       position[0]==1 && position[1]==1 && layers.layerBlendMode(overlay)==1 &&
       layers.getLayerImage(overlay,image,1) && image.pixelAt(0,0,2)==255,
       "PSD name offset pixels and blend");
verify(!layers.loadPSD("bad.psd") && layers.layerCount()==2 &&
       layers.saveSelectionPNG([overlay],"selected.png") &&
       !layers.saveSelectionPNG([overlay],"selected.png") &&
       image.load("selected.png") && image.width()==2 && image.height()==2 &&
       image.pixelAt(0,0,2)==255,"isolated selection and atomic failure");
verify(image.create(16,16) && image.fill(255,0,0,128) &&
       image.saveJPEG("flat.jpg",95,0x0000ff) && !image.saveJPEG("flat.jpg",95,0) &&
       image.pixelAt(0,0,3)==128,"JPEG quality and nondestructive flattening");
verify(image.load("flat.jpg") && image.pixelAt(0,0,0)>110 &&
       image.pixelAt(0,0,2)>110 && image.pixelAt(0,0,3)==255,
       "JPEG background pixels");
verify(RasterIO.detectFileFormat("layers.psd")=="PSD" &&
       RasterIO.detectFileFormat("disguised.bin")=="PNG" &&
       RasterIO.validateFile("disguised.bin") &&
       RasterIO.detectFileFormat("broken.png")=="PNG" &&
       !RasterIO.validateFile("broken.png"),"signature detection and decoding validation");
verify(RasterIO.convert("selected.png","selected.bmp") &&
       image.load("selected.bmp") && image.width()==2 && image.pixelAt(0,0,2)==255,
       "reuse still-image conversion and import");
