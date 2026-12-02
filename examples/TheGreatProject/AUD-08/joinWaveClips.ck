// AUD-08.02: join Wave Clips.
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
check(track.split(0,2) && track.join(0),"join contiguous pieces");
<<< track.clips.size(),track.at(0).audio.frames() >>>;
