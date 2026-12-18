// AUD-41.01: overlap Wave Clips.
@import "../../../tools/multimedia/audio/AudioWaveCrossfade.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioBuffer a,b,result;
check(a.importSamples(8000,1,[0.25,0.25,0.25,0.25]) &&
      b.importSamples(8000,1,[0.5,0.5,0.5,0.5]),"prepare two sources");
AudioWaveClip left,right;
check(left.setRange(a,0,4,0,"A") && right.setRange(b,0,4,2,"B") &&
      AudioWaveCrossfade.clips(left,right,0,result),"crossfade adjacent clips");
<<< "overlap samples",result.sampleAt(2,0),result.sampleAt(3,0) >>>;
