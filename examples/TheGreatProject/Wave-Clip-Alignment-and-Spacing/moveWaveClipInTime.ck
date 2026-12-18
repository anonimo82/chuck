// AUD-10.01: move Wave Clip In Time.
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
check(track.at(0).move(25),"move clip to frame 25");
<<< track.at(0).start >>>;
