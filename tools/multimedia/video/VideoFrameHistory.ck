@import "./VideoFrameComposite.ck";
@import "./VideoFrameMatte.ck";

public class VideoFrameHistory {
    RasterImage @ frames[0];
    RasterImage @ feedback;
    int configuration;
    int window;
    int phase;
    float reference;
    int referenceWidth;
    int referenceHeight;

    fun void reset() {
        frames.clear();
        null @=> feedback;
        0=>phase=>window=>referenceWidth=>referenceHeight;
    }

    // Modes 0–3: finite trails, persistence, strobe, previous-frame blend.
    // Count controls trail length or strobe period. Weight is the history contribution.
    fun int process(RasterImage source, RasterImage result, int mode, int count, float weight) {
        if(!VideoFrameComposite.compatible(source,source) || result==null ||
           mode<0 || mode>3 || count<1 || count>16 || !(weight>=0 && weight<=1)) return 0;
        if(configuration!=mode || window!=count ||
           (frames.size()>0 && !VideoFrameComposite.compatible(source,frames[0])) ||
           (feedback!=null && !VideoFrameComposite.compatible(source,feedback))) {
            frames.clear();
            null @=> feedback;
            0=>phase;
        }
        new RasterImage @=> RasterImage snapshot;
        if(!snapshot.copyFrom(source,0)) return 0;
        RasterImage staged;
        if(!staged.copyFrom(snapshot,0)) return 0;
        if(mode==0 || mode==3) {
            weight=>float contribution;
            for(frames.size()-1=>int i;i>=0;i--) {
                if(!VideoFrameComposite.transition(staged,frames[i],null,0,contribution,0,0,staged)) return 0;
                weight*=>contribution;
            }
        }
        if(mode==1 && feedback!=null &&
           !VideoFrameComposite.transition(snapshot,feedback,null,0,weight,0,0,staged)) return 0;
        if(mode==2 && phase!=0 && !staged.copyFrom(feedback,1)) return 0;
        if(!result.copyFrom(staged,1)) return 0;
        if(mode==0 || mode==3) {
            frames << snapshot;
            if(frames.size()>(mode==0 ? count : 1)) frames.erase(0);
        }
        if(mode==1 || (mode==2 && phase==0)) staged @=> feedback;
        if(mode==2) (phase+1)%count=>phase;
        mode=>configuration;
        count=>window;
        return 1;
    }

    // Track mean visible luma and apply a bounded exposure correction.
    fun int deflicker(RasterImage source, RasterImage result, float adaptation, float strength) {
        if(!VideoFrameComposite.compatible(source,source) || result==null ||
           !(adaptation>=0 && adaptation<=1 && strength>=0 && strength<=1)) return 0;
        int pixels[source.width()*source.height()*4];
        if(!source.exportPixels(pixels)) return 0;
        0.0=>float sum;
        0.0=>float alpha;
        for(0=>int i;i<pixels.size();4+=>i) {
            VideoFrameMatte.luma(pixels[i],pixels[i+1],pixels[i+2])*pixels[i+3]+=>sum;
            pixels[i+3]+=>alpha;
        }
        if(alpha==0) return result.copyFrom(source,1);
        sum/alpha=>float level;
        level=>float target;
        if(source.width()==referenceWidth && source.height()==referenceHeight)
            reference+(level-reference)*adaptation=>target;
        (target-level)*strength*255=>float adjustment;
        for(0=>int i;i<pixels.size();4+=>i)
            for(0=>int c;c<3;c++)
                Math.round(Math.max(0,Math.min(255,pixels[i+c]+adjustment)))$int=>pixels[i+c];
        if(!result.importPixels(source.width(),source.height(),pixels)) return 0;
        target=>reference;
        source.width()=>referenceWidth;
        source.height()=>referenceHeight;
        return 1;
    }
}
