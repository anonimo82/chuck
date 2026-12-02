@import "./VideoFrameColor.ck";

public class VideoFrameEffects {
    fun static int blur(RasterImage source, RasterImage result, float selection[],
                        int kind, int radius, float amount, float parameters[]) {
        VideoFrameColor.coverage(source,selection) @=> float mask[];
        if(mask==null || result==null || kind<0 || kind>4 || parameters==null) return 0;
        RasterImage staged;
        if(!staged.copyFrom(source,0)) return 0;
        if(kind==1) {
            if(radius>16 || !staged.retouchSelection(mask,3,radius,amount,0)) return 0;
        } else {
            [0,0,2,3,1] @=> int modes[];
            if(!staged.filterSpatial(mask,modes[kind],radius,amount,parameters)) return 0;
        }
        return result.copyFrom(staged,1);
    }

    fun static int detail(RasterImage source, RasterImage result, float selection[],
                          int kind, int radius, float amount, float sigma) {
        VideoFrameColor.coverage(source,selection) @=> float mask[];
        if(mask==null || result==null || kind<0 || kind>2) return 0;
        RasterImage staged;
        if(!staged.copyFrom(source,0)) return 0;
        if(kind==0) {
            if(!staged.convolveRaster(mask,3,3,1,1,[0.0,-1.0,0.0,-1.0,5.0,-1.0,0.0,-1.0,0.0],
                                      1,0,amount,1,0)) return 0;
        } else if(kind==1) {
            if(!staged.filterSpatial(mask,8,radius,amount,[sigma])) return 0;
        } else if(!staged.filterDetail(mask,1,radius,amount)) return 0;
        return result.copyFrom(staged,1);
    }

    fun static int noise(RasterImage source, RasterImage result, float selection[],
                         int kind, int seed, float amount) {
        VideoFrameColor.coverage(source,selection) @=> float mask[];
        if(mask==null || result==null || kind<0 || kind>2) return 0;
        RasterImage staged;
        if(!staged.copyFrom(source,0)) return 0;
        if(kind==0) {
            if(!staged.disturbNoise(mask,1,seed,0,1.0,amount,[0.0,0.0,0.25])) return 0;
        } else if(kind==1) {
            if(!staged.disturbNoise(mask,0,seed,0,1.0,amount,[1.0,1.0,1.0])) return 0;
        } else if(!staged.filterSpatial(mask,7,2,amount,[1.2,0.12])) return 0;
        return result.copyFrom(staged,1);
    }

    fun static int optics(RasterImage source, RasterImage result, float selection[],
                          int kind, int radius, float amount, float parameters[]) {
        VideoFrameColor.coverage(source,selection) @=> float mask[];
        if(mask==null || result==null || kind<0 || kind>2 || parameters==null) return 0;
        [5,3,0] @=> int modes[];
        RasterImage staged;
        return staged.copyFrom(source,0) && staged.luminousEffect(mask,modes[kind],radius,parameters,amount) &&
               result.copyFrom(staged,1);
    }

    fun static int aberration(RasterImage source, RasterImage result, float displacement) {
        if(source==null || result==null || !source.loaded() ||
           source.width()*source.height()>4194304 || !(displacement>=-64 && displacement<=64)) return 0;
        source.width()=>int width;
        source.height()=>int height;
        width*height=>int count;
        int original[count*4], red[count*4], blue[count*4];
        float map[count*2];
        if(!source.exportPixels(original)) return 0;
        RasterImage stage;
        for(0=>int channel;channel<2;channel++) {
            (channel==0?displacement:-displacement)=>float offset;
            for(0=>int i;i<count;i++) offset=>map[2*i];
            if(!stage.importPixels(width,height,original) ||
               !stage.mapCoordinates(width,height,map,1,1,1) ||
               !stage.exportPixels(channel==0?red:blue)) return 0;
        }
        for(0=>int i;i<count*4;i+4=>i) {
            red[i]=>original[i];
            blue[i+2]=>original[i+2];
        }
        return result.importPixels(width,height,original);
    }
}
