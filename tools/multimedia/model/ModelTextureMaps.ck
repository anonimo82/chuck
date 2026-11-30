@import "ModelIO";
@import "RasterIO";
@import "ChuGL";

public class ModelTextureMaps {
    fun static int bump(RasterImage source, RasterImage destination, int channel, int strength) {
        if(source==null || destination==null || !source.loaded() || channel<0 || channel>3 ||
           strength<1 || strength>128) return 0;
        source.width() => int width;
        source.height() => int height;
        int pixels[4*width*height];
        if(!source.exportPixels(pixels)) return 0;
        RasterImage candidate;
        if(!candidate.importPixels(width,height,pixels)) return 0;
        float coverage[width*height];
        for(0 => int i; i<coverage.size(); i++) 1.0 => coverage[i];
        if(!candidate.morphologyRaster(coverage,3,strength,channel,0.0,1.0) ||
           !candidate.exportPixels(pixels)) return 0;
        return destination.importPixels(width,height,pixels);
    }

    fun static Texture upload(RasterImage source) {
        if(source==null || !source.loaded()) return null;
        source.width() => int width;
        source.height() => int height;
        int rgba[4*width*height];
        if(!source.exportPixels(rgba)) return null;
        float samples[rgba.size()];
        for(0 => int i; i<samples.size(); i++) rgba[i]/255.0 => samples[i];
        TextureDesc desc;
        width => desc.width;
        height => desc.height;
        Texture.FORMAT_RGBA8UNORM => desc.format;
        Texture data(desc);
        TextureWriteDesc region;
        width => region.width;
        height => region.height;
        data.write(samples,region);
        return data;
    }

    fun static int bind(PBRMaterial material, RasterImage normals, RasterImage occlusion) {
        if(material==null || (normals==null && occlusion==null)) return 0;
        Texture @ normalMap;
        Texture @ aoMap;
        if(normals!=null) {
            upload(normals) @=> normalMap;
            if(normalMap==null) return 0;
        }
        if(occlusion!=null) {
            upload(occlusion) @=> aoMap;
            if(aoMap==null) return 0;
        }
        if(normalMap!=null) material.normalMap(normalMap);
        if(aoMap!=null) material.aoMap(aoMap);
        return 1;
    }

    fun static int displace(Model3D result, Model3D source, int mesh, RasterImage map,
                            int channel, vec3 direction, float strength) {
        if(result==null || source==null || map==null || !map.loaded() || channel<0 || channel>3) return 0;
        source.meshVertices(mesh) => int count;
        if(count<1 || count>1000000) return 0;
        float uv[2*count];
        int rgba[4*map.width()*map.height()];
        if(!source.exportUV(mesh,uv) || !map.exportPixels(rgba)) return 0;
        vec3 offsets[count];
        for(0 => int i; i<count; i++) {
            uv[2*i] => float u;
            uv[2*i+1] => float v;
            if(!(u>=0.0 && u<=1.0 && v>=0.0 && v<=1.0)) return 0;
            Math.floor(u*(map.width()-1)+0.5) $ int => int x;
            Math.floor((1.0-v)*(map.height()-1)+0.5) $ int => int y;
            direction*(rgba[4*(y*map.width()+x)+channel]/255.0) => offsets[i];
        }
        return result.displaceFrom(source,mesh,offsets,strength);
    }
}
