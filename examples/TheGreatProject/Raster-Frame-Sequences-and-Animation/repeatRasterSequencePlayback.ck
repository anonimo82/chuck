// GIM-29.08: loop through timed raster frames twice.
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

now=>time start;
repeat(2) {
    for(0=>int i;i<sequence.count();i++) {
        check(sequence.page(i,frame),"retrieve the next frame");
        <<< "frame and red channel",i,frame.pixelAt(0,0,0) >>>;
        sequence.delayMs(i)::ms=>now;
    }
}
check(now-start==260::ms,"preserve the total playback timing");
