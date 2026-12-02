@import "RasterIO";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

RasterImage input, output, raw;
RasterLayers layers;
verify(input.importPixels(2,1,[40,40,40,255,40,40,40,255]) &&
       layers.addLayer(input,"image",0,0)==0,"create leaf");
verify(layers.configureLayerEffect(0,-1,1.0,20.0/255,1.0,0)==0 &&
       layers.configureLayerEffect(0,-1,2.0,0.0,1.0,0)==1 &&
       layers.render(output,0,0,2,1,1) && output.pixelAt(0,0,0)==120,
       "apply ordered effects");
verify(layers.moveLayerEffect(0,1,0) && layers.render(output,0,0,2,1,1) &&
       output.pixelAt(0,0,0)==100,"reevaluate after moving effects");
verify(layers.enableLayerEffect(0,0,0) && layers.render(output,0,0,2,1,1) &&
       output.pixelAt(0,0,0)==60 && layers.enableLayerEffect(0,0,1),
       "disable and reenable one effect");
verify(layers.removeLayerEffect(0,0) &&
       layers.configureLayerEffect(0,0,1.0,40.0/255,0.5,0)==0 &&
       layers.maskLayerEffect(0,0,[1.0,0.0]) &&
       layers.render(output,0,0,2,1,1) &&
       output.pixelAt(0,0,0)==60 && output.pixelAt(1,0,0)==40,
       "edit parameters and apply independent opacity and mask");
verify(layers.configureLayerEffect(0,0,1.0,40.0/255,1.0,1)==0 &&
       layers.render(output,0,0,2,1,1) &&
       output.pixelAt(0,0,0)==13 && output.pixelAt(1,0,0)==40,
       "blend each effect against the preceding pixels");
verify(!layers.maskLayerEffect(0,0,[0.0,2.0]) &&
       !layers.applyLayerEffects(0,0) && layers.getLayerImage(0,raw,0) &&
       raw.pixelAt(0,0,0)==40 && layers.render(output,0,0,2,1,1) &&
       output.pixelAt(0,0,0)==13,"preserve raw pixels and reject invalid mask");
verify(layers.duplicateLayer(0)==1 && layers.setLayerLocked(0,1) &&
       !layers.applyLayerEffects(0,1) && layers.applyLayerEffects(1,1) &&
       layers.getLayerImage(1,raw,1) && raw.pixelAt(0,0,0)==13 &&
       !layers.removeLayerEffect(1,0) &&
       layers.getLayerImage(0,raw,1) && raw.pixelAt(0,0,0)==40,
       "duplicate independently and bake only with explicit overwrite");
