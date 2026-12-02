// GIM-30.07: import Animated Raster.
// Arguments: input.gif.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

RasterSequence frames;
check(frames.load(me.arg(0)), "load animation");
for(0 => int frame; frame < frames.count(); frame++) <<< frame, "delay in ms", frames.delayMs(frame) >>>;
