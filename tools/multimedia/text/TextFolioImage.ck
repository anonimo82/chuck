@import "./TextFolioLayout.ck";
@import "MediaAnalysis";

public class TextFolioImage {
    string filename;

    // Keep an operational path in memory. Loading is explicit.
    fun int link(string path) {
        if(!path.length() || path.length()>4096) return 0;
        path=>filename;
        return 1;
    }

    fun string path() { return filename; }

    fun int attach(TextFolio folio, int page, TextFrame frame) {
        if(!filename.length()) return -1;
        RasterImage image;
        if(!image.load(filename)) return -1;
        return TextFolioLayout.raster(folio,page,frame,image);
    }

    fun int refresh(TextFolio folio, int page, int layer) {
        if(folio==null || !filename.length()) return 0;
        RasterImage image;
        if(!image.load(filename) || image.width()>4096 || image.height()>4096 ||
           image.width()*image.height()>4194304) return 0;
        int rgba[image.width()*image.height()*4];
        return image.exportPixels(rgba) &&
               folio.replaceImage(page,layer,image.width(),image.height(),rgba);
    }

    fun static int cropped(TextFolio folio, int page, TextFrame frame, RasterImage source,
                           int x, int y, int width, int height) {
        if(source==null || !source.loaded()) return -1;
        RasterImage croppedImage;
        if(!croppedImage.copyFrom(source,0) || !croppedImage.crop(x,y,width,height)) return -1;
        return TextFolioLayout.raster(folio,page,frame,croppedImage);
    }

    fun static int masked(TextFolio folio, int page, TextFrame frame, RasterImage source,
                          int alpha[]) {
        if(folio==null || frame==null || source==null || alpha==null || !source.loaded()) return -1;
        source.width()=>int width;
        source.height()=>int height;
        width*height=>int count;
        if(width>4096 || height>4096 || count>4194304 || alpha.size()!=count) return -1;
        for(0=>int i;i<count;i++) if(alpha[i]<0 || alpha[i]>255) return -1;
        int rgba[count*4];
        if(!source.exportPixels(rgba)) return -1;
        for(0=>int i;i<count;i++) (rgba[i*4+3]*alpha[i]+127)/255=>rgba[i*4+3];
        return folio.addImage(page,frame,width,height,rgba);
    }

    fun static int clipped(TextFolio folio, int page, TextFrame frame, RasterImage source,
                           VectorImage pathImage) {
        if(source==null || pathImage==null || !source.loaded() ||
           source.width()>4096 || source.height()>4096 ||
           source.width()*source.height()>4194304) return -1;
        int alpha[source.width()*source.height()];
        if(!pathImage.exportAlpha(source.width(),source.height(),alpha)) return -1;
        return masked(folio,page,frame,source,alpha);
    }

    fun static int sampled(TextFolio folio, int page, TextFrame frame, RasterImage source,
                           int maxWidth, int maxHeight, int filter) {
        if(source==null || !source.loaded()) return -1;
        RasterImage sample;
        if(!source.thumbnail(sample,maxWidth,maxHeight,filter,0)) return -1;
        return TextFolioLayout.raster(folio,page,frame,sample);
    }

    fun static int rgb(int colorSpace, float components[]) {
        float rgbValues[3];
        if(!MediaColor.convertColor(colorSpace,0,components,rgbValues)) return -1;
        return ((Math.round(rgbValues[0]*255)$int)<<16) |
               ((Math.round(rgbValues[1]*255)$int)<<8) |
               (Math.round(rgbValues[2]*255)$int);
    }
}
