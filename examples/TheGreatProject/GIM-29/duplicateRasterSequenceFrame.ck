// GIM-29.02: copy a frame into another sequence position.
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

check(sequence.page(0,frame) && sequence.append(frame,sequence.delayMs(0)) &&
      sequence.count()==3 && sequence.page(2,frame),"append an independent copy of the first frame");
check(frame.pixelAt(0,0,0)==255,"read the copied red frame");
<<< "duplicate delay in milliseconds",sequence.delayMs(2) >>>;
