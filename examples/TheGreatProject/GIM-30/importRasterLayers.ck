// GIM-30.04: import Raster Layers.
// Arguments: input.psd.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

RasterLayers layers;
check(layers.loadPSD(me.arg(0)), "load pixel layers");
<<< "layers", layers.layerCount() >>>;
for(0 => int layer; layer < layers.layerCount(); layer++) <<< layer, layers.layerName(layer) >>>;
