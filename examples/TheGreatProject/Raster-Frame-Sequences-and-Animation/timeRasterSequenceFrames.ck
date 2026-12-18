// GIM-29.05: store an independent duration for each frame.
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

check(sequence.delayMs(0)==40 && sequence.delayMs(1)==90,"read each frame duration in milliseconds");
<<< "individual frame durations",sequence.delayMs(0),sequence.delayMs(1) >>>;
