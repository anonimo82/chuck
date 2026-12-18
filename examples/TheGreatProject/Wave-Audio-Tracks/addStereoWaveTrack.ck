// AUD-02.02: add Stereo Wave Track.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioWaveProject project;
check(project.create(8000),"create an 8 kHz project");
check(project.addTrack(2,0)!=null,"add stereo track");
<<< "stereo track created",project.tracks.size() >>>;
