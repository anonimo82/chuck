// SCR-30.01: place Folio Footnotes.
@import "../../../tools/multimedia/text/TextFolioNotes.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioNotes notes;
TextStyle style;
TextPage page;
check(notes.set("ref","Page note",0) && notes.footnotes(0,page,style,32),"reserve footer space on page zero");
<<< "reserved footer height", page.footerHeight() >>>;
