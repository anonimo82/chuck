// AUD-59.01: measure audio latency.
@import "../../../tools/multimedia/audio/AudioWaveRecording.ck";

AudioBuffer buffer;
buffer.importSamples(8000,1,[0.0,0.0,0.75,0.0]);
<<< "synthetic latency in frames", AudioWaveRecording.latency(buffer,0,0,0.5) >>>;
