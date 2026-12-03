// SCR-73.02: draw Qr Code.
// Arguments: new.svg.
@import "../../../tools/multimedia/text/FolioCode.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the paths listed in the header");

FolioCode.qr("HELLO") @=> VectorImage graphic;
check(graphic!=null && graphic.save(me.arg(0)),"save the code as editable SVG");
<<< "encoded", "HELLO" >>>;
