// KDN-93.02: reuse Cached Video Frame.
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
check(chain.renderCached(source,5,0.25,1,result) &&
      chain.renderCached(source,5,0.25,1,result) && effect.calls==1,"reuse the exact cache entry");
check(chain.renderCached(source,5,0.25,2,result) && effect.calls==2,"recompute on revision change");
<<< "effect calls after a hit and a new revision",effect.calls >>>;
