// SCR-76.02: draw Folio Bar Chart.
// Arguments: new.svg.
@import "../../../tools/multimedia/text/FolioGraphics.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the paths listed in the header");

FolioGraphics.bars([1.0,2.0,4.0],0x335577) @=> VectorImage chart;
check(chart!=null && chart.save(me.arg(0)),"export a chart from three values");
<<< "chart", me.arg(0) >>>;
