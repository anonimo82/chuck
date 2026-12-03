// GIM-29.04: rebuild a sequence while omitting one frame.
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

check(sequence.page(1,frame),"keep a snapshot of the frame to retain");
sequence.clear();
check(sequence.append(frame,90) && sequence.count()==1 && sequence.page(0,frame) &&
      frame.pixelAt(0,0,2)==255,"replace the sequence with the retained blue frame");
<<< "remaining frame count",sequence.count() >>>;
