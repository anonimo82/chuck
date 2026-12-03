// ARD-52.04: encode Media Machine Command.
@import "../../../tools/multimedia/midi/MediaTimecode.ck";
@import "../../../tools/multimedia/midi/MediaClipLauncher.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

MediaTimecode.machineCommand(127,2) @=> int packet[];
check(MediaTimecode.readMachineCommand(packet,10)==2,"decode broadcast Play");
<<< "decoded MMC command",MediaTimecode.readMachineCommand(packet,10) >>>;
