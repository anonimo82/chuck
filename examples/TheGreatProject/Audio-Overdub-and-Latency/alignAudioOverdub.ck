// AUD-59.03: align audio overdub.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";

AudioBuffer buffer;
AudioBuffer take;
buffer.importSamples(8000,1,[0.0,0.0,0.0]);
take.importSamples(8000,1,[0.0,0.5,0.25]);
AudioWaveRecording.latency(take,0,0,0.4) => int latency;
AudioWaveRecording.overdub(buffer,take,1,latency,1.0,buffer);
<<< "aligned frames", buffer.sampleAt(0,0), buffer.sampleAt(1,0), buffer.sampleAt(2,0) >>>;
