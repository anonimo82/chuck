// KDN-93.01: cache Processed Video Frame.
@import "../../../tools/multimedia/video/VideoFrameChain.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

class LiftRed extends VideoFrameEffect {
    int calls;
    fun int process(RasterImage frame, float seconds) {
        calls++;
        return frame.setPixel(0,0,frame.pixelAt(0,0,0)+10,0,0,255);
    }
}

RasterImage source, result;
check(source.create(8,8) && source.fill(20,0,0,255),"create source frame");
VideoFrameChain chain;
LiftRed effect;
check(chain.add(effect)==0,"register a deterministic effect");
check(chain.renderCached(source,5,0.25,1,result) && chain.cache.entryCount()==1,"cache the intermediate RGBA frame");
<<< "cache entries and rendered red",chain.cache.entryCount(),result.pixelAt(0,0,0) >>>;
