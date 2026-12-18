// AUD-11.03: mix Wave Project To Stereo.
@import "../../../tools/multimedia/audio/AudioWaveMix.ck";

fun void check(int ok, string action) {
    if(!ok) {
        <<< "ERROR", action >>>;
        me.exit();
    }
}

AudioWaveProject project;
check(project.create(8000),"create an 8 kHz project");
project.addTrack(1,4) @=> AudioWaveTrack mono;
project.addTrack(2,4) @=> AudioWaveTrack stereo;
check(mono!=null && stereo!=null,"create two tracks");
AudioBuffer audio;
check(audio.importSamples(8000,1,[0.0,0.25,0.5,0.75]),"create four mono samples");
AudioBuffer right,result;
check(right.importSamples(8000,2,[0.25,0.0]) && mono.add(audio,1,"Mono")==0 &&
      stereo.add(right,1,"Stereo")==0,"place two overlapping clips");
check(AudioWaveMix.render(project,2,result),"render stereo output");
<<< result.channels(),result.sampleAt(1,0),result.sampleAt(1,1) >>>;
