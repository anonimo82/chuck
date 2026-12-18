// SCR-30.04: renumber Folio Note Markers.
@import "../../../tools/multimedia/text/TextFolioNotes.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioNotes notes;
TextStyle style;
check(notes.set("first","First note",0) && notes.set("last","Last note",0),"assign two note keys");
<<< "marker before removal", notes.marker("last") >>>;
check(notes.remove("first"),"remove the first note");
<<< "marker after removal", notes.marker("last") >>>;
