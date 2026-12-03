// GIM-29.03: rebuild a sequence in reverse order.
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
RasterSequence reversed;
for(sequence.count()-1=>int i;i>=0;i--)
    check(sequence.page(i,frame) && reversed.append(frame,sequence.delayMs(i)),"append in reverse order");
check(reversed.page(0,frame) && frame.pixelAt(0,0,2)==255 && reversed.delayMs(0)==90,"verify the new first frame");
<<< "reordered frame delays",reversed.delayMs(0),reversed.delayMs(1) >>>;
