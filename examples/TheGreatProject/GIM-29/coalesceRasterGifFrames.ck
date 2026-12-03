// GIM-29.10: decode partial GIF frames into complete raster canvases.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}


RasterSequence sequence;
RasterImage frame;
check(sequence.load(me.dir()+"../data/raster-delta-frames.gif") &&
      sequence.count()==2 && sequence.page(1,frame),"decode an animation with a one-pixel second frame");
check(frame.width()==3 && frame.pixelAt(0,0,0)==255 &&
      frame.pixelAt(1,0,2)==255 && frame.pixelAt(2,0,0)==255,"recover both unchanged red pixels around the update");
<<< "coalesced width, left red and center blue",frame.width(),frame.pixelAt(0,0,0),frame.pixelAt(1,0,2) >>>;
