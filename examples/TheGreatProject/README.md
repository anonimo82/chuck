# The Great Project examples

Each ChucK script demonstrates one capability. Its first comment gives the canonical capability ID. The current collection covers F12 capture and F13 effect chains. It uses synthetic inputs and prints samples, pixel values or timeline state.

Build the optional multimedia chugins using the [multimedia build guide](../../tools/multimedia/README.md). From the repository root, run an example with the installed chugin directory on the auto-load path. For example, with the project Windows build:

    chuck --silent --chugin-path-auto-load:build/multimedia-windows/install/chugins examples/TheGreatProject/maskRasterEffect.ck

Capture examples use software sources. Running them requires no physical audio, video or MIDI device.

| Capability | Example |
| --- | --- |
| AUD-59.03 | [alignAudioOverdub.ck](alignAudioOverdub.ck) |
| GIM-32.02 | [assignEffectToLayer.ck](assignEffectToLayer.ck) |
| GIM-32.09 | [bakeRasterEffects.ck](bakeRasterEffects.ck) |
| GIM-32.11 | [blendRasterEffect.ck](blendRasterEffect.ck) |
| AUD-64.03 | [bypassAudioEffect.ck](bypassAudioEffect.ck) |
| KDN-90.03 | [bypassVideoChain.ck](bypassVideoChain.ck) |
| AUD-56.01 | [captureMono.ck](captureMono.ck) |
| AUD-56.03 | [captureMultichannel.ck](captureMultichannel.ck) |
| AUD-56.02 | [captureStereo.ck](captureStereo.ck) |
| AUD-64.02 | [chainAudioEffects.ck](chainAudioEffects.ck) |
| GIM-32.08 | [chainRasterEffects.ck](chainRasterEffects.ck) |
| KDN-90.04 | [chainVideoEffects.ck](chainVideoEffects.ck) |
| AUD-55.03 | [changeSpectralOverlap.ck](changeSpectralOverlap.ck) |
| ARD-19.01 | [compAudioTakes.ck](compAudioTakes.ck) |
| GIM-32.01 | [createRasterEffect.ck](createRasterEffect.ck) |
| ARD-18.01 | [cycleAudioRecording.ck](cycleAudioRecording.ck) |
| GIM-32.05 | [disableRasterEffect.ck](disableRasterEffect.ck) |
| GIM-32.03 | [editEffectParameters.ck](editEffectParameters.ck) |
| GIM-32.04 | [enableRasterEffect.ck](enableRasterEffect.ck) |
| ARD-20.01 | [gateTimelineCapture.ck](gateTimelineCapture.ck) |
| KDN-91.01 | [keyframeVideoEffect.ck](keyframeVideoEffect.ck) |
| GIM-32.12 | [maskRasterEffect.ck](maskRasterEffect.ck) |
| AUD-59.01 | [measureAudioLatency.ck](measureAudioLatency.ck) |
| ARD-21.01 | [monitorDryInput.ck](monitorDryInput.ck) |
| ARD-21.03 | [monitorProcessedInput.ck](monitorProcessedInput.ck) |
| ARD-21.02 | [monitorRecordedTake.ck](monitorRecordedTake.ck) |
| AUD-59.02 | [overdubAudioBuffer.ck](overdubAudioBuffer.ck) |
| ARD-16.02 | [placeCapturedMidi.ck](placeCapturedMidi.ck) |
| AUD-58.01 | [playAudioInterval.ck](playAudioInterval.ck) |
| ARD-17.01 | [punchInAudio.ck](punchInAudio.ck) |
| ARD-17.02 | [punchOutAudio.ck](punchOutAudio.ck) |
| ARD-16.01 | [recordTimelineAudio.ck](recordTimelineAudio.ck) |
| ARD-16.03 | [recordTimelineTracks.ck](recordTimelineTracks.ck) |
| GIM-32.07 | [removeRasterEffect.ck](removeRasterEffect.ck) |
| AUD-64.04 | [reorderAudioEffects.ck](reorderAudioEffects.ck) |
| GIM-32.06 | [reorderRasterEffects.ck](reorderRasterEffects.ck) |
| KDN-90.01 | [reorderVideoEffects.ck](reorderVideoEffects.ck) |
| AUD-55.01 | [resynthesizeAudio.ck](resynthesizeAudio.ck) |
| AUD-64.01 | [reuseAudioEffect.ck](reuseAudioEffect.ck) |
| AUD-57.01 | [scheduleAudioCapture.ck](scheduleAudioCapture.ck) |
| ARD-20.03 | [scheduleTimelineCapture.ck](scheduleTimelineCapture.ck) |
| ARD-18.02 | [selectAlternateTake.ck](selectAlternateTake.ck) |
| AUD-56.04 | [selectCaptureSource.ck](selectCaptureSource.ck) |
| AUD-57.03 | [setCaptureDuration.ck](setCaptureDuration.ck) |
| GIM-32.10 | [setRasterEffectOpacity.ck](setRasterEffectOpacity.ck) |
| AUD-58.04 | [soloAudioChannel.ck](soloAudioChannel.ck) |
| KDN-90.02 | [toggleVideoEffect.ck](toggleVideoEffect.ck) |
| AUD-57.02 | [triggerAudioCapture.ck](triggerAudioCapture.ck) |
| ARD-20.02 | [triggerTimelineCapture.ck](triggerTimelineCapture.ck) |
