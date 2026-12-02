// AUD-59.02: overdub audio buffer.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";

AudioBuffer buffer;
AudioBuffer take;
buffer.importSamples(8000,1,[0.25,0.25,0.25]);
take.importSamples(8000,1,[0.25,0.5,0.0]);
AudioWaveRecording.overdub(buffer,take,0,0,1.0,buffer);
<<< "mixed frame", buffer.sampleAt(1,0) >>>;
