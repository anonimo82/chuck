@import "ChuGL";
@import "RasterIO";

public class ModelSceneOptics {
    // Approximate an emitter with an evenly weighted grid of point lights.
    fun static GGen areaGrid(float width, float height, int columns, int rows,
                             vec3 color, float intensity, float radius) {
        if(!(width>0 && width<=1e9 && height>0 && height<=1e9 &&
             intensity>=0 && intensity<=1e9 && radius>0 && radius<=1e9) ||
           !(color.x>=0 && color.x<=1 && color.y>=0 && color.y<=1 && color.z>=0 && color.z<=1) ||
           columns<1 || columns>8 || rows<1 || rows>8) return null;
        GGen root;
        for(0 => int row; row<rows; row++) {
            for(0 => int col; col<columns; col++) {
                GPointLight light;
                light.pos(@(width*((col+0.5)/columns-0.5),height*((row+0.5)/rows-0.5),0.0));
                light.color(color);
                light.intensity(intensity/(rows*columns));
                light.radius(radius);
                light --> root;
            }
        }
        return root;
    }

    fun static int perspective(GCamera camera, float sensorHeight, float focalLength,
                               float nearClip, float farClip) {
        if(camera==null || !(sensorHeight>0 && sensorHeight<=1e9 && focalLength>0 &&
           focalLength<=1e9 && nearClip>0 && farClip>nearClip && farClip<=1e9)) return 0;
        2.0*Math.atan(sensorHeight/(2.0*focalLength)) => float angle;
        if(!(angle>=1e-6 && angle<=pi-1e-6)) return 0;
        camera.perspective();
        camera.fov(angle);
        camera.clip(nearClip,farClip);
        return 1;
    }

    fun static int orthographic(GCamera camera, float height, float nearClip, float farClip) {
        if(camera==null || !(height>0 && height<=1e9 && nearClip>0 &&
           farClip>nearClip && farClip<=1e9)) return 0;
        camera.orthographic();
        camera.viewSize(height);
        camera.clip(nearClip,farClip);
        return 1;
    }

    fun static int depthOfField(RasterImage image, float depth[], float focus,
                                float spread, int radius) {
        if(image==null || !image.loaded() || depth==null ||
           !(focus>=0 && focus<=1e9 && spread>0 && spread<=1e9) ||
           radius<1 || radius>32 || depth.size()!=image.width()*image.height()) return 0;
        float coverage[depth.size()], radii[depth.size()];
        for(0 => int i; i<depth.size(); i++) {
            if(!(depth[i]>=0 && depth[i]<=1e9)) return 0;
            1.0 => coverage[i];
            Math.min(1.0,Math.fabs(depth[i]-focus)/spread) => radii[i];
        }
        return image.blurRadiusMap(coverage,radii,1,radius,1.0);
    }

    // Compose square 90-degree camera views in the order +X, -X, +Y, -Y, +Z, -Z.
    // Use +Y up for the horizontal views, -Z up for +Y, and +Z up for -Y.
    fun static int panorama(RasterImage faces[], RasterImage destination, int width, int height) {
        if(faces==null || faces.size()!=6 || destination==null ||
           width<1 || width>4096 || height<1 || height>2048 || faces[0]==null) return 0;
        faces[0].width() => int side;
        if(side<1 || side>1024) return 0;
        int cube[6][4*side*side];
        for(0 => int face; face<6; face++)
            if(faces[face]==null || faces[face].width()!=side || faces[face].height()!=side ||
               !faces[face].exportPixels(cube[face])) return 0;
        int output[4*width*height];
        for(0 => int row; row<height; row++) {
            pi*(0.5-(row+0.5)/height) => float latitude;
            Math.sin(latitude) => float y;
            Math.cos(latitude) => float ring;
            for(0 => int col; col<width; col++) {
                2.0*pi*((col+0.5)/width-0.5) => float longitude;
                ring*Math.sin(longitude) => float x;
                ring*Math.cos(longitude) => float z;
                Math.fabs(x) => float ax;
                Math.fabs(y) => float ay;
                Math.fabs(z) => float az;
                int face;
                float u, v;
                if(ax>=ay && ax>=az) {
                    if(x>=0) { 0 => face; -z/ax => u; } else { 1 => face; z/ax => u; }
                    -y/ax => v;
                } else if(ay>=az) {
                    if(y>=0) { 2 => face; z/ay => v; } else { 3 => face; -z/ay => v; }
                    x/ay => u;
                } else {
                    if(z>=0) { 4 => face; x/az => u; } else { 5 => face; -x/az => u; }
                    -y/az => v;
                }
                Math.min(side-1,Math.max(0,Math.floor((1.0-u)*side*0.5))) $ int => int px;
                Math.min(side-1,Math.max(0,Math.floor((v+1.0)*side*0.5))) $ int => int py;
                4*(py*side+px) => int start;
                4*(row*width+col) => int result;
                for(0 => int channel; channel<4; channel++)
                    cube[face][start+channel] => output[result+channel];
            }
        }
        return destination.importPixels(width,height,output);
    }
}
