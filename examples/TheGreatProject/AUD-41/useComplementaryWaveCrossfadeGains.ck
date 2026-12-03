// AUD-41.03: use Complementary Wave Crossfade Gains.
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
AudioWaveProject project;
check(project.create(8000),"create project");
project.addTrack(1,0) @=> AudioWaveTrack left;
project.addTrack(1,0) @=> AudioWaveTrack right;
check(left!=null && right!=null && left.add(a,0,"A")==0 && right.add(b,0,"B")==0,"place sources");
check(AudioWaveCrossfade.tracks(left,right,1,1,1,result),"apply equal-power overlap");
<<< "midpoint and equal-power prediction",result.sampleAt(2,0),0.75*Math.sqrt(0.5) >>>;
