// GIM-31.06: write Raster Xmp.
// Arguments: input.jpg:new.jpg.
@import "RasterIO";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

fun void requireNewFile(string path) {
    FileIO existing;
    if(existing.open(path,FileIO.READ)) {
        existing.close();
        check(0, "Choose a new output file: " + path);
    }
}

check(me.args()==2, "Supply the arguments listed in the header");
requireNewFile(me.arg(1));

"<x:xmpmeta xmlns:x='adobe:ns:meta/'><rdf:RDF xmlns:rdf='http://www.w3.org/1999/02/22-rdf-syntax-ns#'><rdf:Description xmlns:dc='http://purl.org/dc/elements/1.1/' dc:title='Study'/></rdf:RDF></x:xmpmeta>" => string xml;
int profile[xml.length()];
for(0 => int offset; offset < profile.size(); offset++) xml.charAt(offset) => profile[offset];
int query[0];
check(RasterIO.writeProfile(me.arg(0),me.arg(1),2,profile), "write profile");
<<< "stored profile bytes", RasterIO.readProfile(me.arg(1),2,query) >>>;
