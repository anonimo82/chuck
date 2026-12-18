// GIM-29.06: build the next frame by painting an incremental patch.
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

check(sequence.append(frame,40),"save a snapshot of the base frame");
check(frame.composite(1,0,1,1,[0,0,255,255],1.0) &&
      sequence.append(frame,60),"apply a one-pixel patch and save the next frame");
check(sequence.page(1,frame) && frame.pixelAt(0,0,0)==255 &&
      frame.pixelAt(1,0,2)==255,"preserve the first pixel and update the second");
<<< "unchanged red and patched blue",frame.pixelAt(0,0,0),frame.pixelAt(1,0,2) >>>;
