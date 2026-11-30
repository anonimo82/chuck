@import "ModelIO";
@import "RasterIO";

public class ModelTexturePaint {
    // Resolve a triangle hit to a texture pixel center (image rows run downward).
    fun static vec2 pixel(Model3D model, int mesh, int face, vec3 barycentric, RasterImage image) {
        if(model==null || image==null || !image.loaded() || model.faceSize(mesh,face)!=3 ||
           !(barycentric.x>=0.0 && barycentric.y>=0.0 && barycentric.z>=0.0) ||
           !(Math.fabs(barycentric.x+barycentric.y+barycentric.z-1.0)<=1e-6)) return @(-1.0,-1.0);
        model.meshVertices(mesh) => int count;
        if(count<1 || count>1000000) return @(-1.0,-1.0);
        float uv[2*count];
        if(!model.exportUV(mesh,uv)) return @(-1.0,-1.0);
        model.faceIndex(mesh,face,0) => int a;
        model.faceIndex(mesh,face,1) => int b;
        model.faceIndex(mesh,face,2) => int c;
        if(a<0 || b<0 || c<0 || a>=count || b>=count || c>=count) return @(-1.0,-1.0);
        uv[2*a]*barycentric.x+uv[2*b]*barycentric.y+uv[2*c]*barycentric.z => float u;
        uv[2*a+1]*barycentric.x+uv[2*b+1]*barycentric.y+uv[2*c+1]*barycentric.z => float v;
        if(!(u>=0.0 && u<=1.0 && v>=0.0 && v<=1.0)) return @(-1.0,-1.0);
        return @(u*(image.width()-1),(1.0-v)*(image.height()-1));
    }

    // Read a nearest pixel from the rendered RGBA8 snapshot.
    fun static vec4 sample(RasterImage image, vec2 location) {
        if(image==null || !image.loaded() || !inside(image,location)) return @(-1.0,-1.0,-1.0,-1.0);
        int rgba[4*image.width()*image.height()];
        if(!image.exportPixels(rgba)) return @(-1.0,-1.0,-1.0,-1.0);
        pixelIndex(image,location)*4 => int i;
        return @(rgba[i]/255.0,rgba[i+1]/255.0,rgba[i+2]/255.0,rgba[i+3]/255.0);
    }

    fun static int paint(RasterImage image, vec2 location, vec4 color) {
        if(image==null || !image.loaded() || !inside(image,location)) return 0;
        if(!(color.x>=0.0 && color.x<=1.0 && color.y>=0.0 && color.y<=1.0 &&
             color.z>=0.0 && color.z<=1.0 && color.w>=0.0 && color.w<=1.0)) return 0;
        float coverage[image.width()*image.height()];
        1.0 => coverage[pixelIndex(image,location)];
        return image.paintSelection(coverage,Math.round(255.0*color.x) $ int,
            Math.round(255.0*color.y) $ int,Math.round(255.0*color.z) $ int,color.w,0);
    }

    fun static int clone(RasterImage image, vec2 target, RasterImage source, vec2 origin, float opacity) {
        if(image==null || source==null || !image.loaded() || !source.loaded() ||
           !inside(image,target) || !inside(source,origin)) return 0;
        pixelIndex(image,target) => int at;
        pixelIndex(source,origin) => int from;
        float coverage[image.width()*image.height()];
        1.0 => coverage[at];
        (from%source.width()-at%image.width()) $ float => float dx;
        (from/source.width()-at/image.width()) $ float => float dy;
        return image.cloneSelection(source,coverage,[1.0,0.0,dx,0.0,1.0,dy,0.0,0.0,1.0],
                                    opacity,0,0,0);
    }

    fun static int inside(RasterImage image, vec2 point) {
        return point.x>=0.0 && point.y>=0.0 && point.x<=image.width()-1 && point.y<=image.height()-1;
    }

    fun static int pixelIndex(RasterImage image, vec2 point) {
        return (Math.floor(point.y+0.5) $ int)*image.width()+(Math.floor(point.x+0.5) $ int);
    }
}
