// GIM-29.01: append independent image frames to a sequence.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

RasterSequence sequence;
RasterImage frame;
check(frame.create(2,1) && frame.fill(255,0,0,255),"prepare a red frame");
check(sequence.append(frame,40) && frame.fill(0,0,255,255) &&
      sequence.append(frame,90),"append two differently timed frames");

check(sequence.count()==2 && sequence.page(0,frame) && frame.pixelAt(0,0,0)==255,"read the original frame after editing its source");
<<< "stored raster frames",sequence.count() >>>;
