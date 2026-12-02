@import "ChuGL";
@import "../model/ModelTextureMaps.ck";
@import "./VideoFrameComposite.ck";

public class VideoTextureComposite {
    fun static int masked(PBRMaterial material, RasterImage a, RasterImage b, RasterImage mask) {
        if(material==null) return 0;
        RasterImage image;
        if(!VideoFrameComposite.transition(a,b,mask,5,0,0,0,image)) return 0;
        ModelTextureMaps.upload(image) @=> Texture output;
        if(output==null) return 0;
        material.colorMap(output);
        return 1;
    }

    fun static int pair(PBRMaterial left, RasterImage a, PBRMaterial right, RasterImage b) {
        if(left==null || right==null || left==right) return 0;
        ModelTextureMaps.upload(a) @=> Texture first;
        ModelTextureMaps.upload(b) @=> Texture last;
        if(first==null || last==null) return 0;
        left.colorMap(first);
        right.colorMap(last);
        return 1;
    }
}
