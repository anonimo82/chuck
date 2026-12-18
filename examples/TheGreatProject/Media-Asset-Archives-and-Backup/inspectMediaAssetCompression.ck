// ARD-07.03: inspect Media Asset Compression.
// Arguments: backup.zip.
// Create a compressed archive with python tools/multimedia/midi/media_assets.py pack backup.zip source.wav

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==1,"supply the paths listed in the header");
FileIO archive;
check(archive.open(me.arg(0),FileIO.READ|FileIO.BINARY),"open the ZIP archive");
check(archive.readInt(IO.INT8)==0x50 && archive.readInt(IO.INT8)==0x4b &&
      archive.readInt(IO.INT8)==3 && archive.readInt(IO.INT8)==4,"read the first ZIP local header");

for(0=>int i;i<4;i++) archive.readInt(IO.INT8);
archive.readInt(IO.INT8)=>int low;
archive.readInt(IO.INT8)=>int high;
archive.close();
low+(high<<8)=>int compression;
check(compression==8,"check the DEFLATE method of the first ZIP entry");
<<< "ZIP compression method",compression >>>;
