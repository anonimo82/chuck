// SCR-87.04: restore Native Folio.
// Arguments: backup.ckfolio:new-restored.ckfolio.
@import "../../../tools/multimedia/text/FolioBatch.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==2,"Supply the paths listed in the header");

TextFolio restored;
check(MediaFileState.restore(me.arg(0),me.arg(1),0) && restored.loadNative(me.arg(1)) && restored.validate(),
      "restore and validate the native document");
<<< "restored pages", restored.pages() >>>;
