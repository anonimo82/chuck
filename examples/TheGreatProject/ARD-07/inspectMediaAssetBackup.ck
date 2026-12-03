// ARD-07.01: inspect Media Asset Backup.
// Arguments: backup.zip.
// Create the backup with python tools/multimedia/midi/media_assets.py pack backup.zip source.wav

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

archive.close();
<<< "source asset backup has a ZIP local header" >>>;
