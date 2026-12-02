@import "RasterIO";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

RasterImage image;
float resolution[3];
verify(RasterIO.fileOrientation("rotated.tif")==6 &&
       RasterIO.autoOrientFile("rotated.tif","oriented.tif") &&
       RasterIO.fileOrientation("oriented.tif")==1 &&
       image.load("oriented.tif") && image.width()==1 && image.height()==2 &&
       image.pixelAt(0,0,0)==255 && image.pixelAt(0,1,2)==255,
       "orientation applies to pixels once");
verify(RasterIO.writeFileResolution("oriented.tif","inch.tif",300,150,1) &&
       RasterIO.fileResolution("inch.tif",resolution) &&
       resolution[0]==300 && resolution[1]==150 && resolution[2]==1 &&
       image.load("inch.tif") && image.width()==1 && image.height()==2,
       "resolution metadata preserves pixels");
verify(RasterIO.writeFileResolution("inch.tif","metric.tif",118,59,2) &&
       RasterIO.fileResolution("metric.tif",resolution) &&
       resolution[0]==118 && resolution[1]==59 && resolution[2]==2 &&
       !RasterIO.writeFileResolution("inch.tif","metric.tif",120,50,2),
       "metric units and exclusive output");

image.create(16,16);
image.fill(40,80,120,255);
image.save("original.jpg");
"<x:xmpmeta xmlns:x='adobe:ns:meta/'><rdf:RDF xmlns:rdf='http://www.w3.org/1999/02/22-rdf-syntax-ns#'><rdf:Description xmlns:dc='http://purl.org/dc/elements/1.1/' dc:title='test'/></rdf:RDF></x:xmpmeta>"=>string xml;
int bytes[xml.length()], info[0];
for(0=>int i;i<bytes.size();i++) xml.charAt(i)=>bytes[i];
verify(RasterIO.readProfile("original.jpg",2,info)==0 &&
       RasterIO.writeProfile("original.jpg","tagged.jpg",2,bytes) &&
       RasterIO.readProfile("tagged.jpg",2,info)==bytes.size(),
       "write XMP profile and query size");
int output[bytes.size()];
verify(RasterIO.readProfile("tagged.jpg",2,output)==bytes.size() &&
       output[0]==60 && output[bytes.size()-1]==62 &&
       RasterIO.writeProfile("tagged.jpg","clean.jpg",2,info) &&
       RasterIO.readProfile("clean.jpg",2,info)==0 &&
       RasterIO.readProfile("tagged.jpg",2,info)==bytes.size(),
       "read and remove XMP without altering source");
[69,120,105,102,0,0,73,73,42,0,8,0,0,0,1,0,
 18,1,3,0,1,0,0,0,6,0,0,0,0,0,0,0] @=> int exif[];
verify(RasterIO.writeProfile("tagged.jpg","exif.jpg",0,exif) &&
       RasterIO.readProfile("exif.jpg",0,info)>0 &&
       RasterIO.readProfile("exif.jpg",2,info)==bytes.size(),
       "write EXIF while preserving XMP");
[28,2,5,0,4,84,101,115,116] @=> int iptc[];
verify(RasterIO.writeProfile("tagged.jpg","iptc.jpg",1,iptc) &&
       RasterIO.readProfile("iptc.jpg",1,info)>=iptc.size(),
       "write and read IPTC");
