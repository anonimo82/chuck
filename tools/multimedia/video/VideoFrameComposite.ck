@import "RasterIO";
@import "KeyframeIO";

public class VideoFrameComposite {
    fun static int compatible(RasterImage a, RasterImage b) {
        return a!=null && b!=null && a.loaded() && b.loaded() &&
               a.width()==b.width() && a.height()==b.height() &&
               a.width()*a.height()<=4194304;
    }

    // kind: dissolve, directional wipe, radial wipe, diamond wipe, luma wipe, grayscale mix.
    fun static int transition(RasterImage a, RasterImage b, RasterImage mask,
                              int kind, float progress, float angle, float feather, RasterImage result) {
        if(!compatible(a,b) || result==null || kind<0 || kind>5 ||
           !(progress>=0 && progress<=1 && angle>=-360 && angle<=360 &&
             feather>=0 && feather<=1) || (kind>=4 && !compatible(a,mask))) return 0;
        a.width()=>int width;
        a.height()=>int height;
        int left[width*height*4], right[left.size()], coverage[0];
        if(!a.exportPixels(left) || !b.exportPixels(right)) return 0;
        if(kind>=4) {
            coverage.size(left.size());
            if(!mask.exportPixels(coverage)) return 0;
        }
        Math.cos(angle*pi/180)=>float dx;
        Math.sin(angle*pi/180)=>float dy;
        Math.fabs(dx)+Math.fabs(dy)=>float extent;
        for(0=>int y;y<height;y++) for(0=>int x;x<width;x++) {
            (y*width+x)*4=>int i;
            progress=>float weight;
            if(kind>0) {
                (x+0.5)/width-0.5=>float u;
                (y+0.5)/height-0.5=>float v;
                0.0=>float level;
                if(kind==1) 0.5+(u*dx+v*dy)/extent=>level;
                if(kind==2) Math.sqrt(2*(u*u+v*v))=>level;
                if(kind==3) Math.fabs(u)+Math.fabs(v)=>level;
                if(kind>=4)
                    (0.2126*coverage[i]+0.7152*coverage[i+1]+0.0722*coverage[i+2])/255.0=>level;
                if(kind==5) level=>weight;
                else if(progress>0 && progress<1) {
                    if(feather>0) Math.max(0.0,Math.min(1.0,0.5+(progress-level)/feather))=>weight;
                    else (progress>=level ? 1.0 : 0.0)=>weight;
                }
            }
            (1.0-weight)*left[i+3]=>float alphaA;
            weight*right[i+3]=>float alphaB;
            alphaA+alphaB=>float alpha;
            for(0=>int c;c<3;c++)
                (alpha>0 ? Math.round((alphaA*left[i+c]+alphaB*right[i+c])/alpha)$int : 0)=>left[i+c];
            Math.round(alpha)$int=>left[i+3];
        }
        return result.importPixels(width,height,left);
    }

    fun static int overlay(RasterImage canvas, RasterImage layer, int x, int y,
                           int width, int height, float opacity, int mode) {
        if(canvas==null || layer==null || !canvas.loaded() || !layer.loaded() ||
           width<1 || height<1 || width>4096 || height>4096 || width*height>4194304) return 0;
        RasterImage scaled;
        int rgba[width*height*4];
        return scaled.copyFrom(layer,0) && scaled.resize(width,height) &&
               scaled.exportPixels(rgba) && canvas.compositeMode(x,y,width,height,rgba,opacity,mode);
    }

    // Inverse mapping in output pixel coordinates. Zoom and rotation pivot at the canvas center.
    fun static int transform(RasterImage source, RasterImage result,
                             float x, float y, float degrees, float zoom) {
        if(source==null || result==null || !source.loaded() ||
           source.width()*source.height()>4194304 ||
           !(x>=-4096 && x<=4096 && y>=-4096 && y<=4096 &&
             degrees>=-360 && degrees<=360 && zoom>=0.0625 && zoom<=16)) return 0;
        source.width()=>int width;
        source.height()=>int height;
        float map[width*height*2];
        Math.cos(degrees*pi/180)/zoom=>float cosine;
        Math.sin(degrees*pi/180)/zoom=>float sine;
        (width-1)*0.5=>float cx;
        (height-1)*0.5=>float cy;
        for(0=>int row;row<height;row++) for(0=>int col;col<width;col++) {
            col-cx-x=>float u;
            row-cy-y=>float v;
            2*(row*width+col)=>int i;
            cx+cosine*u+sine*v=>map[i];
            cy-sine*u+cosine*v=>map[i+1];
        }
        RasterImage staged;
        return staged.copyFrom(source,0) && staged.mapCoordinates(width,height,map,0,1,0) &&
               result.copyFrom(staged,1);
    }

    fun static int animated(RasterImage source, RasterImage result, float timeValue,
                           KeyframeCurve x, KeyframeCurve y, KeyframeCurve rotation, KeyframeCurve zoom) {
        if(x==null || y==null || rotation==null || zoom==null || !(timeValue>=0 && timeValue<=1000000000)) return 0;
        return transform(source,result,x.valueAt(timeValue),y.valueAt(timeValue),
                         rotation.valueAt(timeValue),zoom.valueAt(timeValue));
    }

    fun static int grade(RasterImage source, RasterImage result, int kind, float params[]) {
        if(source==null || result==null || params==null || !source.loaded() ||
           source.width()*source.height()>4194304 || kind<0 || kind>7) return 0;
        float coverage[source.width()*source.height()];
        for(0=>int i;i<coverage.size();i++) 1.0=>coverage[i];
        RasterImage staged;
        if(!staged.copyFrom(source,0)) return 0;
        if(kind<=4) {
            if(!staged.adjustTone(coverage,kind,params)) return 0;
        } else if(kind==5) {
            if(!staged.adjustAutoTone(coverage,0,1.0,params)) return 0;
        } else if(kind==6) {
            if(params.size()!=1 || !(params[0]>=-1 && params[0]<=1)) return 0;
            params[0]*0.5=>float tint;
            if(!staged.adjustTone(coverage,9,[tint,-tint,tint])) return 0;
        } else if(!staged.adjustAutoTone(coverage,1,1.0,params)) return 0;
        return result.copyFrom(staged,1);
    }
}
