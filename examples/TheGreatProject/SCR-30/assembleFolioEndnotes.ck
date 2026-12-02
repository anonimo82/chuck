// SCR-30.02: assemble Folio Endnotes.
@import "../../../tools/multimedia/text/TextFolioNotes.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioNotes notes;
TextStyle style;
check(notes.set("ref","End note",-1),"register an endnote");
<<< notes.endnotes(style).paragraphText(0) >>>;
