// SCR-76.01: draw Folio Structure Diagram.
// Arguments: new.svg.
@import "../../../tools/multimedia/text/FolioGraphics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the paths listed in the header");

FolioGraphics.diagram(["Read","Validate","Write"],0x335577) @=> VectorImage diagram;
check(diagram!=null && diagram.save(me.arg(0)),"export a diagram with three nodes");
<<< "diagram", me.arg(0) >>>;
