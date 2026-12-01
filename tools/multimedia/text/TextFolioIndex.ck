@import "TextIO";

public class TextFolioIndex {
    string labels[0];
    int pages[0], levels[0];

    // Level -1 is an index term. Nonnegative levels are contents headings.
    fun int mark(string label, int page, int level) {
        if(!label.length() || label.length()>512 || page<0 || page>127 ||
           level< -1 || level>8 || pages.size()>=512) return 0;
        labels << label;
        pages << page;
        levels << level;
        return 1;
    }

    fun void clear() {
        labels.clear();
        pages.clear();
        levels.clear();
    }

    fun int alphabetical(string left, string right) {
        Math.min(left.length(),right.length())$int=>int length;
        for(0=>int i;i<length;i++) {
            if(left.charAt(i)!=right.charAt(i)) return left.charAt(i)<right.charAt(i);
        }
        return left.length()<right.length();
    }

    fun TextDocument build(TextFolio folio, TextStyle style, int indexMode) {
        if(folio==null || style==null || (indexMode!=0 && indexMode!=1)) return null;
        int order[0];
        for(0=>int i;i<labels.size();i++) {
            if((levels[i]<0)!=indexMode) continue;
            if(pages[i]>=folio.pages()) return null;
            order << i;
            order.size()-1=>int j;
            while(j>0) {
                order[j-1]=>int prior;
                if(indexMode && labels[i]!=labels[prior]) {
                    if(!alphabetical(labels[i],labels[prior])) break;
                } else if(pages[i]>=pages[prior]) break;
                prior=>order[j];
                i=>order[j-1];
                j--;
            }
        }
        new TextDocument @=> TextDocument output;
        TextParagraphStyle layout;
        for(0=>int i;i<order.size();i++) {
            order[i]=>int item;
            folio.label(pages[item])=>string pageLabel;
            if(indexMode) {
                pages[item]=>int lastPage;
                while(i+1<order.size() && labels[order[i+1]]==labels[item]) {
                    pages[order[++i]]=>int page;
                    if(page==lastPage) continue;
                    pageLabel+", "+folio.label(page)=>pageLabel;
                    page=>lastPage;
                }
            }
            if(!indexMode) layout.marginLeft(12*levels[item]);
            if(!output.addParagraph(labels[item]+"\t"+pageLabel,style) ||
               !output.setParagraphLayout(output.paragraphCount()-1,layout)) return null;
        }
        return output;
    }
}
