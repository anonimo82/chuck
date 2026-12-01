@import "ModelIO";
@import "./ModelObjectIdView.ck";

public class ModelCryptomatte {
    fun static GGen build(GMesh meshes[], string names[], int hashes[]) {
        if(meshes==null || names==null || hashes==null || meshes.size()<1 ||
           meshes.size()>4096 || meshes.size()!=names.size()) return null;
        int staged[0], ids[0];
        for(0 => int i; i<names.size(); i++) {
            ModelIO.cryptomatteHash(names[i]) => int hash;
            if(hash<0) return null;
            for(auto prior : staged)
                if(prior==hash) return null;
            staged << hash;
            ids << i+1;
        }
        ModelObjectIdView.build(meshes,ids) @=> GGen view;
        if(view!=null) {
            hashes.clear();
            for(auto hash : staged) hashes << hash;
        }
        return view;
    }

    // The texture must contain unmixed Object IDs at grid times the output resolution.
    // Call after the asynchronous readback completes.
    fun static int save(Texture texture, string path, string layer, int grid, int hashes[]) {
        if(texture==null || hashes==null || hashes.size()<1 || hashes.size()>4096 ||
           grid<1 || grid>8) return 0;
        texture.width() => int width;
        texture.height() => int height;
        if(width<1 || height<1 || width>8192 || height>8192 || width%grid || height%grid ||
           width*height>32000000 || (width/grid)*(height/grid)>4000000) return 0;
        texture.data() @=> float rgb[];
        if(rgb==null || rgb.size()!=4*width*height) return 0;

        int ids[width*height];
        0 => int index;
        for(0 => int y; y<height; grid +=> y) {
            for(0 => int x; x<width; grid +=> x) {
                for(0 => int row; row<grid; row++) {
                    for(0 => int column; column<grid; column++) {
                        4*((y+row)*width+x+column) => int pixel;
                        ModelObjectIdView.decode(@(rgb[pixel],rgb[pixel+1],rgb[pixel+2])) => int id;
                        if(id<0 || id>hashes.size()) return 0;
                        id => ids[index++];
                    }
                }
            }
        }
        return ModelIO.saveCryptomatte(path,layer,width/grid,height/grid,grid*grid,ids,hashes);
    }
}
