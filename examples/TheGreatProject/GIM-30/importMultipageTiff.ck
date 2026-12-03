// GIM-30.05: import Multipage Tiff.
// Arguments: input.tiff.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1, "Supply the arguments listed in the header");

RasterSequence pages;
RasterImage page;
check(pages.load(me.arg(0)) && pages.page(0,page), "read pages");
<<< "page count and first-page dimensions", pages.count(), page.width(), page.height() >>>;
