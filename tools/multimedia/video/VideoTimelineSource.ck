@import "RasterIO";
@import "VectorIO";
@import "./VideoTimelineProvider.ck";

public class VideoTimelineSource {
    RasterImage @ frames[0];
    RasterImage @ proxies[0];
    VectorImage @ generator;
    VideoTimelineProvider @ nested;
    int length;

    fun RasterImage frame(int index, int useProxy, int width, int height, float sourceTime, int depth) {
        if(index<0 || index>=length) return null;
        if(nested!=null) {
            new RasterImage @=> RasterImage output;
            if(!nested.providerRender(index,useProxy,output,depth+1)) return null;
            return output;
        }
        if(useProxy && proxies.size()) return proxies[index%proxies.size()];
        if(generator!=null) {
            int pixels[width*height*4];
            new RasterImage @=> RasterImage output;
            if(!generator.exportPixelsAt(width,height,sourceTime,pixels) || !output.importPixels(width,height,pixels)) return null;
            return output;
        }
        if(!frames.size()) return null;
        return frames[index%frames.size()];
    }

    fun VideoTimelineSource duplicate() {
        new VideoTimelineSource @=> VideoTimelineSource copy;
        length=>copy.length;
        if(nested!=null) {
            nested.providerCopy() @=> copy.nested;
            if(copy.nested==null) return null;
        }
        if(generator!=null) {
            new VectorImage @=> copy.generator;
            if(!copy.generator.copyFrom(generator)) return null;
        }
        for(auto image : frames) {
            RasterImage snapshot;
            if(!snapshot.copyFrom(image,0)) return null;
            copy.frames << snapshot;
        }
        for(auto image : proxies) {
            RasterImage snapshot;
            if(!snapshot.copyFrom(image,0)) return null;
            copy.proxies << snapshot;
        }
        return copy;
    }
}
