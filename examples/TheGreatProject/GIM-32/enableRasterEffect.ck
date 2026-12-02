// GIM-32.04: enable raster effect.
@import "RasterIO";

RasterImage input, output;
RasterLayers layers;
input.importPixels(2,1,[40,40,40,255,40,40,40,255]);
layers.addLayer(input,"image",0,0);

layers.configureLayerEffect(0,-1,2.0,0.0,1.0,0) => int effect;
layers.enableLayerEffect(0,effect,0);
layers.enableLayerEffect(0,effect,1);

layers.render(output,0,0,2,1,1);
<<< "rendered red levels", output.pixelAt(0,0,0), output.pixelAt(1,0,0) >>>;
