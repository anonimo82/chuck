// AUD-01.04: duplicate Audio Wave Project.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioWaveProject project;
check(project.create(8000),"create an 8 kHz project");
AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
project.addTrack(1,4) @=> AudioWaveTrack track;
check(track!=null && track.add(audio,10,"Excerpt")==0,"place a named clip at frame ten");
project.duplicate() @=> AudioWaveProject copy;
check(copy!=null && copy.tracks[0].remove(0),"change the copied project");
<<< "original clip count",track.clips.size() >>>;
