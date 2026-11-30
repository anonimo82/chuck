@import "ModelIO";

public class ModelClipLibrary {
    string names[0];
    Model3D @ sources[0];
    int clips[0];

    fun int indexOf(string name) {
        for(0 => int i; i<names.size(); i++)
            if(names[i]==name) return i;
        return -1;
    }

    // Keep an independent model with the clip's original skeleton and channels.
    fun int add(string name, Model3D model, int clip) {
        if(name==null || name.length()==0 || names.size()>=256 || indexOf(name)>=0 ||
           model==null || clip<0 || clip>=model.animations()) return 0;
        Model3D snapshot;
        if(!snapshot.copyFrom(model)) return 0;
        names << name;
        sources << snapshot;
        clips << clip;
        return 1;
    }

    fun int remove(string name) {
        indexOf(name) => int index;
        if(index<0) return 0;
        names.erase(index);
        sources.erase(index);
        clips.erase(index);
        return 1;
    }

    fun int sample(Model3D result, string name, float time, int loop) {
        indexOf(name) => int index;
        if(index<0 || result==null || (loop!=0 && loop!=1)) return 0;
        Model3D snapshot;
        if(!snapshot.copyFrom(sources[index]) ||
           !snapshot.sampleAnimation(clips[index],time,loop)) return 0;
        return result.copyFrom(snapshot);
    }
}
