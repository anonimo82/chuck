// AUD-02.03: add Multiple Wave Tracks.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioWaveProject project;
check(project.create(8000),"create an 8 kHz project");
check(project.addTrack(1,0)!=null && project.addTrack(2,0)!=null,"add two tracks");
<<< "track count",project.tracks.size() >>>;
