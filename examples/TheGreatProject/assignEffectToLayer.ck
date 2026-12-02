// GIM-32.02: assign effect to layer.
@import "RasterIO";

RasterImage input, output;
RasterLayers layers;
input.importPixels(2,1,[40,40,40,255,40,40,40,255]);
layers.addLayer(input,"image",0,0);

layers.addLayer(input,"second copy",0,0);
layers.configureLayerEffect(1,-1,2.0,0.0,1.0,0);
layers.render(output,0,0,2,1,1);
<<< "red of the effected top layer", output.pixelAt(0,0,0) >>>;

layers.render(output,0,0,2,1,1);
<<< "rendered red levels", output.pixelAt(0,0,0), output.pixelAt(1,0,0) >>>;
