@import "./VideoFrameMatte.ck";
@import "./VideoFrameComposite.ck";

public class VideoFrameGraphics {
    // Apply the processed frame only where the supplied coverage is positive.
    fun static int maskedEffect(RasterImage source, RasterImage processed,
                                float coverage[], RasterImage result) {
        if(!VideoFrameComposite.compatible(source,processed) || result==null ||
           coverage==null || coverage.size()!=source.width()*source.height()) return 0;
        int original[coverage.size()*4], effect[original.size()];
        if(!source.exportPixels(original) || !processed.exportPixels(effect)) return 0;
        for(0=>int i;i<coverage.size();i++) {
            coverage[i]=>float weight;
            if(!(weight>=0 && weight<=1)) return 0;
            if(weight==0) continue;
            4*i=>int base;
            (1-weight)*original[base+3]=>float leftAlpha;
            weight*effect[base+3]=>float rightAlpha;
            leftAlpha+rightAlpha=>float alpha;
            for(0=>int c;c<3;c++)
                (alpha>0 ? Math.round((leftAlpha*original[base+c]+rightAlpha*effect[base+c])/alpha)$int
                         : effect[base+c])=>original[base+c];
            Math.round(alpha)$int=>original[base+3];
        }
        return result.importPixels(source.width(),source.height(),original);
    }

    fun static int vectorOverlay(RasterImage canvas, VectorImage graphic, float seconds,
                                 int x, int y, int width, int height, float opacity) {
        if(canvas==null || !canvas.loaded() || graphic==null ||
           width<1 || height<1 || width>4096 || height>4096 || width*height>4194304 ||
           !(seconds>=0 && seconds<=1000000000 && opacity>=0 && opacity<=1)) return 0;
        int pixels[width*height*4];
        return graphic.exportPixelsAt(width,height,seconds,pixels) &&
               canvas.compositeMode(x,y,width,height,pixels,opacity,0);
    }

    fun static int colorBars(RasterImage result, int width, int height) {
        if(result==null || width<1 || height<1 || width>4096 || height>4096 ||
           width*height>4194304) return 0;
        [0xffffff,0xffff00,0x00ffff,0x00ff00,0xff00ff,0xff0000,0x0000ff,0x000000] @=> int colors[];
        int pixels[width*height*4];
        for(0=>int y;y<height;y++) {
            for(0=>int x;x<width;x++) {
                colors[x*colors.size()/width]=>int rgb;
                (y*width+x)*4=>int i;
                (rgb>>16)&255=>pixels[i];
                (rgb>>8)&255=>pixels[i+1];
                rgb&255=>pixels[i+2];
                255=>pixels[i+3];
            }
        }
        return result.importPixels(width,height,pixels);
    }

    fun static int noise(RasterImage result, int width, int height, int seed) {
        if(result==null || width<1 || height<1 || width>4096 || height>4096 ||
           width*height>4194304) return 0;
        RasterImage staged;
        if(!staged.create(width,height) || !staged.fill(0,0,0,255)) return 0;
        VideoFrameColor.coverage(staged,null) @=> float mask[];
        return staged.paintNoise(mask,0,seed,1,[1.0,1.0,0.0,0.0,0.0],1.0) &&
               result.copyFrom(staged,1);
    }

    // Use the caller's frame grid for a count-up or a clamped countdown.
    fun static string counter(int frame, int framesPerStep, int initial, int countdown) {
        if(frame<0 || framesPerStep<1 || initial<0) return "";
        frame/framesPerStep=>int elapsed;
        if(countdown) return Std.itoa(elapsed>=initial ? 0 : initial-elapsed);
        if(elapsed>9223372036854775807-initial) return "";
        return Std.itoa(initial+elapsed);
    }
}
