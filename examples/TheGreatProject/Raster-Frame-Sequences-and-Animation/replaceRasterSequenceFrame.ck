// GIM-29.07: replace one frame while preserving all delays.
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
RasterSequence updated;
for(0=>int i;i<sequence.count();i++) {
    check(sequence.page(i,frame),"copy the source frame");
    if(i==1) check(frame.fill(0,255,0,255),"create the replacement image");
    check(updated.append(frame,sequence.delayMs(i)),"append with the original duration");
}
check(updated.page(1,frame) && updated.delayMs(1)==90 && frame.pixelAt(0,0,1)==255,"verify the replacement and its timing");
<<< "replacement delay",updated.delayMs(1) >>>;
