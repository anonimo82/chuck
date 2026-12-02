// KDN-95.03: transcode Video Files In Batch.
// Arguments: input-a.mkv:input-b.mkv:new-a.mkv:new-b.mkv.
@import "../../../tools/multimedia/video/VideoTimelineBatch.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

check(me.args()==4,"supply the paths listed in the header");

[me.arg(0),me.arg(1)] @=> string inputs[];
[me.arg(2),me.arg(3)] @=> string outputs[];
check(VideoTimelineBatch.transcode(inputs,outputs,4,4,"ffv1",0,0,2,0)==2,"transcode both inputs");
<<< "output widths",VideoIO.width(outputs[0]),VideoIO.width(outputs[1]) >>>;
