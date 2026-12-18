// AUD-56.03: capture multichannel.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";

AudioBuffer buffer;
Step left, right, aux;
0.25 => left.next;
0.5 => right.next;
0.75 => aux.next;

AudioWaveRecording.capture([left $ UGen,right $ UGen,aux $ UGen],now,8,0.0,0,buffer);
<<< "channels and first sample", buffer.channels(), buffer.sampleAt(0,0) >>>;
