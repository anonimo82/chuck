@import "../audio/AudioWaveRecording.ck";
@import "MediaTransport";
@import "VideoIO";
@import "MidiFileIO";

fun void verify(int ok, string action) {
    if(!ok) { <<< "FAIL", action >>>; me.exit(); }
    <<< "PASS", action >>>;
}

fun int transfer(MediaLoopback sender, MediaLoopback receiver, int packet[], int result[]) {
    if(!sender.sendPacket(packet)) return 0;
    for(0=>int i;i<100000 && receiver.packetSize()==0;i++) {
        if(sender.poll()<0 || receiver.poll()<0) return 0;
    }
    return receiver.packetSize()==result.size() && receiver.receivePacket(result);
}

Step left, right;
left.next(0.25);
right.next(-0.5);
AudioBuffer take;
[left$UGen,right$UGen] @=> UGen sources[];
float pcm[8];
verify(AudioWaveRecording.capture(sources,now+2::samp,4,0.2,0,take) &&
       take.channels()==2 && take.exportSamples(pcm) &&
       pcm[0]==0.25 && pcm[1]==-0.5,"capture routed stereo in channel order");

VideoCapture capture;
int rgba[8];
verify(capture.openTexture(2,1) &&
       capture.ingestTexture(0.001,[1.0,0.0,0.0,1.0,0.0,0.0,1.0,0.5]) &&
       capture.exportPixels(rgba) && rgba[0]==255 && rgba[6]==255 && rgba[7]==255,
       "capture texture RGBA snapshot");
Math.round(capture.timestamp()*1000000)$int=>int timestamp;

MediaLoopback sender, receiver;
verify(receiver.listen(0) && sender.connect(receiver.port()),"open local transport");
0=>int accepted;
for(0=>int i;i<100000 && accepted==0;i++) receiver.accept()=>accepted;
verify(accepted==1 && sender.connected() && receiver.connected(),"accept local connection");

MediaPCMStream stream;
MediaAudioVideo playback;
int packetAudio[64], packetVideo[72], receivedAudio[64], receivedVideo[72];
verify(timestamp==1000 && stream.configure(1,take.sampleRate(),2,timestamp,0) &&
       playback.configure(1,2,take.sampleRate(),2,timestamp,0,0,0,8,2,3,1,16) &&
       stream.encodeBlock(pcm,packetAudio),"encode captured PCM with common clock");
verify(transfer(sender,receiver,packetAudio,receivedAudio) && playback.push(receivedAudio) &&
       playback.availableAudio()==4 && !playback.started(),"transport PCM and wait for video");
verify(MediaVideoFragment.encode(2,0,timestamp,2,1,0,0,rgba,packetVideo) &&
       transfer(sender,receiver,packetVideo,receivedVideo) && playback.push(receivedVideo) &&
       playback.started() && playback.videoDue() && playback.videoTimestamp()==timestamp &&
       playback.audioLimit()==0,"video uses capture timestamp and gates audio");
int output[8];
float samples[8];
verify(playback.pullVideo(output) && playback.pullAudio(samples) &&
       playback.consumedFrames()==4 && playback.pendingVideo()==0,
       "render synchronized frame and samples");
0=>int differences;
for(0=>int i;i<rgba.size();i++) if(rgba[i]!=output[i]) differences++;
for(0=>int i;i<pcm.size();i++) if(Math.fabs(pcm[i]-samples[i])>0.0001) differences++;
verify(differences==0,"received pixels exact and PCM within quantization");

MidiCapture midiTake;
MediaMIDIStream midiStream;
MediaAudioMidi midiPlayback;
int packetMidi[40], receivedMidi[40], event[6];
verify(midiTake.create(480,120) && midiTake.start(1.0) &&
       midiTake.recordMessage(1.0,144,64,100) && midiTake.stop(1.001) &&
       midiTake.count()==1 && midiStream.configure(3,0,timestamp) &&
       midiStream.encodeEvent(timestamp+Math.round(midiTake.secondsAt(0)*1000000)$int,
                              midiTake.byteAt(0,0),midiTake.byteAt(0,1),midiTake.byteAt(0,2),packetMidi),
       "encode a captured MIDI event on the PCM clock");
verify(midiPlayback.configure(1,3,take.sampleRate(),2,timestamp,0,0,8,2,2) &&
       transfer(sender,receiver,packetMidi,receivedMidi) && midiPlayback.push(receivedMidi) &&
       !midiPlayback.midiDue(),"hold received MIDI until PCM is ready");
verify(transfer(sender,receiver,packetAudio,receivedAudio) && midiPlayback.push(receivedAudio) &&
       midiPlayback.midiDue() && !midiPlayback.pullAudio(samples) &&
       midiPlayback.popMidi(event) && event[2]==timestamp && event[3]==144 &&
       event[4]==64 && event[5]==100,"deliver the captured MIDI bytes before the coincident audio");
verify(midiPlayback.pullAudio(samples) && midiPlayback.consumedFrames()==4 &&
       Math.fabs(samples[0]-pcm[0])<0.0001 && Math.fabs(samples[1]-pcm[1])<0.0001,
       "resume ordered PCM after MIDI delivery");
