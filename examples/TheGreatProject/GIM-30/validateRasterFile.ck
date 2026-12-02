// GIM-30.14: validate Raster File.
// Arguments: input.
@import "RasterIO";

if(me.args()!=1) { <<< "ERROR: Supply an input filename" >>>; me.exit(); }

<<< "signature", RasterIO.detectFileFormat(me.arg(0)), "decodable", RasterIO.validateFile(me.arg(0)) >>>;
