// SCR-88.01: check Folio Resource Files.
// Arguments: input.
@import "../../../tools/multimedia/text/FolioBatch.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"Supply the paths listed in the header");

check(FolioBatch.resourcesPresent([me.arg(0)]),"find the requested local resource");
<<< "resource available", me.arg(0) >>>;
