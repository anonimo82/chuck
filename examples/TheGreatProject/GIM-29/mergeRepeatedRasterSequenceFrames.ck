// GIM-29.09: optimize a sequence by merging adjacent identical images.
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

check(sequence.append(frame,40) && sequence.append(frame,60) &&
      frame.fill(0,0,255,255) && sequence.append(frame,90),"create two duplicate frames followed by a change");
RasterImage firstFrame,nextFrame;
check(sequence.page(0,firstFrame) && sequence.page(1,nextFrame),"read two consecutive frames");
for(0=>int x;x<2;x++) for(0=>int channel;channel<4;channel++)
    check(firstFrame.pixelAt(x,0,channel)==nextFrame.pixelAt(x,0,channel),"compare all repeated pixels");
RasterSequence compact;
check(compact.append(firstFrame,sequence.delayMs(0)+sequence.delayMs(1)) &&
      sequence.page(2,frame) && compact.append(frame,sequence.delayMs(2)),"merge repeated timing into one frame");
check(compact.count()==2 && compact.delayMs(0)==100,"retain the visible sequence at a lower frame count");
<<< "original and compact frame counts",sequence.count(),compact.count() >>>;
