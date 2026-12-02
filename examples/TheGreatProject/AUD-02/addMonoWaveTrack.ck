// AUD-02.01: add Mono Wave Track.
@import "../../../tools/multimedia/audio/AudioWaveProject.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioWaveProject project;
check(project.create(8000),"create an 8 kHz project");
check(project.addTrack(1,0)!=null,"add mono track");
<<< "mono track created",project.tracks.size() >>>;
