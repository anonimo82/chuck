@import "./AudioWaveProject.ck";
@import "./AudioWaveEdit.ck";
@import "./AudioWaveChannels.ck";
@import "./AudioWaveSamples.ck";

fun void check(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

AudioWaveProject project;
check(project.create(8000) && !project.create(0),"create project");
project.addTrack(1,4) @=> AudioWaveTrack mono;
project.addTrack(2,4) @=> AudioWaveTrack stereo;
check(mono!=null && stereo!=null && project.reorder(1,0) &&
      project.tracks[0]==stereo && stereo.group==mono.group,"tracks, ordering and groups");

AudioBuffer source;
check(source.importSamples(8000,1,[0.0,0.25,0.5,0.75]) && source.gain(2.0)==2.0 &&
      mono.add(source,10,"clip")==0 && stereo.add(source,0,"invalid")== -1,"clip snapshot");
check(mono.split(0,2) && mono.at(0).audio.frames()==2 && mono.at(1).start==12 &&
      mono.at(1).audio.sampleAt(0,0)==0.5 && mono.at(1).audio.gain()==2.0 &&
      mono.at(1).label=="clip","independent split and position");
project.duplicate() @=> AudioWaveProject copy;
check(copy!=null && mono.at(1).audio.setSample(0,0,0.25) &&
      copy.tracks[1].at(1).audio.sampleAt(0,0)==0.5 && mono.remove(0) &&
      copy.tracks[1].clips.size()==2,"deep project duplication");
check(copy.tracks[1].join(0) && copy.tracks[1].at(0).audio.frames()==4 &&
      copy.tracks[1].at(0).audio.sampleAt(3,0)==0.75,"join contiguous clips");
check(copy.tracks[1].split(0,2) && !copy.tracks[1].distribute([0,0],4,1) &&
      copy.tracks[1].at(0).start==10 && copy.tracks[1].distribute([1,0],4,1) &&
      copy.tracks[1].at(1).start==4 && copy.tracks[1].at(0).start==7,"distribute clips");
check(AudioWaveEdit.silence(source,2,3,0) && source.frames()==7 &&
      source.sampleAt(4,0)==0.0 && source.sampleAt(5,0)==0.5 &&
      AudioWaveEdit.shortenSilence(source,0.0,3,1) && source.frames()==5 &&
      source.sampleAt(3,0)==0.5 && source.gain()==2.0,"insert and shorten silence");
check(AudioWaveEdit.silence(source,1,1,1) && source.sampleAt(1,0)==0.0 &&
      AudioWaveEdit.splice(source,1,2,[0.25]) && source.frames()==4 &&
      source.sampleAt(1,0)==0.25 && source.sampleAt(2,0)==0.5,"replace and splice");
AudioBuffer rawRight, combined, separated;
check(rawRight.importSamples(8000,1,[0.25,0.5,0.75,1.0]) &&
      AudioWaveChannels.merge([source,rawRight],combined) && combined.channels()==2 &&
      AudioWaveChannels.reorder(combined,[1,0]) && !AudioWaveChannels.reorder(combined,[0,0]) &&
      AudioWaveChannels.separate(combined,0,separated) && separated.sampleAt(3,0)==1.0,
      "split merge and permute channels");
check(copy.selectGroup(4).size()==2 && copy.tracks[1].select(4,6).size()==1 &&
      copy.tracks[1].select(4,6)[0]==1 && copy.tracks[1].align(0,1,1) &&
      copy.tracks[1].at(0).start==5,"select clips and align");
check(AudioWaveSamples.frequencyBins(source,8,900.0,2100.0).size()==2 &&
      AudioWaveSamples.frequencyBins(source,8,900.0,2100.0)[0]==1 &&
      AudioWaveSamples.frequencyBins(source,7,0.0,1000.0).size()==0,"frequency selection");
check(Math.fabs(AudioWaveSamples.interpolate(rawRight,1.5,0,0)-0.625)<0.00001 &&
      Math.fabs(AudioWaveSamples.interpolate(rawRight,1.5,0,1)-0.625)<0.00001 &&
      Math.fabs(AudioWaveSamples.interpolate(rawRight,0.5,0,1)-0.359375)<0.00001,
      "linear and cubic sample interpolation");
AudioWaveEdit.cut(source,1,2) @=> AudioWaveClip removed;
check(removed!=null && removed.audio.sampleAt(0,0)==0.25 &&
      source.frames()==2 && AudioWaveEdit.duplicate(source,1,1,2) &&
      source.frames()==3 && source.sampleAt(2,0)==0.75,"cut and duplicate");
