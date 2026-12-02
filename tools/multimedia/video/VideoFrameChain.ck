@import "./VideoFrameEffect.ck";
@import "./VideoFrameComposite.ck";
@import "MediaAnalysis";

public class VideoFrameChain {
    VideoFrameEffect @ effects[0];
    int enabled[0];
    int bypassed;
    MediaValueCache cache;
    RasterImage @ cachedSource;
    int cachedWidth;
    int cachedHeight;
    int cachedRevision;

    fun int add(VideoFrameEffect effect) {
        if(effect==null || effects.size()>=256) return -1;
        effects << effect;
        enabled << 1;
        cache.clear();
        return effects.size()-1;
    }

    fun int enable(int index, int flag) {
        if(index<0 || index>=effects.size() || (flag!=0 && flag!=1)) return 0;
        if(enabled[index]!=flag) cache.clear();
        flag=>enabled[index];
        return 1;
    }

    fun int bypass(int flag) {
        if(flag!=0 && flag!=1) return 0;
        if(bypassed!=flag) cache.clear();
        flag=>bypassed;
        return 1;
    }

    fun int move(int from, int to) {
        if(from<0 || from>=effects.size() || to<0 || to>=effects.size()) return 0;
        effects[from] @=> VideoFrameEffect effect;
        enabled[from]=>int flag;
        for(from=>int i;i<to;i++) {
            effects[i+1] @=> effects[i];
            enabled[i+1]=>enabled[i];
        }
        for(from=>int i;i>to;i--) {
            effects[i-1] @=> effects[i];
            enabled[i-1]=>enabled[i];
        }
        effect @=> effects[to];
        flag=>enabled[to];
        if(from!=to) cache.clear();
        return 1;
    }

    fun int render(RasterImage source, float seconds, RasterImage result) {
        if(!VideoFrameComposite.compatible(source,source) || result==null ||
           !(seconds>=0 && seconds<=1000000000)) return 0;
        RasterImage staged;
        if(!staged.copyFrom(source,0)) return 0;
        if(!bypassed)
            for(0=>int i;i<effects.size();i++)
                if(enabled[i] && !effects[i].process(staged,seconds)) return 0;
        return VideoFrameComposite.compatible(source,staged) && result.copyFrom(staged,1);
    }

    // Cache raw RGBA frames from deterministic effects that write pixels.
    // Change the revision when input pixels or effect parameters change.
    fun int renderCached(RasterImage source, int frame, float seconds, int revision, RasterImage result) {
        if(!VideoFrameComposite.compatible(source,source) || result==null || source==result ||
           frame<0 || revision<0 || !(seconds>=0 && seconds<=1000000000)) return 0;
        if(cachedSource!=source || source.width()!=cachedWidth || source.height()!=cachedHeight ||
           revision!=cachedRevision) {
            cache.clear();
            source @=> cachedSource;
            source.width()=>cachedWidth;
            source.height()=>cachedHeight;
            revision=>cachedRevision;
        }
        Std.itoa(frame)=>string key;
        cachedWidth*cachedHeight*4=>int size;
        if(size>=4194304) return render(source,seconds,result);
        float values[size+1];
        int pixels[size];
        if(cache.retrieve(key,revision,values) && values[0]==seconds) {
            for(0=>int i;i<size;i++) values[i+1]$int=>pixels[i];
            return result.importPixels(cachedWidth,cachedHeight,pixels);
        }
        RasterImage staged;
        if(!render(source,seconds,staged) || !staged.exportPixels(pixels) ||
           !result.importPixels(cachedWidth,cachedHeight,pixels)) return 0;
        seconds=>values[0];
        for(0=>int i;i<size;i++) pixels[i]=>values[i+1];
        cache.store(key,revision,values,1);
        return 1;
    }
}
