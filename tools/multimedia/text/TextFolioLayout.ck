@import "TextIO";
@import "RasterIO";
@import "VectorIO";
@import "MediaGeometry";

public class TextFolioLayout {
    // Unit 0 pixels, 1 points, 2 millimetres, 3 inches.
    fun static int pixels(float value, int unit) {
        if(unit<0 || unit>3 || !(value>=0 && value<=4096)) return -1;
        [1.0,96.0/72.0,96.0/25.4,96.0] @=> float scale[];
        Math.round(value*scale[unit]) $ int=>int size;
        return (size<=4096 ? size : -1);
    }

    fun static int setPaper(TextPage page, float width, float height, int unit, int landscape) {
        if(page==null || (landscape!=0 && landscape!=1)) return 0;
        pixels(width,unit)=>int w;
        pixels(height,unit)=>int h;
        if(landscape) { Math.max(w,h) $ int=>int longSide; Math.min(w,h) $ int=>h; longSide=>w; }
        else { Math.min(w,h) $ int=>int shortSide; Math.max(w,h) $ int=>h; shortSide=>w; }
        if(w<1 || h<1 || w*h>4194304 || w<=page.marginLeft()+page.marginRight() ||
           h<=page.marginTop()+page.marginBottom()) return 0;
        return page.width(w)==w && page.height(h)==h;
    }

    fun static int paper(TextPage page, string format, int landscape) {
        if(format=="A3") return setPaper(page,297.0,420.0,2,landscape);
        if(format=="A4") return setPaper(page,210.0,297.0,2,landscape);
        if(format=="A5") return setPaper(page,148.0,210.0,2,landscape);
        if(format=="Letter") return setPaper(page,8.5,11.0,3,landscape);
        if(format=="Legal") return setPaper(page,8.5,14.0,3,landscape);
        return 0;
    }

    // Horizontal em subdivisions and vertical baseline increments, in pixels.
    fun static int typeGrid(MediaGeometry geometry, TextStyle style, int subdivisions,
                           float leading, float x, float y) {
        if(geometry==null || style==null || subdivisions<1 || subdivisions>64) return 0;
        style.metrics("M")=>vec4 metrics;
        if(metrics.y<=0 || !(leading>=0 && leading<=512)) return 0;
        return geometry.grid(style.fontSize()/subdivisions,metrics.y+leading,x,y);
    }

    fun static int raster(TextFolio folio, int page, TextFrame frame, RasterImage image) {
        if(folio==null || frame==null || image==null || !image.loaded() ||
           image.width()>4096 || image.height()>4096 || image.width()*image.height()>4194304) return -1;
        int rgba[image.width()*image.height()*4];
        if(!image.exportPixels(rgba)) return -1;
        return folio.addImage(page,frame,image.width(),image.height(),rgba);
    }

    // Sample the vector source at the requested frame resolution.
    fun static int vector(TextFolio folio, int page, TextFrame frame, VectorImage image) {
        if(folio==null || frame==null || image==null ||
           frame.width()*frame.height()>4194304) return -1;
        int rgba[frame.width()*frame.height()*4];
        if(!image.exportPixels(frame.width(),frame.height(),rgba)) return -1;
        return folio.addImage(page,frame,frame.width(),frame.height(),rgba);
    }
}
