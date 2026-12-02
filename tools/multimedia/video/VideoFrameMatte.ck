@import "./VideoFrameColor.ck";
@import "VectorIO";

public class VideoFrameMatte {
    fun static int apply(RasterImage source, RasterImage result, float selection[]) {
        VideoFrameColor.coverage(source,selection) @=> float mask[];
        if(result==null || mask==null || selection==null) return 0;
        int pixels[mask.size()*4];
        if(!source.exportPixels(pixels)) return 0;
        for(0=>int i;i<mask.size();i++) {
            if(!(mask[i]>=0 && mask[i]<=1)) return 0;
            Math.round(pixels[4*i+3]*mask[i])$int=>pixels[4*i+3];
        }
        return result.importPixels(source.width(),source.height(),pixels);
    }

    fun static float luma(int r, int g, int b) {
        return (0.2126*r+0.7152*g+0.0722*b)/255.0;
    }

    // Chroma keeps colors distant from the key. Luma keeps values above the threshold.
    fun static int key(RasterImage source, RasterImage result, int chroma,
                       int red, int green, int blue, float threshold, float feather, int invert) {
        if(source==null || result==null || !source.loaded() ||
           source.width()*source.height()>4194304 ||
           !(threshold>=0 && threshold<=1 && feather>=0 && feather<=1) ||
           red<0 || red>255 || green<0 || green>255 || blue<0 || blue>255) return 0;
        int pixels[source.width()*source.height()*4];
        if(!source.exportPixels(pixels)) return 0;
        for(0=>int i;i<pixels.size();4+=>i) {
            luma(pixels[i],pixels[i+1],pixels[i+2])=>float value;
            if(chroma) {
                pixels[i]-red=>float r;
                pixels[i+1]-green=>float g;
                pixels[i+2]-blue=>float b;
                Math.sqrt((r*r+g*g+b*b)/3.0)/255.0=>value;
            }
            (value>threshold ? 1.0 : 0.0)=>float weight;
            if(feather>0) Math.max(0.0,Math.min(1.0,(value-threshold)/feather))=>weight;
            if(invert) 1.0-weight=>weight;
            Math.round(pixels[i+3]*weight)$int=>pixels[i+3];
        }
        return result.importPixels(source.width(),source.height(),pixels);
    }

    fun static int animated(RasterImage source, RasterImage result, VectorImage shape, float seconds) {
        if(source==null || result==null || shape==null || !source.loaded() ||
           source.width()*source.height()>4194304 || !(seconds>=0 && seconds<=1000000000)) return 0;
        float mask[source.width()*source.height()];
        int pixels[mask.size()*4];
        if(!shape.exportPixelsAt(source.width(),source.height(),seconds,pixels)) return 0;
        for(0=>int i;i<mask.size();i++) pixels[4*i+3]/255.0=>mask[i];
        return apply(source,result,mask);
    }
}
