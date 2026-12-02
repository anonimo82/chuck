@import "RasterIO";
@import "MediaAnalysis";

public class VideoFrameColor {
    fun static float[] coverage(RasterImage source, float selection[]) {
        if(source==null || !source.loaded() || source.width()*source.height()>4194304) return null;
        source.width()*source.height()=>int count;
        if(selection!=null) {
            if(selection.size()!=count) return null;
            return selection;
        }
        float full[count];
        for(0=>int i;i<count;i++) 1.0=>full[i];
        return full;
    }

    fun static int chroma(RasterImage source, RasterImage result, float selection[],
                          float hue, float saturation, float vibrance) {
        coverage(source,selection) @=> float mask[];
        if(mask==null || result==null || !(vibrance>=-1 && vibrance<=1)) return 0;
        RasterImage staged;
        if(!staged.copyFrom(source,0) || !staged.adjustChroma(mask,0,[hue,saturation])) return 0;
        if(vibrance!=0) {
            int pixels[mask.size()*4];
            float adaptive[mask.size()];
            if(!staged.exportPixels(pixels)) return 0;
            for(0=>int i;i<mask.size();i++) {
                if(!(mask[i]>=0 && mask[i]<=1)) return 0;
                i*4=>int p;
                Math.max(pixels[p],Math.max(pixels[p+1],pixels[p+2]))=>float high;
                Math.min(pixels[p],Math.min(pixels[p+1],pixels[p+2]))=>float low;
                mask[i]*(high>0 ? low/high : 1.0)=>adaptive[i];
            }
            if(!staged.adjustChroma(adaptive,0,[0.0,1.0+vibrance])) return 0;
        }
        return result.copyFrom(staged,1);
    }

    fun static int curves(RasterImage source, RasterImage result, float selection[], float table[]) {
        coverage(source,selection) @=> float mask[];
        RasterImage staged;
        return mask!=null && result!=null && table!=null && staged.copyFrom(source,0) &&
               staged.applyColorLUT(mask,table) && result.copyFrom(staged,1);
    }

    fun static int lut(RasterImage source, RasterImage result, float selection[], RasterLUT table) {
        coverage(source,selection) @=> float mask[];
        RasterImage staged;
        return mask!=null && result!=null && table!=null && staged.copyFrom(source,0) &&
               table.apply(staged,mask) && result.copyFrom(staged,1);
    }

    fun static int toneRanges(RasterImage source, RasterImage result, float selection[],
                              float shadows, float midtones, float highlights) {
        if(!(shadows>=-1 && shadows<=1 && midtones>=-1 && midtones<=1 &&
             highlights>=-1 && highlights<=1)) return 0;
        float table[256];
        for(0=>int i;i<256;i++) {
            i/255.0=>float value;
            1.0-value=>float low;
            Math.max(0.0,Math.min(1.0,value+shadows*low*low*0.25+
                     midtones*low*value+highlights*value*value*0.25))=>table[i];
        }
        return curves(source,result,selection,table);
    }

    fun static int liftGammaGain(RasterImage source, RasterImage result, float selection[],
                                 vec3 lift, vec3 gamma, vec3 gain) {
        [lift.x,lift.y,lift.z] @=> float l[];
        [gamma.x,gamma.y,gamma.z] @=> float g[];
        [gain.x,gain.y,gain.z] @=> float scale[];
        float table[768];
        for(0=>int c;c<3;c++) {
            if(!(l[c]>=-1 && l[c]<=1 && g[c]>=0.01 && g[c]<=16 &&
                 scale[c]>=0 && scale[c]<=8)) return 0;
            for(0=>int i;i<256;i++) {
                i/255.0=>float value;
                Math.max(0.0,value+(1.0-value)*l[c])=>float lifted;
                Math.min(1.0,Math.pow(lifted,1.0/g[c])*scale[c])=>table[c*256+i];
            }
        }
        return curves(source,result,selection,table);
    }

    fun static int colorRange(RasterImage source, RasterImage result, float selection[], float parameters[]) {
        coverage(source,selection) @=> float mask[];
        RasterImage staged;
        return mask!=null && result!=null && parameters!=null && staged.copyFrom(source,0) &&
               staged.adjustChroma(mask,5,parameters) && result.copyFrom(staged,1);
    }

    // Transfer codes: linear, sRGB, BT.709. Range codes: full, narrow RGB.
    fun static float decode(float x, int encoding) {
        if(encoding==1) return x<=0.04045 ? x/12.92 : Math.pow((x+0.055)/1.055,2.4);
        if(encoding==2) return x<0.081 ? x/4.5 : Math.pow((x+0.099)/1.099,1.0/0.45);
        return x;
    }

    fun static float encode(float x, int encoding) {
        if(encoding==1) return x<=0.0031308 ? x*12.92 : 1.055*Math.pow(x,1.0/2.4)-0.055;
        if(encoding==2) return x<0.018 ? x*4.5 : 1.099*Math.pow(x,0.45)-0.099;
        return x;
    }

    fun static int sdr(RasterImage source, RasterImage result, int inputTransfer, int inputRange,
                        int outputTransfer, int outputRange) {
        if(inputTransfer<0 || inputTransfer>2 || outputTransfer<0 || outputTransfer>2 ||
           inputRange<0 || inputRange>1 || outputRange<0 || outputRange>1) return 0;
        float table[256];
        for(0=>int i;i<256;i++) {
            (inputRange ? Math.max(0.0,Math.min(1.0,(i-16)/219.0)) : i/255.0)=>float value;
            encode(decode(value,inputTransfer),outputTransfer)=>float encoded;
            (outputRange ? (16+encoded*219)/255.0 : encoded)=>table[i];
        }
        return curves(source,result,null,table);
    }
}
