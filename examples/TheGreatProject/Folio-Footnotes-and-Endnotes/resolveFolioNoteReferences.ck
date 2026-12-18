// SCR-30.03: resolve Folio Note References.
@import "../../../tools/multimedia/text/TextFolioNotes.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

TextFolioNotes notes;
TextStyle style;
check(notes.set("ref","Page note",0) && notes.set("end","End note",-1),"register named references");
<<< "old location marker", notes.marker("end") >>>;
check(notes.set("end","Moved note",0) && notes.remove("ref"),"move the note and remove the first reference");
<<< notes.text(0) >>>;
