// AUD-56.04: select capture source.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";

AudioBuffer buffer;
Step left, right, aux;
0.25 => left.next;
0.5 => right.next;
0.75 => aux.next;

AudioWaveRecording.capture([aux $ UGen,left $ UGen],now,8,0.0,0,buffer);
<<< "channels and first sample", buffer.channels(), buffer.sampleAt(0,0) >>>;
