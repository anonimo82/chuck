@import "VectorIO";

public class FolioGraphics {
    // Boxes in document order, with connector arrows between neighbours.
    fun static VectorImage diagram(string labels[], int rgb) {
        if(labels==null || labels.size()<1 || labels.size()>16 ||
           rgb<0 || rgb>0xffffff) return null;
        new VectorImage @=> VectorImage drawing;
        if(!drawing.create(labels.size()*128-12,64)) return null;
        for(0=>int i;i<labels.size();i++) {
            if(!labels[i].length() || labels[i].length()>18) return null;
            i*128=>int x;
            if(drawing.addRect(x,12,104,40,0xffffff,1)<0 ||
               drawing.addRect(x,12,104,2,rgb,1)<0 ||
               drawing.addText(labels[i],"Sans",10,400,0,x+6,35,rgb,1)<0) return null;
            if(i+1<labels.size()) {
                if(drawing.addLine(x+104,32,x+124,32,1,rgb,1)<0 ||
                   drawing.addPolygon([x+120.0,28.0,x+127.0,32.0,x+120.0,36.0],rgb,1)<0)
                    return null;
            }
        }
        return drawing;
    }

    fun static VectorImage bars(float values[], int rgb) {
        if(values==null || values.size()<1 || values.size()>64 ||
           rgb<0 || rgb>0xffffff) return null;
        0.0=>float peak;
        for(0=>int i;i<values.size();i++) {
            if(!(values[i]>=0 && values[i]<1e300)) return null;
            Math.max(peak,values[i])=>peak;
        }
        new VectorImage @=> VectorImage drawing;
        values.size()*12+8=>int width;
        if(!drawing.create(width,112) || drawing.addLine(0,104,width,104,1,0,1)<0) return null;
        if(peak>0) for(0=>int i;i<values.size();i++) {
            (values[i]/peak)*100=>float height;
            if(height>0 && drawing.addRect(6+i*12,104-height,8,height,rgb,1)<0) return null;
        }
        return drawing;
    }
}
