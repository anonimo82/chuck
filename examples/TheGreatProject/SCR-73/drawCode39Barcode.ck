// SCR-73.01: draw Code39Barcode.
// Arguments: new.svg.
@import "../../../tools/multimedia/text/FolioCode.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the paths listed in the header");

FolioCode.barcode("A1") @=> VectorImage graphic;
check(graphic!=null && graphic.save(me.arg(0)),"save the code as editable SVG");
<<< "encoded", "A1" >>>;
