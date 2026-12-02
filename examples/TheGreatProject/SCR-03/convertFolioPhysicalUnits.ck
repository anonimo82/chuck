// SCR-03.04: convert Folio Physical Units.
@import "../../../tools/multimedia/text/TextFolioLayout.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

<<< "pixels per inch, 72 points, and 25.4 millimeters", TextFolioLayout.pixels(1.0,3), TextFolioLayout.pixels(72,1), TextFolioLayout.pixels(25.4,2) >>>;
