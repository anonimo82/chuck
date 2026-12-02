@import "TextIO";
@import "MediaAnalysis";

public class FolioBatch {
    fun static TextDocument document(string title, string labels[], string values[], TextStyle style) {
        if(style==null || labels==null || values==null || labels.size()!=values.size() ||
           labels.size()<1 || labels.size()>256) return null;
        TextTable table;
        if(!table.create(labels.size(),2)) return null;
        for(0=>int i;i<labels.size();i++)
            if(!table.setCell(i,0,labels[i],style) || !table.setCell(i,1,values[i],style)) return null;
        new TextDocument @=> TextDocument output;
        if(!output.addParagraph(title,style) || !output.appendTable(table)) return null;
        return output;
    }

    // One result per job. Failures leave earlier valid outputs in place.
    fun static int export(TextFolio folios[], string paths[], int modes[], int results[]) {
        if(folios==null || paths==null || modes==null || results==null ||
           folios.size()!=paths.size() || folios.size()!=modes.size() ||
           folios.size()!=results.size() || folios.size()>128 || modes==results) return -1;
        0=>int written;
        for(0=>int i;i<folios.size();i++) {
            0=>results[i];
            if(folios[i]==null) continue;
            if(modes[i]==0) folios[i].saveNative(paths[i])=>results[i];
            if(modes[i]==1) folios[i].savePDF(paths[i])=>results[i];
            results[i]+=>written;
        }
        return written;
    }

    fun static int resourcesPresent(string paths[]) {
        if(paths==null) return 0;
        for(0=>int i;i<paths.size();i++) if(!MediaFileState.regularFile(paths[i])) return 0;
        return 1;
    }
}
