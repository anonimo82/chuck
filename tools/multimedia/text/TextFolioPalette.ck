@import "TextIO";
@import "VectorIO";

public class TextFolioPalette {
    string names[0];
    int colors[0];

    fun int size() { return colors.size(); }

    fun int find(string name) {
        for(0=>int i;i<names.size();i++) if(names[i]==name) return i;
        return -1;
    }

    fun int set(string name, int rgb) {
        if(!name.length() || name.length()>128 || rgb<0 || rgb>0xffffff) return 0;
        find(name)=>int index;
        if(index>=0) rgb=>colors[index];
        else {
            if(colors.size()>=256) return 0;
            names << name;
            colors << rgb;
        }
        return 1;
    }

    fun int color(string name) {
        find(name)=>int index;
        if(index>=0) return colors[index];
        return TextColor.named(name);
    }

    fun int importPalette(string file, string prefix) {
        if(!prefix.length() || prefix.length()>125) return 0;
        VectorImage source;
        if(!source.create(1,1) || !source.importPalette(file)) return 0;
        source.paletteSize()=>int count;
        if(count<1 || count>256) return 0;
        int imported[count];
        if(!source.getPalette(imported)) return 0;
        string nextNames[0];
        int nextColors[0];
        for(0=>int i;i<count;i++) {
            nextNames << (prefix+i);
            nextColors << imported[i];
        }
        nextNames @=> names;
        nextColors @=> colors;
        return 1;
    }

    fun static vec4 cmyk(int packed) {
        if(packed<0 || packed>0xffffff) return @(-1,-1,-1,-1);
        ((packed>>16)&255)/255.0=>float red;
        ((packed>>8)&255)/255.0=>float green;
        (packed&255)/255.0=>float blue;
        Math.max(red,Math.max(green,blue))=>float light;
        if(light==0) return @(0,0,0,1);
        return @(1-red/light,1-green/light,1-blue/light,1-light);
    }

    fun static int rgb(vec4 ink) {
        if(!(ink.x>=0 && ink.x<=1 && ink.y>=0 && ink.y<=1 &&
             ink.z>=0 && ink.z<=1 && ink.w>=0 && ink.w<=1)) return -1;
        return ((Math.round(255*(1-ink.x)*(1-ink.w))$int)<<16) |
               ((Math.round(255*(1-ink.y)*(1-ink.w))$int)<<8) |
               (Math.round(255*(1-ink.z)*(1-ink.w))$int);
    }
}
