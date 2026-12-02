@import "./VideoTimelineEdit.ck";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int color(RasterImage image) {
    int pixels[image.width()*image.height()*4];
    if(!image.exportPixels(pixels)) return -1;
    return pixels[0]<<16 | pixels[1]<<8 | pixels[2];
}

VideoTimeline parent, child, edits;
RasterImage red, blue, output;
red.create(4,4);
red.fill(255,0,0,255);
blue.create(4,4);
blue.fill(0,0,255,255);
verify(parent.create(4,4,24,1,1,1,0) && child.create(4,4,24,1,1,1,0) &&
       parent.addTrack()==0 && child.addTrack()==0 && child.still(red,40)==0 &&
       child.place(0,0,0,0,10)==0 && parent.durationFrames()==0,
       "independent timelines and source intervals");
verify(parent.nest(child)==0 && parent.place(0,0,2,1,4)==0 &&
       parent.render(1,0,output) && color(output)==0xff0000 &&
       parent.nest(parent)<0 && child.nest(parent)<0, "nested rendering and cycle rejection");
parent.duplicate() @=> VideoTimeline snapshot;
verify(snapshot!=null && child.still(blue,10)==1 && child.place(0,1,0,0,10)==1 &&
       parent.render(1,0,output) && color(output)==0x0000ff &&
       snapshot.render(1,0,output) && color(output)==0xff0000, "live child and independent project copy");

verify(parent.addMarker(1,1,3)==0 && parent.addMarker(2,5,7)==1 &&
       parent.marks[0].first==parent.marks[0].end && parent.marks[1].category==7 &&
       parent.addMarker(5,2,7)<0, "point interval and category markers");

verify(edits.create(4,4,24,1,1,1,0) && edits.addTrack()==0 && edits.still(red,40)==0 &&
       edits.place(0,0,3,0,10)==0 && VideoTimelineEdit.split(edits,0,0,4) &&
       edits.tracks[0].at(1).offset==7, "split preserves source continuity");
VideoTimelineEdit.copy(edits,0,1) @=> MediaTimelineRegion copied;
VideoTimelineEdit.cut(edits,0,1) @=> MediaTimelineRegion moved;
verify(copied!=null && moved!=null && copied.offset==7 && edits.tracks[0].regions.size()==1 &&
       VideoTimelineEdit.paste(edits,0,moved,4) &&
       VideoTimelineEdit.duplicate(edits,0,0,10) && VideoTimelineEdit.remove(edits,0,2),
       "copy cut paste duplicate and delete without system clipboard");
verify(VideoTimelineEdit.setInOut(edits,0,1,8,14) &&
       !VideoTimelineEdit.setInOut(edits,0,1,38,41) &&
       VideoTimelineEdit.slip(edits,0,1,2) && edits.tracks[0].at(1).start==4 &&
       edits.tracks[0].at(1).offset==10, "source in/out bounds and slip");
verify(VideoTimelineEdit.roll(edits,0,0,1,2) &&
       edits.tracks[0].at(0).length==6 && edits.tracks[0].at(1).start==6 &&
       edits.tracks[0].at(1).offset==12 && edits.durationFrames()==10 &&
       !VideoTimelineEdit.roll(edits,0,0,1,4), "rolling edit preserves total duration");
verify(VideoTimelineEdit.rippleDelete(edits,0,3,4) && edits.durationFrames()==6 &&
       edits.tracks[0].at(1).start==3, "ripple deletion shifts the tail");
verify(VideoTimelineEdit.paste(edits,0,copied,2) && edits.durationFrames()==12 &&
       edits.tracks[0].at(0).length==2 && edits.tracks[0].at(1).start==8,
       "insert shifts and splits without overwriting");
verify(VideoTimelineEdit.paste(edits,0,copied,1,1) && edits.durationFrames()==12 &&
       edits.tracks[0].at(0).length==1 &&
       !VideoTimelineEdit.paste(edits,0,copied,1,2), "explicit overwrite preserves outside interval");

AudioBuffer audio;
verify(audio.importSamples(48000,1,[0.25,0.5]) && parent.sound.addAudio(audio)==0 &&
       parent.addAudioTrack(1)==0 && parent.sound.addRegion(0,0,0,0,2)>=0 &&
       VideoTimelineEdit.link(parent,0,0,0,0,8) && !VideoTimelineEdit.moveLinked(parent,8,-1) &&
       parent.tracks[0].at(0).start==1 && VideoTimelineEdit.moveLinked(parent,8,2) &&
       parent.tracks[0].at(0).start==3 && parent.sound.tracks[0].selected().at(0).start==4000,
       "linked video and audio move atomically on their time grids");
