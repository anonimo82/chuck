@import "TextIO";

public class TextFolioNotes {
    string keys[0], bodies[0];
    int pages[0];

    fun int find(string key) {
        for(0=>int i;i<keys.size();i++) if(keys[i]==key) return i;
        return -1;
    }

    // Page -1 denotes an endnote. Keys remain stable when notes move.
    fun int set(string key, string body, int page) {
        if(key.length()<1 || key.length()>128 || body.length()<1 ||
           body.length()>4096 || page< -1 || page>127) return 0;
        find(key)=>int index;
        if(index<0) {
            if(keys.size()>=256) return 0;
            keys << key;
            bodies << body;
            pages << page;
        } else {
            body=>bodies[index];
            page=>pages[index];
        }
        return 1;
    }

    fun int remove(string key) {
        find(key)=>int index;
        if(index<0) return 0;
        keys.erase(index);
        bodies.erase(index);
        pages.erase(index);
        return 1;
    }

    fun string marker(string key) {
        find(key)=>int index;
        if(index<0) return "";
        (pages[index]<0 ? 128 : pages[index])=>int slot;
        1=>int number;
        for(0=>int i;i<keys.size();i++) {
            (pages[i]<0 ? 128 : pages[i])=>int candidate;
            if(candidate<slot || (candidate==slot && i<index)) number++;
        }
        return "["+number+"]";
    }

    fun string text(int page) {
        ""=>string result;
        for(0=>int i;i<keys.size();i++) if(pages[i]==page) {
            if(result.length()) result+"\n"=>result;
            result+marker(keys[i])+" "+bodies[i]=>result;
        }
        return result;
    }

    fun int footnotes(int pageIndex, TextPage page, TextStyle style, int height) {
        if(pageIndex<0 || pageIndex>127 || page==null || style==null) return 0;
        text(pageIndex)=>string content;
        if(!content.length()) { page.clearFooter(); return 1; }
        return page.setFooter(content,style,height);
    }

    fun TextDocument endnotes(TextStyle style) {
        if(style==null) return null;
        new TextDocument @=> TextDocument result;
        for(0=>int i;i<keys.size();i++) if(pages[i]==-1) {
            if(!result.addParagraph(marker(keys[i])+" "+bodies[i],style)) return null;
        }
        return result;
    }
}
