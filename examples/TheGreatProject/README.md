# The Great Project examples

Examples are grouped by canonical capability family. Each script demonstrates one capability and lists its ID in the first comment. The index covers all 1,867 applicable capabilities in canonical registry revision 427 across 402 families.

Build the optional multimedia chugins using the [multimedia build guide](../../tools/multimedia/README.md). Run examples from the repository root with the installed chugin directory on the auto-load path. The Windows build uses the following path.

    chuck --silent --chugin-path-auto-load:build/multimedia-windows/install/chugins examples/TheGreatProject/GIM-32/maskRasterEffect.ck

Capture examples use synthetic inputs and can run without physical audio, video or MIDI devices. File examples list their arguments in the script header. Use an existing media file for each input argument and an unused path or prefix in an existing writable directory for each output argument. Separate arguments with colons and use relative paths on Windows.

    chuck --silent --chugin-path-auto-load:build/multimedia-windows/install/chugins examples/TheGreatProject/AUD-60/roundTripWav.ck:build/example.wav

Image file examples use the installed ImageMagick coders. The Windows build script reports the coder directory under ImageMagick coders. In a separate shell, set MAGICK_CODER_MODULE_PATH to that directory, set MAGICK_HOME to the MSYS2 UCRT64 directory, and include its bin directory on PATH.

## Validation

The examples were verified in batches on Windows with ChucK 1.5.5.9 and local chugins. The final model batch passed 46 headless checks and 11 GPU checks. Headless checks exercise model data, animation and BVH file exchange. The GPU checks read back synthetic render passes and validate a Cryptomatte EXR. These checks cover the sampled inputs and outputs used by the examples. They are separate from the multimedia regression suite.

BLD-41 and BLD-42 require a GPU and a ChuGL build with the render-pass and texture-readback APIs used by the scripts. Run them with ChuGL rendering enabled by omitting `--silent`.

## ARD-01

| Capability | Example |
| --- | --- |
| ARD-01.01 | [createMediaTimelineSession.ck](ARD-01/createMediaTimelineSession.ck) |
| ARD-01.04 | [copyMediaTimelineSession.ck](ARD-01/copyMediaTimelineSession.ck) |

## ARD-02

| Capability | Example |
| --- | --- |
| ARD-02.01 | [configureMediaSessionSampleRate.ck](ARD-02/configureMediaSessionSampleRate.ck) |
| ARD-02.02 | [configureMediaSessionChannels.ck](ARD-02/configureMediaSessionChannels.ck) |
| ARD-02.03 | [configureMediaSessionTempo.ck](ARD-02/configureMediaSessionTempo.ck) |

## ARD-03

| Capability | Example |
| --- | --- |
| ARD-03.01 | [snapshotMediaSession.ck](ARD-03/snapshotMediaSession.ck) |
| ARD-03.02 | [restoreMediaSessionSnapshot.ck](ARD-03/restoreMediaSessionSnapshot.ck) |

## ARD-05

| Capability | Example |
| --- | --- |
| ARD-05.01 | [registerMediaSessionAudioSource.ck](ARD-05/registerMediaSessionAudioSource.ck) |
| ARD-05.02 | [registerMediaSessionMidiSource.ck](ARD-05/registerMediaSessionMidiSource.ck) |
| ARD-05.03 | [referenceMediaSessionSource.ck](ARD-05/referenceMediaSessionSource.ck) |
| ARD-05.04 | [linkRegionsToSharedAudioSource.ck](ARD-05/linkRegionsToSharedAudioSource.ck) |

## ARD-06

| Capability | Example |
| --- | --- |
| ARD-06.01 | [inspectMediaSessionAuthor.ck](ARD-06/inspectMediaSessionAuthor.ck) |
| ARD-06.02 | [inspectMediaSessionTitle.ck](ARD-06/inspectMediaSessionTitle.ck) |
| ARD-06.03 | [inspectMediaSessionIdentifier.ck](ARD-06/inspectMediaSessionIdentifier.ck) |
| ARD-06.04 | [inspectMediaSessionDescription.ck](ARD-06/inspectMediaSessionDescription.ck) |

## ARD-07

| Capability | Example |
| --- | --- |
| ARD-07.01 | [inspectMediaAssetBackup.ck](ARD-07/inspectMediaAssetBackup.ck) |
| ARD-07.02 | [verifyConsolidatedMediaAssets.ck](ARD-07/verifyConsolidatedMediaAssets.ck) |
| ARD-07.03 | [inspectMediaAssetCompression.ck](ARD-07/inspectMediaAssetCompression.ck) |
| ARD-07.04 | [checkTransferredMediaAsset.ck](ARD-07/checkTransferredMediaAsset.ck) |

## ARD-08

| Capability | Example |
| --- | --- |
| ARD-08.01 | [addMediaAudioTrack.ck](ARD-08/addMediaAudioTrack.ck) |
| ARD-08.02 | [addMediaMidiTrack.ck](ARD-08/addMediaMidiTrack.ck) |
| ARD-08.03 | [addMediaMonoTrack.ck](ARD-08/addMediaMonoTrack.ck) |
| ARD-08.04 | [addMediaStereoTrack.ck](ARD-08/addMediaStereoTrack.ck) |
| ARD-08.05 | [addMediaMultichannelTrack.ck](ARD-08/addMediaMultichannelTrack.ck) |

## ARD-09

| Capability | Example |
| --- | --- |
| ARD-09.01 | [placeMediaAudioRegion.ck](ARD-09/placeMediaAudioRegion.ck) |
| ARD-09.02 | [placeMediaMidiRegion.ck](ARD-09/placeMediaMidiRegion.ck) |
| ARD-09.03 | [setMediaRegionDuration.ck](ARD-09/setMediaRegionDuration.ck) |
| ARD-09.04 | [positionMediaRegion.ck](ARD-09/positionMediaRegion.ck) |

## ARD-10

| Capability | Example |
| --- | --- |
| ARD-10.01 | [editAlternateMediaPlaylist.ck](ARD-10/editAlternateMediaPlaylist.ck) |
| ARD-10.02 | [copyMediaPlaylist.ck](ARD-10/copyMediaPlaylist.ck) |
| ARD-10.03 | [switchMediaPlaylists.ck](ARD-10/switchMediaPlaylists.ck) |

## ARD-11

| Capability | Example |
| --- | --- |
| ARD-11.01 | [splitMediaRegion.ck](ARD-11/splitMediaRegion.ck) |
| ARD-11.02 | [trimMediaRegion.ck](ARD-11/trimMediaRegion.ck) |
| ARD-11.03 | [concatenateMediaRegions.ck](ARD-11/concatenateMediaRegions.ck) |
| ARD-11.04 | [deleteMediaRegion.ck](ARD-11/deleteMediaRegion.ck) |
| ARD-11.05 | [insertMediaRegion.ck](ARD-11/insertMediaRegion.ck) |

## ARD-12

| Capability | Example |
| --- | --- |
| ARD-12.01 | [rippleDeleteMediaInterval.ck](ARD-12/rippleDeleteMediaInterval.ck) |

## ARD-13

| Capability | Example |
| --- | --- |
| ARD-13.01 | [overlapMediaRegions.ck](ARD-13/overlapMediaRegions.ck) |
| ARD-13.02 | [mixOverlappingMediaRegions.ck](ARD-13/mixOverlappingMediaRegions.ck) |
| ARD-13.03 | [prioritizeMediaRegion.ck](ARD-13/prioritizeMediaRegion.ck) |
| ARD-13.04 | [setMediaRegionOpacity.ck](ARD-13/setMediaRegionOpacity.ck) |

## ARD-14

| Capability | Example |
| --- | --- |
| ARD-14.01 | [setMediaRegionGain.ck](ARD-14/setMediaRegionGain.ck) |
| ARD-14.02 | [automateMediaRegionEnvelope.ck](ARD-14/automateMediaRegionEnvelope.ck) |
| ARD-14.03 | [fadeMediaRegionIn.ck](ARD-14/fadeMediaRegionIn.ck) |
| ARD-14.04 | [reverseMediaRegion.ck](ARD-14/reverseMediaRegion.ck) |
| ARD-14.05 | [changeMediaRegionTempo.ck](ARD-14/changeMediaRegionTempo.ck) |
| ARD-14.06 | [changeMediaRegionPitch.ck](ARD-14/changeMediaRegionPitch.ck) |

## ARD-15

| Capability | Example |
| --- | --- |
| ARD-15.01 | [groupMediaRegions.ck](ARD-15/groupMediaRegions.ck) |
| ARD-15.02 | [ungroupMediaRegions.ck](ARD-15/ungroupMediaRegions.ck) |

## ARD-16

| Capability | Example |
| --- | --- |
| ARD-16.01 | [recordTimelineAudio.ck](ARD-16/recordTimelineAudio.ck) |
| ARD-16.02 | [placeCapturedMidi.ck](ARD-16/placeCapturedMidi.ck) |
| ARD-16.03 | [recordTimelineTracks.ck](ARD-16/recordTimelineTracks.ck) |

## ARD-17

| Capability | Example |
| --- | --- |
| ARD-17.01 | [punchInAudio.ck](ARD-17/punchInAudio.ck) |
| ARD-17.02 | [punchOutAudio.ck](ARD-17/punchOutAudio.ck) |

## ARD-18

| Capability | Example |
| --- | --- |
| ARD-18.01 | [cycleAudioRecording.ck](ARD-18/cycleAudioRecording.ck) |
| ARD-18.02 | [selectAlternateTake.ck](ARD-18/selectAlternateTake.ck) |

## ARD-19

| Capability | Example |
| --- | --- |
| ARD-19.01 | [compAudioTakes.ck](ARD-19/compAudioTakes.ck) |

## ARD-20

| Capability | Example |
| --- | --- |
| ARD-20.01 | [gateTimelineCapture.ck](ARD-20/gateTimelineCapture.ck) |
| ARD-20.02 | [triggerTimelineCapture.ck](ARD-20/triggerTimelineCapture.ck) |
| ARD-20.03 | [scheduleTimelineCapture.ck](ARD-20/scheduleTimelineCapture.ck) |

## ARD-21

| Capability | Example |
| --- | --- |
| ARD-21.01 | [monitorDryInput.ck](ARD-21/monitorDryInput.ck) |
| ARD-21.02 | [monitorRecordedTake.ck](ARD-21/monitorRecordedTake.ck) |
| ARD-21.03 | [monitorProcessedInput.ck](ARD-21/monitorProcessedInput.ck) |

## ARD-22

| Capability | Example |
| --- | --- |
| ARD-22.01 | [captureRawMixerInput.ck](ARD-22/captureRawMixerInput.ck) |
| ARD-22.02 | [captureProcessedMixerInput.ck](ARD-22/captureProcessedMixerInput.ck) |

## ARD-23

| Capability | Example |
| --- | --- |
| ARD-23.01 | [patchSoftwareMidiPort.ck](ARD-23/patchSoftwareMidiPort.ck) |
| ARD-23.02 | [repatchMixerConnection.ck](ARD-23/repatchMixerConnection.ck) |
| ARD-23.03 | [routeHostAudioThroughMixer.ck](ARD-23/routeHostAudioThroughMixer.ck) |

## ARD-24

| Capability | Example |
| --- | --- |
| ARD-24.01 | [routeMixerAuxiliaryBus.ck](ARD-24/routeMixerAuxiliaryBus.ck) |
| ARD-24.02 | [routeMixerSubgroupBus.ck](ARD-24/routeMixerSubgroupBus.ck) |
| ARD-24.03 | [routeMixerMasterBus.ck](ARD-24/routeMixerMasterBus.ck) |
| ARD-24.04 | [routeMixerMonitorBus.ck](ARD-24/routeMixerMonitorBus.ck) |

## ARD-25

| Capability | Example |
| --- | --- |
| ARD-25.01 | [routeOneMixerSourceToOneBus.ck](ARD-25/routeOneMixerSourceToOneBus.ck) |
| ARD-25.02 | [fanOutMixerSource.ck](ARD-25/fanOutMixerSource.ck) |
| ARD-25.03 | [sumManyMixerSources.ck](ARD-25/sumManyMixerSources.ck) |
| ARD-25.04 | [routeManyMixerSourcesToManyBuses.ck](ARD-25/routeManyMixerSourcesToManyBuses.ck) |

## ARD-26

| Capability | Example |
| --- | --- |
| ARD-26.01 | [sendMixerSignalPreFader.ck](ARD-26/sendMixerSignalPreFader.ck) |
| ARD-26.02 | [sendMixerSignalPostFader.ck](ARD-26/sendMixerSignalPostFader.ck) |
| ARD-26.03 | [returnMixerAuxToMaster.ck](ARD-26/returnMixerAuxToMaster.ck) |
| ARD-26.04 | [routeParallelMixerPaths.ck](ARD-26/routeParallelMixerPaths.ck) |

## ARD-27

| Capability | Example |
| --- | --- |
| ARD-27.01 | [changeMixerGroupGain.ck](ARD-27/changeMixerGroupGain.ck) |
| ARD-27.02 | [muteMixerGroup.ck](ARD-27/muteMixerGroup.ck) |
| ARD-27.03 | [soloMixerGroup.ck](ARD-27/soloMixerGroup.ck) |
| ARD-27.04 | [armMixerGroup.ck](ARD-27/armMixerGroup.ck) |

## ARD-28

| Capability | Example |
| --- | --- |
| ARD-28.01 | [multiplyMixerFaderByVca.ck](ARD-28/multiplyMixerFaderByVca.ck) |

## ARD-29

| Capability | Example |
| --- | --- |
| ARD-29.01 | [panMonoMixerTrack.ck](ARD-29/panMonoMixerTrack.ck) |
| ARD-29.02 | [balanceStereoMixerTrack.ck](ARD-29/balanceStereoMixerTrack.ck) |
| ARD-29.03 | [positionMixerTrackInStereo.ck](ARD-29/positionMixerTrackInStereo.ck) |
| ARD-29.04 | [setMixerStereoWidth.ck](ARD-29/setMixerStereoWidth.ck) |

## ARD-30

| Capability | Example |
| --- | --- |
| ARD-30.01 | [buildIndependentMixerOutputs.ck](ARD-30/buildIndependentMixerOutputs.ck) |
| ARD-30.02 | [buildPreFaderFoldbackMix.ck](ARD-30/buildPreFaderFoldbackMix.ck) |
| ARD-30.03 | [listenToMixerAfterFader.ck](ARD-30/listenToMixerAfterFader.ck) |
| ARD-30.04 | [listenToMixerBeforeFader.ck](ARD-30/listenToMixerBeforeFader.ck) |
| ARD-30.05 | [isolateMixerTrackForListening.ck](ARD-30/isolateMixerTrackForListening.ck) |

## ARD-31

| Capability | Example |
| --- | --- |
| ARD-31.01 | [insertMixerAutomationPoints.ck](ARD-31/insertMixerAutomationPoints.ck) |
| ARD-31.02 | [removeMixerAutomationPoint.ck](ARD-31/removeMixerAutomationPoint.ck) |
| ARD-31.03 | [editMixerAutomationValue.ck](ARD-31/editMixerAutomationValue.ck) |
| ARD-31.04 | [reorderMixerAutomationPoints.ck](ARD-31/reorderMixerAutomationPoints.ck) |

## ARD-32

| Capability | Example |
| --- | --- |
| ARD-32.01 | [interpolateAutomationContinuously.ck](ARD-32/interpolateAutomationContinuously.ck) |
| ARD-32.02 | [stepAutomationValues.ck](ARD-32/stepAutomationValues.ck) |
| ARD-32.03 | [mapAutomationSessionTime.ck](ARD-32/mapAutomationSessionTime.ck) |

## ARD-33

| Capability | Example |
| --- | --- |
| ARD-33.01 | [readAutomationLane.ck](ARD-33/readAutomationLane.ck) |
| ARD-33.02 | [writeAutomationLaneKey.ck](ARD-33/writeAutomationLaneKey.ck) |
| ARD-33.03 | [replaceAutomationLaneKey.ck](ARD-33/replaceAutomationLaneKey.ck) |

## ARD-34

| Capability | Example |
| --- | --- |
| ARD-34.01 | [automateMixerGain.ck](ARD-34/automateMixerGain.ck) |
| ARD-34.02 | [automateMixerPan.ck](ARD-34/automateMixerPan.ck) |
| ARD-34.03 | [automateMixerMute.ck](ARD-34/automateMixerMute.ck) |
| ARD-34.04 | [automateMixerSend.ck](ARD-34/automateMixerSend.ck) |

## ARD-35

| Capability | Example |
| --- | --- |
| ARD-35.01 | [automateMidiController.ck](ARD-35/automateMidiController.ck) |
| ARD-35.02 | [automateMidiPitchBend.ck](ARD-35/automateMidiPitchBend.ck) |
| ARD-35.03 | [automateMidiAftertouch.ck](ARD-35/automateMidiAftertouch.ck) |
| ARD-35.04 | [automateMidiProgramChange.ck](ARD-35/automateMidiProgramChange.ck) |

## ARD-36

| Capability | Example |
| --- | --- |
| ARD-36.01 | [captureMixerScene.ck](ARD-36/captureMixerScene.ck) |
| ARD-36.02 | [recallMixerScene.ck](ARD-36/recallMixerScene.ck) |

## ARD-37

| Capability | Example |
| --- | --- |
| ARD-37.01 | [editMidiNotePitch.ck](ARD-37/editMidiNotePitch.ck) |
| ARD-37.02 | [moveMidiNoteOnset.ck](ARD-37/moveMidiNoteOnset.ck) |
| ARD-37.03 | [resizeMidiNoteDuration.ck](ARD-37/resizeMidiNoteDuration.ck) |
| ARD-37.04 | [editMidiNoteVelocity.ck](ARD-37/editMidiNoteVelocity.ck) |
| ARD-37.05 | [changeMidiNoteChannel.ck](ARD-37/changeMidiNoteChannel.ck) |

## ARD-38

| Capability | Example |
| --- | --- |
| ARD-38.01 | [insertMidiTrackEvent.ck](ARD-38/insertMidiTrackEvent.ck) |
| ARD-38.02 | [removeMidiTrackEvent.ck](ARD-38/removeMidiTrackEvent.ck) |
| ARD-38.03 | [duplicateMidiTrackEvent.ck](ARD-38/duplicateMidiTrackEvent.ck) |
| ARD-38.04 | [orderMidiTrackEvents.ck](ARD-38/orderMidiTrackEvents.ck) |
| ARD-38.05 | [editMidiTrackEvent.ck](ARD-38/editMidiTrackEvent.ck) |

## ARD-39

| Capability | Example |
| --- | --- |
| ARD-39.01 | [quantizeMidiNoteGrid.ck](ARD-39/quantizeMidiNoteGrid.ck) |
| ARD-39.02 | [quantizeMidiWithPartialStrength.ck](ARD-39/quantizeMidiWithPartialStrength.ck) |
| ARD-39.03 | [limitMidiQuantizeDistance.ck](ARD-39/limitMidiQuantizeDistance.ck) |
| ARD-39.04 | [applyMidiQuantizeSwing.ck](ARD-39/applyMidiQuantizeSwing.ck) |

## ARD-40

| Capability | Example |
| --- | --- |
| ARD-40.01 | [transposeMidiBySemitones.ck](ARD-40/transposeMidiBySemitones.ck) |
| ARD-40.02 | [transposeMidiByOctave.ck](ARD-40/transposeMidiByOctave.ck) |
| ARD-40.03 | [transposeSelectedMidiNotes.ck](ARD-40/transposeSelectedMidiNotes.ck) |

## ARD-41

| Capability | Example |
| --- | --- |
| ARD-41.01 | [joinMidiArticulationLegato.ck](ARD-41/joinMidiArticulationLegato.ck) |
| ARD-41.02 | [overlapMidiArticulation.ck](ARD-41/overlapMidiArticulation.ck) |
| ARD-41.03 | [splitMidiNoteAtTick.ck](ARD-41/splitMidiNoteAtTick.ck) |
| ARD-41.04 | [joinAdjacentMidiNotes.ck](ARD-41/joinAdjacentMidiNotes.ck) |

## ARD-42

| Capability | Example |
| --- | --- |
| ARD-42.01 | [insertMidiChord.ck](ARD-42/insertMidiChord.ck) |
| ARD-42.02 | [editMidiChordAsGroup.ck](ARD-42/editMidiChordAsGroup.ck) |
| ARD-42.03 | [buildMidiChordFromScale.ck](ARD-42/buildMidiChordFromScale.ck) |

## ARD-43

| Capability | Example |
| --- | --- |
| ARD-43.01 | [shiftMidiNoteGroup.ck](ARD-43/shiftMidiNoteGroup.ck) |
| ARD-43.02 | [resizeMidiNoteGroup.ck](ARD-43/resizeMidiNoteGroup.ck) |
| ARD-43.03 | [transposeMidiNoteGroupAtomically.ck](ARD-43/transposeMidiNoteGroupAtomically.ck) |
| ARD-43.04 | [changeMidiGroupVelocity.ck](ARD-43/changeMidiGroupVelocity.ck) |

## ARD-44

| Capability | Example |
| --- | --- |
| ARD-44.01 | [chooseMidiScaleNotes.ck](ARD-44/chooseMidiScaleNotes.ck) |
| ARD-44.02 | [convertMidiTuningFrequency.ck](ARD-44/convertMidiTuningFrequency.ck) |
| ARD-44.03 | [tuneMidiQuarterTone.ck](ARD-44/tuneMidiQuarterTone.ck) |

## ARD-45

| Capability | Example |
| --- | --- |
| ARD-45.01 | [selectMidiInstrumentProgram.ck](ARD-45/selectMidiInstrumentProgram.ck) |
| ARD-45.02 | [selectMidiInstrumentBank.ck](ARD-45/selectMidiInstrumentBank.ck) |

## ARD-46

| Capability | Example |
| --- | --- |
| ARD-46.01 | [duplicateLinkedMidiRegion.ck](ARD-46/duplicateLinkedMidiRegion.ck) |
| ARD-46.02 | [duplicateIndependentMidiRegion.ck](ARD-46/duplicateIndependentMidiRegion.ck) |
| ARD-46.03 | [isolateMidiChannelFromRegion.ck](ARD-46/isolateMidiChannelFromRegion.ck) |

## ARD-47

| Capability | Example |
| --- | --- |
| ARD-47.01 | [setMidiInitialTempo.ck](ARD-47/setMidiInitialTempo.ck) |
| ARD-47.02 | [changeMidiTempoAtTick.ck](ARD-47/changeMidiTempoAtTick.ck) |
| ARD-47.03 | [rampMidiTempoOverTicks.ck](ARD-47/rampMidiTempoOverTicks.ck) |

## ARD-48

| Capability | Example |
| --- | --- |
| ARD-48.01 | [setMidiTimeSignature.ck](ARD-48/setMidiTimeSignature.ck) |
| ARD-48.02 | [readMidiMeterChanges.ck](ARD-48/readMidiMeterChanges.ck) |
| ARD-48.03 | [resolveMidiBarLength.ck](ARD-48/resolveMidiBarLength.ck) |
| ARD-48.04 | [resolveMidiFractionalBeat.ck](ARD-48/resolveMidiFractionalBeat.ck) |

## ARD-49

| Capability | Example |
| --- | --- |
| ARD-49.01 | [mapMidiTicksToSamples.ck](ARD-49/mapMidiTicksToSamples.ck) |
| ARD-49.02 | [mapMidiTicksToSeconds.ck](ARD-49/mapMidiTicksToSeconds.ck) |
| ARD-49.03 | [mapMidiTicksToBeats.ck](ARD-49/mapMidiTicksToBeats.ck) |
| ARD-49.04 | [mapMidiTicksToBars.ck](ARD-49/mapMidiTicksToBars.ck) |
| ARD-49.05 | [mapVideoFramesToMidiTicks.ck](ARD-49/mapVideoFramesToMidiTicks.ck) |

## ARD-50

| Capability | Example |
| --- | --- |
| ARD-50.01 | [anchorMediaToAbsoluteSeconds.ck](ARD-50/anchorMediaToAbsoluteSeconds.ck) |
| ARD-50.02 | [anchorMediaToMusicalTicks.ck](ARD-50/anchorMediaToMusicalTicks.ck) |

## ARD-51

| Capability | Example |
| --- | --- |
| ARD-51.01 | [playMediaMetronomeClick.ck](ARD-51/playMediaMetronomeClick.ck) |
| ARD-51.02 | [accentMediaMetronomeDownbeat.ck](ARD-51/accentMediaMetronomeDownbeat.ck) |
| ARD-51.03 | [subdivideMediaMetronomeBeats.ck](ARD-51/subdivideMediaMetronomeBeats.ck) |
| ARD-51.04 | [configureMediaMetronome.ck](ARD-51/configureMediaMetronome.ck) |

## ARD-52

| Capability | Example |
| --- | --- |
| ARD-52.01 | [emitMediaMidiClock.ck](ARD-52/emitMediaMidiClock.ck) |
| ARD-52.02 | [decodeMediaMidiTimecode.ck](ARD-52/decodeMediaMidiTimecode.ck) |
| ARD-52.03 | [roundTripMediaLtc.ck](ARD-52/roundTripMediaLtc.ck) |
| ARD-52.04 | [encodeMediaMachineCommand.ck](ARD-52/encodeMediaMachineCommand.ck) |

## ARD-53

| Capability | Example |
| --- | --- |
| ARD-53.01 | [alignMediaSignalPaths.ck](ARD-53/alignMediaSignalPaths.ck) |
| ARD-53.02 | [compensateRecordedMediaOffset.ck](ARD-53/compensateRecordedMediaOffset.ck) |

## ARD-54

| Capability | Example |
| --- | --- |
| ARD-54.01 | [bindReusableAudioClipCue.ck](ARD-54/bindReusableAudioClipCue.ck) |
| ARD-54.02 | [bindReusableMidiClipCue.ck](ARD-54/bindReusableMidiClipCue.ck) |

## ARD-55

| Capability | Example |
| --- | --- |
| ARD-55.01 | [launchSingleMediaClip.ck](ARD-55/launchSingleMediaClip.ck) |
| ARD-55.02 | [launchSynchronizedMediaScene.ck](ARD-55/launchSynchronizedMediaScene.ck) |

## ARD-56

| Capability | Example |
| --- | --- |
| ARD-56.01 | [launchClipOnNextBeat.ck](ARD-56/launchClipOnNextBeat.ck) |
| ARD-56.02 | [launchClipOnNextBar.ck](ARD-56/launchClipOnNextBar.ck) |
| ARD-56.03 | [launchClipOnBeatSubdivision.ck](ARD-56/launchClipOnBeatSubdivision.ck) |

## ARD-57

| Capability | Example |
| --- | --- |
| ARD-57.01 | [repeatLaunchedMediaCues.ck](ARD-57/repeatLaunchedMediaCues.ck) |
| ARD-57.02 | [stopMediaClipFollow.ck](ARD-57/stopMediaClipFollow.ck) |
| ARD-57.03 | [chainMediaClipFollow.ck](ARD-57/chainMediaClipFollow.ck) |
| ARD-57.04 | [chooseWeightedMediaClipFollow.ck](ARD-57/chooseWeightedMediaClipFollow.ck) |

## ARD-58

| Capability | Example |
| --- | --- |
| ARD-58.01 | [fitMediaCueToMusicalTime.ck](ARD-58/fitMediaCueToMusicalTime.ck) |
| ARD-58.02 | [placeMediaSceneIntoLinearPlaylists.ck](ARD-58/placeMediaSceneIntoLinearPlaylists.ck) |
| ARD-58.03 | [preservePitchWhenFittingMediaCue.ck](ARD-58/preservePitchWhenFittingMediaCue.ck) |

## ARD-59

| Capability | Example |
| --- | --- |
| ARD-59.01 | [measureAudioSamplePeak.ck](ARD-59/measureAudioSamplePeak.ck) |
| ARD-59.02 | [measureAudioRmsLevel.ck](ARD-59/measureAudioRmsLevel.ck) |
| ARD-59.03 | [holdAudioMeterPeak.ck](ARD-59/holdAudioMeterPeak.ck) |
| ARD-59.04 | [readAudioVuMeter.ck](ARD-59/readAudioVuMeter.ck) |
| ARD-59.05 | [readAudioPpmMeter.ck](ARD-59/readAudioPpmMeter.ck) |
| ARD-59.06 | [measureAudioIntersamplePeak.ck](ARD-59/measureAudioIntersamplePeak.ck) |

## ARD-60

| Capability | Example |
| --- | --- |
| ARD-60.01 | [measureMomentaryAudioLoudness.ck](ARD-60/measureMomentaryAudioLoudness.ck) |
| ARD-60.02 | [measureShortTermAudioLoudness.ck](ARD-60/measureShortTermAudioLoudness.ck) |
| ARD-60.03 | [measureIntegratedAudioLoudness.ck](ARD-60/measureIntegratedAudioLoudness.ck) |
| ARD-60.04 | [measureAudioLoudnessRange.ck](ARD-60/measureAudioLoudnessRange.ck) |

## ARD-61

| Capability | Example |
| --- | --- |
| ARD-61.01 | [analyzeMediaAudioFft.ck](ARD-61/analyzeMediaAudioFft.ck) |
| ARD-61.02 | [exportMediaAudioSpectrogram.ck](ARD-61/exportMediaAudioSpectrogram.ck) |
| ARD-61.03 | [compareMediaAudioSignals.ck](ARD-61/compareMediaAudioSignals.ck) |

## ARD-62

| Capability | Example |
| --- | --- |
| ARD-62.01 | [findMediaAudioAttacks.ck](ARD-62/findMediaAudioAttacks.ck) |
| ARD-62.02 | [segmentMediaAudioRhythm.ck](ARD-62/segmentMediaAudioRhythm.ck) |

## ARD-63

| Capability | Example |
| --- | --- |
| ARD-63.01 | [normalizeMediaSamplePeak.ck](ARD-63/normalizeMediaSamplePeak.ck) |
| ARD-63.02 | [normalizeMediaIntegratedLoudness.ck](ARD-63/normalizeMediaIntegratedLoudness.ck) |
| ARD-63.03 | [normalizeMediaTruePeak.ck](ARD-63/normalizeMediaTruePeak.ck) |

## ARD-64

| Capability | Example |
| --- | --- |
| ARD-64.01 | [auditMediaAudioStatistics.ck](ARD-64/auditMediaAudioStatistics.ck) |
| ARD-64.02 | [compareMediaExportToReference.ck](ARD-64/compareMediaExportToReference.ck) |
| ARD-64.03 | [verifyMediaExportTolerances.ck](ARD-64/verifyMediaExportTolerances.ck) |

## ARD-65

| Capability | Example |
| --- | --- |
| ARD-65.01 | [bindVideoToMediaSession.ck](ARD-65/bindVideoToMediaSession.ck) |

## ARD-66

| Capability | Example |
| --- | --- |
| ARD-66.01 | [extractMediaVideoAudio.ck](ARD-66/extractMediaVideoAudio.ck) |

## ARD-67

| Capability | Example |
| --- | --- |
| ARD-67.01 | [writeVideoWithFrameAlignedAudio.ck](ARD-67/writeVideoWithFrameAlignedAudio.ck) |
| ARD-67.02 | [renderMidiAtVideoSessionTempo.ck](ARD-67/renderMidiAtVideoSessionTempo.ck) |

## ARD-68

| Capability | Example |
| --- | --- |
| ARD-68.01 | [replaceMediaVideoAudioStream.ck](ARD-68/replaceMediaVideoAudioStream.ck) |
| ARD-68.02 | [writeMediaVideoDubbingAtOffset.ck](ARD-68/writeMediaVideoDubbingAtOffset.ck) |
| ARD-68.03 | [overlayMediaVideoSoundtracks.ck](ARD-68/overlayMediaVideoSoundtracks.ck) |

## ARD-69

| Capability | Example |
| --- | --- |
| ARD-69.01 | [muxMediaTimelineFinalSoundtrack.ck](ARD-69/muxMediaTimelineFinalSoundtrack.ck) |

## ARD-70

| Capability | Example |
| --- | --- |
| ARD-70.01 | [playMediaTimelineInRealTime.ck](ARD-70/playMediaTimelineInRealTime.ck) |
| ARD-70.02 | [mixMediaTimelineOffline.ck](ARD-70/mixMediaTimelineOffline.ck) |

## ARD-71

| Capability | Example |
| --- | --- |
| ARD-71.01 | [captureMediaTrackStem.ck](ARD-71/captureMediaTrackStem.ck) |
| ARD-71.02 | [captureMediaGroupStem.ck](ARD-71/captureMediaGroupStem.ck) |
| ARD-71.03 | [captureMediaBusStem.ck](ARD-71/captureMediaBusStem.ck) |

## ARD-72

| Capability | Example |
| --- | --- |
| ARD-72.01 | [exportTimelineAudioFormat.ck](ARD-72/exportTimelineAudioFormat.ck) |
| ARD-72.02 | [resampleMediaAudioForExport.ck](ARD-72/resampleMediaAudioForExport.ck) |
| ARD-72.03 | [normalizeTimelineAudioExport.ck](ARD-72/normalizeTimelineAudioExport.ck) |
| ARD-72.04 | [ditherTimelineAudioExport.ck](ARD-72/ditherTimelineAudioExport.ck) |

## ARD-73

| Capability | Example |
| --- | --- |
| ARD-73.01 | [exportTimelineTimeRange.ck](ARD-73/exportTimelineTimeRange.ck) |
| ARD-73.02 | [exportTimelineRegion.ck](ARD-73/exportTimelineRegion.ck) |

## ARD-74

| Capability | Example |
| --- | --- |
| ARD-74.01 | [importTimelineAudioAndMidi.ck](ARD-74/importTimelineAudioAndMidi.ck) |

## ARD-76

| Capability | Example |
| --- | --- |
| ARD-76.01 | [editMediaSessionProgrammatically.ck](ARD-76/editMediaSessionProgrammatically.ck) |
| ARD-76.02 | [notifyScheduledMediaSessionEdit.ck](ARD-76/notifyScheduledMediaSessionEdit.ck) |
| ARD-76.03 | [applyAtomicMediaSessionBatch.ck](ARD-76/applyAtomicMediaSessionBatch.ck) |
| ARD-76.04 | [dispatchLocalMediaSessionOscEdit.ck](ARD-76/dispatchLocalMediaSessionOscEdit.ck) |

## AUD-01

| Capability | Example |
| --- | --- |
| AUD-01.01 | [createAudioWaveProject.ck](AUD-01/createAudioWaveProject.ck) |
| AUD-01.04 | [duplicateAudioWaveProject.ck](AUD-01/duplicateAudioWaveProject.ck) |

## AUD-02

| Capability | Example |
| --- | --- |
| AUD-02.01 | [addMonoWaveTrack.ck](AUD-02/addMonoWaveTrack.ck) |
| AUD-02.02 | [addStereoWaveTrack.ck](AUD-02/addStereoWaveTrack.ck) |
| AUD-02.03 | [addMultipleWaveTracks.ck](AUD-02/addMultipleWaveTracks.ck) |
| AUD-02.04 | [reorderWaveTracks.ck](AUD-02/reorderWaveTracks.ck) |
| AUD-02.05 | [groupWaveTracks.ck](AUD-02/groupWaveTracks.ck) |

## AUD-03

| Capability | Example |
| --- | --- |
| AUD-03.01 | [copyIndependentWaveClip.ck](AUD-03/copyIndependentWaveClip.ck) |
| AUD-03.02 | [positionWaveClip.ck](AUD-03/positionWaveClip.ck) |
| AUD-03.03 | [measureWaveClipDuration.ck](AUD-03/measureWaveClipDuration.ck) |
| AUD-03.04 | [nameWaveClip.ck](AUD-03/nameWaveClip.ck) |

## AUD-04

| Capability | Example |
| --- | --- |
| AUD-04.01 | [accessWaveSample.ck](AUD-04/accessWaveSample.ck) |
| AUD-04.02 | [readWaveSampleRange.ck](AUD-04/readWaveSampleRange.ck) |
| AUD-04.03 | [writeWaveSample.ck](AUD-04/writeWaveSample.ck) |
| AUD-04.04 | [replaceWaveSamples.ck](AUD-04/replaceWaveSamples.ck) |
| AUD-04.05 | [interpolateWaveSample.ck](AUD-04/interpolateWaveSample.ck) |

## AUD-05

| Capability | Example |
| --- | --- |
| AUD-05.01 | [separateWaveChannel.ck](AUD-05/separateWaveChannel.ck) |
| AUD-05.02 | [mergeWaveChannels.ck](AUD-05/mergeWaveChannels.ck) |
| AUD-05.03 | [reverseWaveChannelOrder.ck](AUD-05/reverseWaveChannelOrder.ck) |
| AUD-05.04 | [convertWaveMonoToStereo.ck](AUD-05/convertWaveMonoToStereo.ck) |
| AUD-05.05 | [convertWaveStereoToMono.ck](AUD-05/convertWaveStereoToMono.ck) |

## AUD-06

| Capability | Example |
| --- | --- |
| AUD-06.01 | [selectWaveTimeInterval.ck](AUD-06/selectWaveTimeInterval.ck) |
| AUD-06.02 | [selectWaveFrequencyBins.ck](AUD-06/selectWaveFrequencyBins.ck) |
| AUD-06.03 | [selectWaveTrackGroup.ck](AUD-06/selectWaveTrackGroup.ck) |
| AUD-06.04 | [selectWaveClipsByInterval.ck](AUD-06/selectWaveClipsByInterval.ck) |

## AUD-07

| Capability | Example |
| --- | --- |
| AUD-07.01 | [cutWaveSamples.ck](AUD-07/cutWaveSamples.ck) |
| AUD-07.02 | [copyWaveSampleInterval.ck](AUD-07/copyWaveSampleInterval.ck) |
| AUD-07.03 | [insertWaveSamples.ck](AUD-07/insertWaveSamples.ck) |
| AUD-07.04 | [deleteWaveSamples.ck](AUD-07/deleteWaveSamples.ck) |
| AUD-07.05 | [duplicateWaveSamples.ck](AUD-07/duplicateWaveSamples.ck) |

## AUD-08

| Capability | Example |
| --- | --- |
| AUD-08.01 | [splitWaveClip.ck](AUD-08/splitWaveClip.ck) |
| AUD-08.02 | [joinWaveClips.ck](AUD-08/joinWaveClips.ck) |
| AUD-08.03 | [extractIndependentWaveInterval.ck](AUD-08/extractIndependentWaveInterval.ck) |
| AUD-08.04 | [appendWaveSamplesAsContinuation.ck](AUD-08/appendWaveSamplesAsContinuation.ck) |

## AUD-09

| Capability | Example |
| --- | --- |
| AUD-09.01 | [insertWaveSilence.ck](AUD-09/insertWaveSilence.ck) |
| AUD-09.02 | [replaceWaveWithSilence.ck](AUD-09/replaceWaveWithSilence.ck) |
| AUD-09.03 | [removeWaveSilence.ck](AUD-09/removeWaveSilence.ck) |
| AUD-09.04 | [shortenWaveSilence.ck](AUD-09/shortenWaveSilence.ck) |

## AUD-10

| Capability | Example |
| --- | --- |
| AUD-10.01 | [moveWaveClipInTime.ck](AUD-10/moveWaveClipInTime.ck) |
| AUD-10.02 | [alignWaveClipsRelatively.ck](AUD-10/alignWaveClipsRelatively.ck) |
| AUD-10.03 | [distributeWaveClipsWithGap.ck](AUD-10/distributeWaveClipsWithGap.ck) |

## AUD-11

| Capability | Example |
| --- | --- |
| AUD-11.01 | [sumWaveTracks.ck](AUD-11/sumWaveTracks.ck) |
| AUD-11.02 | [mixWaveProjectToMono.ck](AUD-11/mixWaveProjectToMono.ck) |
| AUD-11.03 | [mixWaveProjectToStereo.ck](AUD-11/mixWaveProjectToStereo.ck) |
| AUD-11.04 | [renderWaveMixToBuffer.ck](AUD-11/renderWaveMixToBuffer.ck) |

## AUD-12

| Capability | Example |
| --- | --- |
| AUD-12.01 | [applyWaveAmplitudeEnvelope.ck](AUD-12/applyWaveAmplitudeEnvelope.ck) |
| AUD-12.02 | [addWaveEnvelopeControlPoints.ck](AUD-12/addWaveEnvelopeControlPoints.ck) |
| AUD-12.03 | [interpolateWaveEnvelope.ck](AUD-12/interpolateWaveEnvelope.ck) |
| AUD-12.04 | [automateWaveGainFromCurve.ck](AUD-12/automateWaveGainFromCurve.ck) |

## AUD-13

| Capability | Example |
| --- | --- |
| AUD-13.01 | [generateWaveSine.ck](AUD-13/generateWaveSine.ck) |
| AUD-13.02 | [generateWaveTriangle.ck](AUD-13/generateWaveTriangle.ck) |
| AUD-13.03 | [generateWaveSquare.ck](AUD-13/generateWaveSquare.ck) |
| AUD-13.04 | [generateWaveSawtooth.ck](AUD-13/generateWaveSawtooth.ck) |

## AUD-14

| Capability | Example |
| --- | --- |
| AUD-14.01 | [generateWaveWhiteNoise.ck](AUD-14/generateWaveWhiteNoise.ck) |
| AUD-14.02 | [generateWavePinkNoise.ck](AUD-14/generateWavePinkNoise.ck) |
| AUD-14.03 | [generateWaveBrownNoise.ck](AUD-14/generateWaveBrownNoise.ck) |

## AUD-15

| Capability | Example |
| --- | --- |
| AUD-15.01 | [sweepWaveFrequency.ck](AUD-15/sweepWaveFrequency.ck) |
| AUD-15.02 | [sweepWaveAmplitude.ck](AUD-15/sweepWaveAmplitude.ck) |
| AUD-15.03 | [generateLinearWaveSweep.ck](AUD-15/generateLinearWaveSweep.ck) |
| AUD-15.04 | [generateLogWaveSweep.ck](AUD-15/generateLogWaveSweep.ck) |

## AUD-16

| Capability | Example |
| --- | --- |
| AUD-16.01 | [synthesizeWaveDtmf.ck](AUD-16/synthesizeWaveDtmf.ck) |
| AUD-16.02 | [generateWaveSilence.ck](AUD-16/generateWaveSilence.ck) |
| AUD-16.03 | [renderWaveRhythmPattern.ck](AUD-16/renderWaveRhythmPattern.ck) |
| AUD-16.04 | [renderWaveClickTrack.ck](AUD-16/renderWaveClickTrack.ck) |

## AUD-17

| Capability | Example |
| --- | --- |
| AUD-17.01 | [synthesizeWavePluckedString.ck](AUD-17/synthesizeWavePluckedString.ck) |
| AUD-17.02 | [synthesizeWaveDrum.ck](AUD-17/synthesizeWaveDrum.ck) |
| AUD-17.03 | [sequenceWavePercussionSample.ck](AUD-17/sequenceWavePercussionSample.ck) |
| AUD-17.04 | [implementCustomWaveGenerator.ck](AUD-17/implementCustomWaveGenerator.ck) |

## AUD-18

| Capability | Example |
| --- | --- |
| AUD-18.01 | [applyLinearWaveGain.ck](AUD-18/applyLinearWaveGain.ck) |
| AUD-18.02 | [applyWaveGainInDecibels.ck](AUD-18/applyWaveGainInDecibels.ck) |
| AUD-18.03 | [invertWavePolarity.ck](AUD-18/invertWavePolarity.ck) |

## AUD-19

| Capability | Example |
| --- | --- |
| AUD-19.01 | [normalizeWavePeak.ck](AUD-19/normalizeWavePeak.ck) |
| AUD-19.02 | [removeWaveDcOffset.ck](AUD-19/removeWaveDcOffset.ck) |
| AUD-19.03 | [normalizeWaveChannelsIndependently.ck](AUD-19/normalizeWaveChannelsIndependently.ck) |

## AUD-20

| Capability | Example |
| --- | --- |
| AUD-20.01 | [measureWaveIntegratedLoudness.ck](AUD-20/measureWaveIntegratedLoudness.ck) |
| AUD-20.02 | [measureWaveRms.ck](AUD-20/measureWaveRms.ck) |
| AUD-20.03 | [normalizeWavePerceivedLoudness.ck](AUD-20/normalizeWavePerceivedLoudness.ck) |

## AUD-21

| Capability | Example |
| --- | --- |
| AUD-21.01 | [setWaveCompressorThreshold.ck](AUD-21/setWaveCompressorThreshold.ck) |
| AUD-21.02 | [setWaveCompressorRatio.ck](AUD-21/setWaveCompressorRatio.ck) |
| AUD-21.03 | [setWaveCompressorAttack.ck](AUD-21/setWaveCompressorAttack.ck) |
| AUD-21.04 | [setWaveCompressorRelease.ck](AUD-21/setWaveCompressorRelease.ck) |
| AUD-21.05 | [softenWaveCompressorKnee.ck](AUD-21/softenWaveCompressorKnee.ck) |
| AUD-21.06 | [addWaveCompressorMakeupGain.ck](AUD-21/addWaveCompressorMakeupGain.ck) |

## AUD-22

| Capability | Example |
| --- | --- |
| AUD-22.01 | [limitWavePeaks.ck](AUD-22/limitWavePeaks.ck) |
| AUD-22.02 | [setWaveLimiterCeiling.ck](AUD-22/setWaveLimiterCeiling.ck) |
| AUD-22.03 | [setWaveLimiterRelease.ck](AUD-22/setWaveLimiterRelease.ck) |

## AUD-23

| Capability | Example |
| --- | --- |
| AUD-23.01 | [gateWaveNoise.ck](AUD-23/gateWaveNoise.ck) |
| AUD-23.02 | [duckWaveUnderSidechain.ck](AUD-23/duckWaveUnderSidechain.ck) |
| AUD-23.03 | [chooseWaveDuckingControl.ck](AUD-23/chooseWaveDuckingControl.ck) |

## AUD-24

| Capability | Example |
| --- | --- |
| AUD-24.01 | [lowPassWave.ck](AUD-24/lowPassWave.ck) |
| AUD-24.02 | [highPassWave.ck](AUD-24/highPassWave.ck) |
| AUD-24.03 | [bandPassWave.ck](AUD-24/bandPassWave.ck) |
| AUD-24.04 | [bandStopWave.ck](AUD-24/bandStopWave.ck) |

## AUD-25

| Capability | Example |
| --- | --- |
| AUD-25.01 | [filterWaveButterworth.ck](AUD-25/filterWaveButterworth.ck) |
| AUD-25.02 | [filterWaveChebyshevOne.ck](AUD-25/filterWaveChebyshevOne.ck) |
| AUD-25.03 | [filterWaveChebyshevTwo.ck](AUD-25/filterWaveChebyshevTwo.ck) |
| AUD-25.04 | [chooseWaveFilterOrder.ck](AUD-25/chooseWaveFilterOrder.ck) |

## AUD-26

| Capability | Example |
| --- | --- |
| AUD-26.01 | [chooseWaveEqBands.ck](AUD-26/chooseWaveEqBands.ck) |
| AUD-26.02 | [setWaveGraphicEqGain.ck](AUD-26/setWaveGraphicEqGain.ck) |
| AUD-26.03 | [interpolateWaveGraphicEqCurve.ck](AUD-26/interpolateWaveGraphicEqCurve.ck) |

## AUD-27

| Capability | Example |
| --- | --- |
| AUD-27.01 | [tuneWaveParametricCenter.ck](AUD-27/tuneWaveParametricCenter.ck) |
| AUD-27.02 | [cutWaveParametricGain.ck](AUD-27/cutWaveParametricGain.ck) |
| AUD-27.03 | [narrowWaveParametricQ.ck](AUD-27/narrowWaveParametricQ.ck) |
| AUD-27.04 | [applyWaveShelvingEq.ck](AUD-27/applyWaveShelvingEq.ck) |

## AUD-28

| Capability | Example |
| --- | --- |
| AUD-28.01 | [applyArbitraryWaveResponse.ck](AUD-28/applyArbitraryWaveResponse.ck) |
| AUD-28.02 | [importWaveFrequencyResponse.ck](AUD-28/importWaveFrequencyResponse.ck) |
| AUD-28.03 | [reuseWaveFrequencyResponse.ck](AUD-28/reuseWaveFrequencyResponse.ck) |

## AUD-29

| Capability | Example |
| --- | --- |
| AUD-29.01 | [learnWaveNoiseProfile.ck](AUD-29/learnWaveNoiseProfile.ck) |
| AUD-29.02 | [reduceWaveProfiledNoise.ck](AUD-29/reduceWaveProfiledNoise.ck) |
| AUD-29.03 | [setWaveNoiseSensitivity.ck](AUD-29/setWaveNoiseSensitivity.ck) |
| AUD-29.04 | [smoothWaveNoiseReduction.ck](AUD-29/smoothWaveNoiseReduction.ck) |

## AUD-30

| Capability | Example |
| --- | --- |
| AUD-30.01 | [removeWaveClick.ck](AUD-30/removeWaveClick.ck) |
| AUD-30.02 | [removeWaveCrackle.ck](AUD-30/removeWaveCrackle.ck) |
| AUD-30.03 | [repairWaveDiscontinuity.ck](AUD-30/repairWaveDiscontinuity.ck) |

## AUD-31

| Capability | Example |
| --- | --- |
| AUD-31.01 | [reconstructMissingWaveSamples.ck](AUD-31/reconstructMissingWaveSamples.ck) |

## AUD-33

| Capability | Example |
| --- | --- |
| AUD-33.01 | [removeWaveMainsHum.ck](AUD-33/removeWaveMainsHum.ck) |
| AUD-33.02 | [notchWaveFrequency.ck](AUD-33/notchWaveFrequency.ck) |
| AUD-33.03 | [suppressUnwantedWaveHarmonics.ck](AUD-33/suppressUnwantedWaveHarmonics.ck) |

## AUD-34

| Capability | Example |
| --- | --- |
| AUD-34.01 | [attenuateWaveSibilance.ck](AUD-34/attenuateWaveSibilance.ck) |

## AUD-35

| Capability | Example |
| --- | --- |
| AUD-35.01 | [transposeWaveAtFixedDuration.ck](AUD-35/transposeWaveAtFixedDuration.ck) |

## AUD-36

| Capability | Example |
| --- | --- |
| AUD-36.01 | [stretchWaveAtFixedPitch.ck](AUD-36/stretchWaveAtFixedPitch.ck) |

## AUD-37

| Capability | Example |
| --- | --- |
| AUD-37.01 | [changeWaveSpeedAndPitch.ck](AUD-37/changeWaveSpeedAndPitch.ck) |

## AUD-38

| Capability | Example |
| --- | --- |
| AUD-38.01 | [rampWaveTempo.ck](AUD-38/rampWaveTempo.ck) |
| AUD-38.02 | [rampWavePitch.ck](AUD-38/rampWavePitch.ck) |

## AUD-39

| Capability | Example |
| --- | --- |
| AUD-39.01 | [reverseWaveFrames.ck](AUD-39/reverseWaveFrames.ck) |
| AUD-39.02 | [repeatWaveBuffer.ck](AUD-39/repeatWaveBuffer.ck) |
| AUD-39.03 | [resampleWaveBuffer.ck](AUD-39/resampleWaveBuffer.ck) |
| AUD-39.04 | [convertWaveSampleRate.ck](AUD-39/convertWaveSampleRate.ck) |

## AUD-40

| Capability | Example |
| --- | --- |
| AUD-40.01 | [fadeWaveIn.ck](AUD-40/fadeWaveIn.ck) |
| AUD-40.02 | [fadeWaveOut.ck](AUD-40/fadeWaveOut.ck) |
| AUD-40.03 | [shapeWaveFadeCurve.ck](AUD-40/shapeWaveFadeCurve.ck) |

## AUD-41

| Capability | Example |
| --- | --- |
| AUD-41.01 | [overlapWaveClips.ck](AUD-41/overlapWaveClips.ck) |
| AUD-41.02 | [overlapWaveTracks.ck](AUD-41/overlapWaveTracks.ck) |
| AUD-41.03 | [useComplementaryWaveCrossfadeGains.ck](AUD-41/useComplementaryWaveCrossfadeGains.ck) |

## AUD-42

| Capability | Example |
| --- | --- |
| AUD-42.01 | [echoWaveImpulse.ck](AUD-42/echoWaveImpulse.ck) |
| AUD-42.02 | [applyMultipleWaveDelayTaps.ck](AUD-42/applyMultipleWaveDelayTaps.ck) |
| AUD-42.03 | [feedBackWaveDelay.ck](AUD-42/feedBackWaveDelay.ck) |
| AUD-42.04 | [repeatWaveImpulseRhythmically.ck](AUD-42/repeatWaveImpulseRhythmically.ck) |

## AUD-43

| Capability | Example |
| --- | --- |
| AUD-43.01 | [renderWaveReverb.ck](AUD-43/renderWaveReverb.ck) |
| AUD-43.02 | [setWaveReverbPreDelay.ck](AUD-43/setWaveReverbPreDelay.ck) |
| AUD-43.03 | [setWaveReverbDecay.ck](AUD-43/setWaveReverbDecay.ck) |
| AUD-43.04 | [dampWaveReverb.ck](AUD-43/dampWaveReverb.ck) |
| AUD-43.05 | [mixDryAndWetWaveReverb.ck](AUD-43/mixDryAndWetWaveReverb.ck) |

## AUD-44

| Capability | Example |
| --- | --- |
| AUD-44.01 | [clipWavePeaks.ck](AUD-44/clipWavePeaks.ck) |
| AUD-44.02 | [saturateWaveSoftly.ck](AUD-44/saturateWaveSoftly.ck) |
| AUD-44.03 | [shapeWaveWithCubicCurve.ck](AUD-44/shapeWaveWithCubicCurve.ck) |
| AUD-44.04 | [generateWaveHarmonics.ck](AUD-44/generateWaveHarmonics.ck) |

## AUD-45

| Capability | Example |
| --- | --- |
| AUD-45.01 | [applyWavePhaser.ck](AUD-45/applyWavePhaser.ck) |
| AUD-45.02 | [applyWaveWah.ck](AUD-45/applyWaveWah.ck) |
| AUD-45.03 | [renderWaveVocoder.ck](AUD-45/renderWaveVocoder.ck) |
| AUD-45.04 | [applyWaveTremolo.ck](AUD-45/applyWaveTremolo.ck) |

## AUD-46

| Capability | Example |
| --- | --- |
| AUD-46.01 | [measureWaveMinimum.ck](AUD-46/measureWaveMinimum.ck) |
| AUD-46.02 | [measureWaveMaximum.ck](AUD-46/measureWaveMaximum.ck) |
| AUD-46.03 | [measureWaveAbsolutePeak.ck](AUD-46/measureWaveAbsolutePeak.ck) |
| AUD-46.04 | [measureWaveMean.ck](AUD-46/measureWaveMean.ck) |
| AUD-46.05 | [measureWaveIntervalRms.ck](AUD-46/measureWaveIntervalRms.ck) |
| AUD-46.06 | [measureWaveDcOffset.ck](AUD-46/measureWaveDcOffset.ck) |

## AUD-47

| Capability | Example |
| --- | --- |
| AUD-47.01 | [findWaveFrequencyWithFft.ck](AUD-47/findWaveFrequencyWithFft.ck) |
| AUD-47.02 | [measureWaveSpectrumAmplitude.ck](AUD-47/measureWaveSpectrumAmplitude.ck) |
| AUD-47.03 | [measureWaveSpectrumPower.ck](AUD-47/measureWaveSpectrumPower.ck) |
| AUD-47.04 | [measureWaveAutocorrelation.ck](AUD-47/measureWaveAutocorrelation.ck) |
| AUD-47.05 | [computeWaveRealCepstrum.ck](AUD-47/computeWaveRealCepstrum.ck) |

## AUD-48

| Capability | Example |
| --- | --- |
| AUD-48.01 | [detectWaveAttacks.ck](AUD-48/detectWaveAttacks.ck) |
| AUD-48.02 | [estimateWaveBeatGrid.ck](AUD-48/estimateWaveBeatGrid.ck) |
| AUD-48.03 | [listWaveRhythmEvents.ck](AUD-48/listWaveRhythmEvents.ck) |

## AUD-49

| Capability | Example |
| --- | --- |
| AUD-49.01 | [segmentWaveByActivity.ck](AUD-49/segmentWaveByActivity.ck) |
| AUD-49.02 | [findWaveSilentRegions.ck](AUD-49/findWaveSilentRegions.ck) |
| AUD-49.03 | [findWaveActiveRegions.ck](AUD-49/findWaveActiveRegions.ck) |

## AUD-50

| Capability | Example |
| --- | --- |
| AUD-50.02 | [measureWaveVoiceToNoiseContrast.ck](AUD-50/measureWaveVoiceToNoiseContrast.ck) |

## AUD-51

| Capability | Example |
| --- | --- |
| AUD-51.01 | [exportWaveSamplesTsv.ck](AUD-51/exportWaveSamplesTsv.ck) |
| AUD-51.02 | [exportWaveMarkersTsv.ck](AUD-51/exportWaveMarkersTsv.ck) |
| AUD-51.03 | [exportWaveIntervalsTsv.ck](AUD-51/exportWaveIntervalsTsv.ck) |
| AUD-51.04 | [exportWaveNumericResultsTsv.ck](AUD-51/exportWaveNumericResultsTsv.ck) |

## AUD-52

| Capability | Example |
| --- | --- |
| AUD-52.01 | [mapWaveTimeAndFrequency.ck](AUD-52/mapWaveTimeAndFrequency.ck) |
| AUD-52.02 | [compareWaveSpectralWindows.ck](AUD-52/compareWaveSpectralWindows.ck) |
| AUD-52.03 | [mapWaveSpectrumOnLinearAxis.ck](AUD-52/mapWaveSpectrumOnLinearAxis.ck) |
| AUD-52.04 | [mapWaveSpectrumOnLogAxis.ck](AUD-52/mapWaveSpectrumOnLogAxis.ck) |

## AUD-53

| Capability | Example |
| --- | --- |
| AUD-53.01 | [editWaveTimeFrequencyRectangle.ck](AUD-53/editWaveTimeFrequencyRectangle.ck) |

## AUD-54

| Capability | Example |
| --- | --- |
| AUD-54.01 | [deleteWaveSpectralRegion.ck](AUD-54/deleteWaveSpectralRegion.ck) |
| AUD-54.02 | [attenuateWaveSpectralRegion.ck](AUD-54/attenuateWaveSpectralRegion.ck) |
| AUD-54.03 | [amplifyWaveSpectralRegion.ck](AUD-54/amplifyWaveSpectralRegion.ck) |
| AUD-54.04 | [filterWaveSpectralRegions.ck](AUD-54/filterWaveSpectralRegions.ck) |

## AUD-55

| Capability | Example |
| --- | --- |
| AUD-55.01 | [resynthesizeAudio.ck](AUD-55/resynthesizeAudio.ck) |
| AUD-55.02 | [chooseWaveResynthesisWindow.ck](AUD-55/chooseWaveResynthesisWindow.ck) |
| AUD-55.03 | [changeSpectralOverlap.ck](AUD-55/changeSpectralOverlap.ck) |

## AUD-56

| Capability | Example |
| --- | --- |
| AUD-56.01 | [captureMono.ck](AUD-56/captureMono.ck) |
| AUD-56.02 | [captureStereo.ck](AUD-56/captureStereo.ck) |
| AUD-56.03 | [captureMultichannel.ck](AUD-56/captureMultichannel.ck) |
| AUD-56.04 | [selectCaptureSource.ck](AUD-56/selectCaptureSource.ck) |

## AUD-57

| Capability | Example |
| --- | --- |
| AUD-57.01 | [scheduleAudioCapture.ck](AUD-57/scheduleAudioCapture.ck) |
| AUD-57.02 | [triggerAudioCapture.ck](AUD-57/triggerAudioCapture.ck) |
| AUD-57.03 | [setCaptureDuration.ck](AUD-57/setCaptureDuration.ck) |

## AUD-58

| Capability | Example |
| --- | --- |
| AUD-58.01 | [playAudioInterval.ck](AUD-58/playAudioInterval.ck) |
| AUD-58.02 | [loopWavePlayback.ck](AUD-58/loopWavePlayback.ck) |
| AUD-58.03 | [setWavePlaybackSpeed.ck](AUD-58/setWavePlaybackSpeed.ck) |
| AUD-58.04 | [soloAudioChannel.ck](AUD-58/soloAudioChannel.ck) |

## AUD-59

| Capability | Example |
| --- | --- |
| AUD-59.01 | [measureAudioLatency.ck](AUD-59/measureAudioLatency.ck) |
| AUD-59.02 | [overdubAudioBuffer.ck](AUD-59/overdubAudioBuffer.ck) |
| AUD-59.03 | [alignAudioOverdub.ck](AUD-59/alignAudioOverdub.ck) |

## AUD-60

| Capability | Example |
| --- | --- |
| AUD-60.01 | [roundTripWav.ck](AUD-60/roundTripWav.ck) |
| AUD-60.02 | [roundTripAiff.ck](AUD-60/roundTripAiff.ck) |
| AUD-60.03 | [roundTripAu.ck](AUD-60/roundTripAu.ck) |

## AUD-61

| Capability | Example |
| --- | --- |
| AUD-61.01 | [roundTripFlac.ck](AUD-61/roundTripFlac.ck) |
| AUD-61.02 | [roundTripMp3.ck](AUD-61/roundTripMp3.ck) |
| AUD-61.03 | [roundTripVorbis.ck](AUD-61/roundTripVorbis.ck) |
| AUD-61.04 | [roundTripOpus.ck](AUD-61/roundTripOpus.ck) |
| AUD-61.05 | [transcodeAdtsAac.ck](AUD-61/transcodeAdtsAac.ck) |
| AUD-61.06 | [transcodeM4a.ck](AUD-61/transcodeM4a.ck) |
| AUD-61.07 | [transcodeWma.ck](AUD-61/transcodeWma.ck) |

## AUD-62

| Capability | Example |
| --- | --- |
| AUD-62.01 | [tagWavTitle.ck](AUD-62/tagWavTitle.ck) |
| AUD-62.02 | [tagWavArtist.ck](AUD-62/tagWavArtist.ck) |
| AUD-62.03 | [tagWavAlbum.ck](AUD-62/tagWavAlbum.ck) |
| AUD-62.04 | [tagWavDate.ck](AUD-62/tagWavDate.ck) |
| AUD-62.05 | [tagWavGenre.ck](AUD-62/tagWavGenre.ck) |
| AUD-62.06 | [tagWavComment.ck](AUD-62/tagWavComment.ck) |
| AUD-62.07 | [writeWavCueFrames.ck](AUD-62/writeWavCueFrames.ck) |

## AUD-63

| Capability | Example |
| --- | --- |
| AUD-63.01 | [export24BitPcm.ck](AUD-63/export24BitPcm.ck) |
| AUD-63.02 | [exportWaveAtSelectedSampleRate.ck](AUD-63/exportWaveAtSelectedSampleRate.ck) |
| AUD-63.03 | [ditherPcmExport.ck](AUD-63/ditherPcmExport.ck) |
| AUD-63.04 | [exportAudioRanges.ck](AUD-63/exportAudioRanges.ck) |
| AUD-63.05 | [exportAudioSelection.ck](AUD-63/exportAudioSelection.ck) |

## AUD-64

| Capability | Example |
| --- | --- |
| AUD-64.01 | [reuseAudioEffect.ck](AUD-64/reuseAudioEffect.ck) |
| AUD-64.02 | [chainAudioEffects.ck](AUD-64/chainAudioEffects.ck) |
| AUD-64.03 | [bypassAudioEffect.ck](AUD-64/bypassAudioEffect.ck) |
| AUD-64.04 | [reorderAudioEffects.ck](AUD-64/reorderAudioEffects.ck) |

## AUD-67

| Capability | Example |
| --- | --- |
| AUD-67.03 | [recoverWaveFromBackup.ck](AUD-67/recoverWaveFromBackup.ck) |

## BLD-01

| Capability | Example |
| --- | --- |
| BLD-01.01 | [createModelScene.ck](BLD-01/createModelScene.ck) |
| BLD-01.02 | [removeModelScene.ck](BLD-01/removeModelScene.ck) |
| BLD-01.03 | [createMultipleModelScenes.ck](BLD-01/createMultipleModelScenes.ck) |
| BLD-01.04 | [duplicateModelScene.ck](BLD-01/duplicateModelScene.ck) |
| BLD-01.05 | [setModelSceneEnvironment.ck](BLD-01/setModelSceneEnvironment.ck) |
| BLD-01.06 | [chooseModelSceneUnitScale.ck](BLD-01/chooseModelSceneUnitScale.ck) |

## BLD-02

| Capability | Example |
| --- | --- |
| BLD-02.01 | [createModelMeshObject.ck](BLD-02/createModelMeshObject.ck) |
| BLD-02.02 | [removeModelMeshObject.ck](BLD-02/removeModelMeshObject.ck) |
| BLD-02.03 | [cloneModelMeshIndependently.ck](BLD-02/cloneModelMeshIndependently.ck) |
| BLD-02.04 | [shareModelInstanceGeometry.ck](BLD-02/shareModelInstanceGeometry.ck) |
| BLD-02.05 | [convertChuGLGeometryToModel.ck](BLD-02/convertChuGLGeometryToModel.ck) |

## BLD-03

| Capability | Example |
| --- | --- |
| BLD-03.01 | [createModelObjectCollection.ck](BLD-03/createModelObjectCollection.ck) |
| BLD-03.02 | [addModelObjectToCollection.ck](BLD-03/addModelObjectToCollection.ck) |
| BLD-03.03 | [nestModelObjectCollections.ck](BLD-03/nestModelObjectCollections.ck) |
| BLD-03.04 | [instantiateModelCollection.ck](BLD-03/instantiateModelCollection.ck) |
| BLD-03.05 | [shareModelCollectionAcrossParents.ck](BLD-03/shareModelCollectionAcrossParents.ck) |

## BLD-04

| Capability | Example |
| --- | --- |
| BLD-04.01 | [readModelLocalCoordinates.ck](BLD-04/readModelLocalCoordinates.ck) |
| BLD-04.02 | [readModelWorldCoordinates.ck](BLD-04/readModelWorldCoordinates.ck) |
| BLD-04.03 | [translateModelObject.ck](BLD-04/translateModelObject.ck) |
| BLD-04.04 | [rotateModelObjectWithEulerAngles.ck](BLD-04/rotateModelObjectWithEulerAngles.ck) |
| BLD-04.05 | [rotateModelObjectWithQuaternion.ck](BLD-04/rotateModelObjectWithQuaternion.ck) |
| BLD-04.06 | [scaleModelObjectByAxis.ck](BLD-04/scaleModelObjectByAxis.ck) |
| BLD-04.07 | [exportModelWorldTransformMatrix.ck](BLD-04/exportModelWorldTransformMatrix.ck) |
| BLD-04.08 | [composeModelParentChildTransforms.ck](BLD-04/composeModelParentChildTransforms.ck) |
| BLD-04.09 | [pivotModelObjectAroundAnchor.ck](BLD-04/pivotModelObjectAroundAnchor.ck) |

## BLD-05

| Capability | Example |
| --- | --- |
| BLD-05.01 | [assignModelObjectParent.ck](BLD-05/assignModelObjectParent.ck) |
| BLD-05.02 | [detachModelObjectParent.ck](BLD-05/detachModelObjectParent.ck) |
| BLD-05.03 | [inheritModelParentTransform.ck](BLD-05/inheritModelParentTransform.ck) |
| BLD-05.04 | [reparentModelWithoutMovingIt.ck](BLD-05/reparentModelWithoutMovingIt.ck) |
| BLD-05.05 | [attachModelObjectToBone.ck](BLD-05/attachModelObjectToBone.ck) |
| BLD-05.06 | [attachModelObjectToVertex.ck](BLD-05/attachModelObjectToVertex.ck) |

## BLD-06

| Capability | Example |
| --- | --- |
| BLD-06.01 | [instantiateModelViewLayer.ck](BLD-06/instantiateModelViewLayer.ck) |
| BLD-06.02 | [excludeModelObjectFromView.ck](BLD-06/excludeModelObjectFromView.ck) |
| BLD-06.03 | [excludeModelCollectionFromView.ck](BLD-06/excludeModelCollectionFromView.ck) |
| BLD-06.04 | [isolateModelObjectProgrammatically.ck](BLD-06/isolateModelObjectProgrammatically.ck) |

## BLD-07

| Capability | Example |
| --- | --- |
| BLD-07.01 | [createModelCubePrimitive.ck](BLD-07/createModelCubePrimitive.ck) |
| BLD-07.02 | [createModelUvSpherePrimitive.ck](BLD-07/createModelUvSpherePrimitive.ck) |
| BLD-07.03 | [createModelIcospherePrimitive.ck](BLD-07/createModelIcospherePrimitive.ck) |
| BLD-07.04 | [createModelCylinderPrimitive.ck](BLD-07/createModelCylinderPrimitive.ck) |
| BLD-07.05 | [createModelConePrimitive.ck](BLD-07/createModelConePrimitive.ck) |
| BLD-07.06 | [createModelTorusPrimitive.ck](BLD-07/createModelTorusPrimitive.ck) |
| BLD-07.07 | [createModelPlanePrimitive.ck](BLD-07/createModelPlanePrimitive.ck) |
| BLD-07.08 | [createModelGridPrimitive.ck](BLD-07/createModelGridPrimitive.ck) |

## BLD-08

| Capability | Example |
| --- | --- |
| BLD-08.01 | [inspectModelMeshVertices.ck](BLD-08/inspectModelMeshVertices.ck) |
| BLD-08.02 | [exportModelMeshEdges.ck](BLD-08/exportModelMeshEdges.ck) |
| BLD-08.03 | [readModelMeshFaceIndices.ck](BLD-08/readModelMeshFaceIndices.ck) |
| BLD-08.04 | [exportModelTriangleTopology.ck](BLD-08/exportModelTriangleTopology.ck) |
| BLD-08.05 | [createModelQuadFace.ck](BLD-08/createModelQuadFace.ck) |
| BLD-08.06 | [createModelNgonFace.ck](BLD-08/createModelNgonFace.ck) |

## BLD-09

| Capability | Example |
| --- | --- |
| BLD-09.01 | [extrudeModelMeshFace.ck](BLD-09/extrudeModelMeshFace.ck) |
| BLD-09.02 | [insetModelMeshFace.ck](BLD-09/insetModelMeshFace.ck) |
| BLD-09.03 | [duplicateModelSelectedFaces.ck](BLD-09/duplicateModelSelectedFaces.ck) |
| BLD-09.04 | [connectModelFaceVertices.ck](BLD-09/connectModelFaceVertices.ck) |
| BLD-09.05 | [bridgeModelBoundaryLoops.ck](BLD-09/bridgeModelBoundaryLoops.ck) |
| BLD-09.06 | [fillModelBoundaryFace.ck](BLD-09/fillModelBoundaryFace.ck) |

## BLD-10

| Capability | Example |
| --- | --- |
| BLD-10.01 | [subdivideModelMeshTriangles.ck](BLD-10/subdivideModelMeshTriangles.ck) |
| BLD-10.02 | [smoothModelCatmullClarkSubdivision.ck](BLD-10/smoothModelCatmullClarkSubdivision.ck) |
| BLD-10.03 | [triangulateModelConcavePolygon.ck](BLD-10/triangulateModelConcavePolygon.ck) |
| BLD-10.04 | [quadrangulateModelFace.ck](BLD-10/quadrangulateModelFace.ck) |

## BLD-11

| Capability | Example |
| --- | --- |
| BLD-11.01 | [dissolveModelInteriorEdge.ck](BLD-11/dissolveModelInteriorEdge.ck) |
| BLD-11.02 | [mergeModelVertexIntoTarget.ck](BLD-11/mergeModelVertexIntoTarget.ck) |
| BLD-11.03 | [weldModelDuplicateVertices.ck](BLD-11/weldModelDuplicateVertices.ck) |
| BLD-11.04 | [simplifyModelPlanarFaces.ck](BLD-11/simplifyModelPlanarFaces.ck) |
| BLD-11.05 | [projectModelRetopologyGuide.ck](BLD-11/projectModelRetopologyGuide.ck) |

## BLD-12

| Capability | Example |
| --- | --- |
| BLD-12.01 | [bisectModelMeshWithPlane.ck](BLD-12/bisectModelMeshWithPlane.ck) |
| BLD-12.02 | [intersectModelMeshWithCutter.ck](BLD-12/intersectModelMeshWithCutter.ck) |
| BLD-12.03 | [sectionModelMeshAtPlane.ck](BLD-12/sectionModelMeshAtPlane.ck) |
| BLD-12.04 | [cutModelMeshWithGeometry.ck](BLD-12/cutModelMeshWithGeometry.ck) |

## BLD-13

| Capability | Example |
| --- | --- |
| BLD-13.01 | [bevelModelInteriorEdge.ck](BLD-13/bevelModelInteriorEdge.ck) |
| BLD-13.02 | [setModelEdgeBevelRadius.ck](BLD-13/setModelEdgeBevelRadius.ck) |
| BLD-13.03 | [setModelEdgeBevelSegments.ck](BLD-13/setModelEdgeBevelSegments.ck) |
| BLD-13.04 | [shapeModelEdgeBevelProfile.ck](BLD-13/shapeModelEdgeBevelProfile.ck) |

## BLD-14

| Capability | Example |
| --- | --- |
| BLD-14.01 | [uniteModelSolids.ck](BLD-14/uniteModelSolids.ck) |
| BLD-14.02 | [intersectModelSolids.ck](BLD-14/intersectModelSolids.ck) |
| BLD-14.03 | [subtractModelSolids.ck](BLD-14/subtractModelSolids.ck) |
| BLD-14.04 | [combineMultipleModelSolids.ck](BLD-14/combineMultipleModelSolids.ck) |
| BLD-14.05 | [xorModelSolids.ck](BLD-14/xorModelSolids.ck) |

## BLD-15

| Capability | Example |
| --- | --- |
| BLD-15.01 | [sampleModelBezierCurve.ck](BLD-15/sampleModelBezierCurve.ck) |
| BLD-15.02 | [sampleModelNurbsCurve.ck](BLD-15/sampleModelNurbsCurve.ck) |
| BLD-15.03 | [sampleModelPolylineByDistance.ck](BLD-15/sampleModelPolylineByDistance.ck) |
| BLD-15.04 | [extrudeModelClosedCurve.ck](BLD-15/extrudeModelClosedCurve.ck) |
| BLD-15.05 | [buildModelFromConcaveProfile.ck](BLD-15/buildModelFromConcaveProfile.ck) |
| BLD-15.06 | [roundModelPolylineCorner.ck](BLD-15/roundModelPolylineCorner.ck) |

## BLD-16

| Capability | Example |
| --- | --- |
| BLD-16.01 | [sampleModelNurbsSurface.ck](BLD-16/sampleModelNurbsSurface.ck) |
| BLD-16.02 | [loftModelProfileSections.ck](BLD-16/loftModelProfileSections.ck) |
| BLD-16.03 | [revolveModelProfile.ck](BLD-16/revolveModelProfile.ck) |
| BLD-16.04 | [sampleParametricModelSurface.ck](BLD-16/sampleParametricModelSurface.ck) |

## BLD-17

| Capability | Example |
| --- | --- |
| BLD-17.01 | [extractModelImplicitSurface.ck](BLD-17/extractModelImplicitSurface.ck) |
| BLD-17.02 | [setModelIsosurfaceThreshold.ck](BLD-17/setModelIsosurfaceThreshold.ck) |
| BLD-17.03 | [fuseModelImplicitFields.ck](BLD-17/fuseModelImplicitFields.ck) |

## BLD-18

| Capability | Example |
| --- | --- |
| BLD-18.01 | [extrudeModelGlyphContours.ck](BLD-18/extrudeModelGlyphContours.ck) |
| BLD-18.02 | [bevelModelTextContours.ck](BLD-18/bevelModelTextContours.ck) |
| BLD-18.03 | [convertModelTextToCurves.ck](BLD-18/convertModelTextToCurves.ck) |
| BLD-18.04 | [triangulateModelTextContours.ck](BLD-18/triangulateModelTextContours.ck) |

## BLD-19

| Capability | Example |
| --- | --- |
| BLD-19.01 | [arrayModelMeshWithStep.ck](BLD-19/arrayModelMeshWithStep.ck) |
| BLD-19.02 | [mirrorModelMeshAcrossPlane.ck](BLD-19/mirrorModelMeshAcrossPlane.ck) |
| BLD-19.03 | [screwModelProfile.ck](BLD-19/screwModelProfile.ck) |
| BLD-19.04 | [solidifyModelSurface.ck](BLD-19/solidifyModelSurface.ck) |
| BLD-19.05 | [skinModelBranchGraph.ck](BLD-19/skinModelBranchGraph.ck) |
| BLD-19.06 | [buildModelWireframeVolume.ck](BLD-19/buildModelWireframeVolume.ck) |
| BLD-19.07 | [revealModelFacesInStages.ck](BLD-19/revealModelFacesInStages.ck) |

## BLD-20

| Capability | Example |
| --- | --- |
| BLD-20.01 | [bendModelMeshAxially.ck](BLD-20/bendModelMeshAxially.ck) |
| BLD-20.02 | [twistModelMeshAxially.ck](BLD-20/twistModelMeshAxially.ck) |
| BLD-20.03 | [taperModelMeshAxially.ck](BLD-20/taperModelMeshAxially.ck) |
| BLD-20.04 | [stretchModelMeshAxially.ck](BLD-20/stretchModelMeshAxially.ck) |
| BLD-20.05 | [deformModelMeshWithLattice.ck](BLD-20/deformModelMeshWithLattice.ck) |
| BLD-20.06 | [displaceModelVerticesWithOffsets.ck](BLD-20/displaceModelVerticesWithOffsets.ck) |
| BLD-20.07 | [castModelMeshTowardSphere.ck](BLD-20/castModelMeshTowardSphere.ck) |
| BLD-20.08 | [warpModelMeshWithLocalFalloff.ck](BLD-20/warpModelMeshWithLocalFalloff.ck) |
| BLD-20.09 | [applySinusoidalWaveToModel.ck](BLD-20/applySinusoidalWaveToModel.ck) |

## BLD-21

| Capability | Example |
| --- | --- |
| BLD-21.01 | [remeshModelWithVoxelSampling.ck](BLD-21/remeshModelWithVoxelSampling.ck) |
| BLD-21.02 | [decimateModelByVertexClusters.ck](BLD-21/decimateModelByVertexClusters.ck) |
| BLD-21.03 | [weldModelSnapshotVertices.ck](BLD-21/weldModelSnapshotVertices.ck) |
| BLD-21.04 | [splitModelMeshHardEdges.ck](BLD-21/splitModelMeshHardEdges.ck) |
| BLD-21.05 | [switchModelSubdivisionResolution.ck](BLD-21/switchModelSubdivisionResolution.ck) |

## BLD-22

| Capability | Example |
| --- | --- |
| BLD-22.01 | [computeModelWeightedVertexNormals.ck](BLD-22/computeModelWeightedVertexNormals.ck) |
| BLD-22.02 | [transferModelSurfaceAttributes.ck](BLD-22/transferModelSurfaceAttributes.ck) |
| BLD-22.03 | [replaceModelSkinWeights.ck](BLD-22/replaceModelSkinWeights.ck) |
| BLD-22.04 | [transformModelUvAttribute.ck](BLD-22/transformModelUvAttribute.ck) |

## BLD-23

| Capability | Example |
| --- | --- |
| BLD-23.02 | [defineModelProceduralFunction.ck](BLD-23/defineModelProceduralFunction.ck) |
| BLD-23.03 | [deriveModelVertexAttributesFromField.ck](BLD-23/deriveModelVertexAttributesFromField.ck) |
| BLD-23.04 | [sampleModelProceduralScalarField.ck](BLD-23/sampleModelProceduralScalarField.ck) |
| BLD-23.05 | [groupModelVerticesProcedurally.ck](BLD-23/groupModelVerticesProcedurally.ck) |
| BLD-23.06 | [conditionModelFieldByPosition.ck](BLD-23/conditionModelFieldByPosition.ck) |

## BLD-24

| Capability | Example |
| --- | --- |
| BLD-24.01 | [sampleRandomModelPlacements.ck](BLD-24/sampleRandomModelPlacements.ck) |
| BLD-24.02 | [spaceModelPlacementsWithPoissonDisk.ck](BLD-24/spaceModelPlacementsWithPoissonDisk.ck) |
| BLD-24.03 | [placeModelMeshesOnPoints.ck](BLD-24/placeModelMeshesOnPoints.ck) |
| BLD-24.04 | [samplePlacementsOnModelSurface.ck](BLD-24/samplePlacementsOnModelSurface.ck) |
| BLD-24.05 | [convertModelVerticesToPlacements.ck](BLD-24/convertModelVerticesToPlacements.ck) |

## BLD-25

| Capability | Example |
| --- | --- |
| BLD-25.01 | [drawAndSubtractModelSculptStroke.ck](BLD-25/drawAndSubtractModelSculptStroke.ck) |
| BLD-25.02 | [smoothLocalModelMesh.ck](BLD-25/smoothLocalModelMesh.ck) |
| BLD-25.03 | [flattenLocalModelMesh.ck](BLD-25/flattenLocalModelMesh.ck) |
| BLD-25.04 | [creaseLocalModelMesh.ck](BLD-25/creaseLocalModelMesh.ck) |
| BLD-25.05 | [inflateLocalModelMesh.ck](BLD-25/inflateLocalModelMesh.ck) |
| BLD-25.06 | [grabLocalModelMesh.ck](BLD-25/grabLocalModelMesh.ck) |

## BLD-26

| Capability | Example |
| --- | --- |
| BLD-26.01 | [refineModelSculptTopologyLocally.ck](BLD-26/refineModelSculptTopologyLocally.ck) |
| BLD-26.02 | [voxelRemeshModelSculpture.ck](BLD-26/voxelRemeshModelSculpture.ck) |
| BLD-26.03 | [sculptModelAtHigherResolution.ck](BLD-26/sculptModelAtHigherResolution.ck) |
| BLD-26.04 | [mirrorModelSculptStroke.ck](BLD-26/mirrorModelSculptStroke.ck) |

## BLD-27

| Capability | Example |
| --- | --- |
| BLD-27.01 | [defineModelVertexSculptMask.ck](BLD-27/defineModelVertexSculptMask.ck) |
| BLD-27.02 | [protectModelVerticesDuringSculpting.ck](BLD-27/protectModelVerticesDuringSculpting.ck) |
| BLD-27.03 | [maskModelVerticesFromFaceGroup.ck](BLD-27/maskModelVerticesFromFaceGroup.ck) |
| BLD-27.04 | [invertModelSculptProtection.ck](BLD-27/invertModelSculptProtection.ck) |
| BLD-27.05 | [featherModelSculptMask.ck](BLD-27/featherModelSculptMask.ck) |

## BLD-28

| Capability | Example |
| --- | --- |
| BLD-28.01 | [paintModelTexturePixel.ck](BLD-28/paintModelTexturePixel.ck) |
| BLD-28.02 | [assignModelMeshVertexColors.ck](BLD-28/assignModelMeshVertexColors.ck) |
| BLD-28.03 | [projectModelSurfaceHitToTexture.ck](BLD-28/projectModelSurfaceHitToTexture.ck) |
| BLD-28.04 | [cloneModelTexturePaint.ck](BLD-28/cloneModelTexturePaint.ck) |
| BLD-28.05 | [sampleModelTextureTexel.ck](BLD-28/sampleModelTextureTexel.ck) |

## BLD-29

| Capability | Example |
| --- | --- |
| BLD-29.01 | [paintModelBoneWeights.ck](BLD-29/paintModelBoneWeights.ck) |
| BLD-29.02 | [normalizeModelBoneInfluences.ck](BLD-29/normalizeModelBoneInfluences.ck) |
| BLD-29.03 | [interpolateModelBoneWeights.ck](BLD-29/interpolateModelBoneWeights.ck) |
| BLD-29.04 | [transferModelBoneWeightsByVertexMap.ck](BLD-29/transferModelBoneWeightsByVertexMap.ck) |
| BLD-29.05 | [featherModelWeightsAcrossEdges.ck](BLD-29/featherModelWeightsAcrossEdges.ck) |

## BLD-30

| Capability | Example |
| --- | --- |
| BLD-30.01 | [setModelMaterialBaseColor.ck](BLD-30/setModelMaterialBaseColor.ck) |
| BLD-30.02 | [setModelMaterialMetallicity.ck](BLD-30/setModelMaterialMetallicity.ck) |
| BLD-30.03 | [setModelMaterialRoughness.ck](BLD-30/setModelMaterialRoughness.ck) |
| BLD-30.04 | [setModelDielectricIor.ck](BLD-30/setModelDielectricIor.ck) |
| BLD-30.05 | [buildModelScreenSpaceTransmission.ck](BLD-30/buildModelScreenSpaceTransmission.ck) |
| BLD-30.06 | [setModelMaterialEmission.ck](BLD-30/setModelMaterialEmission.ck) |

## BLD-33

| Capability | Example |
| --- | --- |
| BLD-33.01 | [sampleModelGradientNoise.ck](BLD-33/sampleModelGradientNoise.ck) |
| BLD-33.02 | [sampleModelVoronoiTexture.ck](BLD-33/sampleModelVoronoiTexture.ck) |
| BLD-33.03 | [sampleModelWaveTexture.ck](BLD-33/sampleModelWaveTexture.ck) |
| BLD-33.04 | [sampleModelBrickTexture.ck](BLD-33/sampleModelBrickTexture.ck) |
| BLD-33.05 | [sampleModelCheckerTexture.ck](BLD-33/sampleModelCheckerTexture.ck) |
| BLD-33.06 | [sampleModelGradientTexture.ck](BLD-33/sampleModelGradientTexture.ck) |
| BLD-33.07 | [sampleModelWhiteNoiseCells.ck](BLD-33/sampleModelWhiteNoiseCells.ck) |
| BLD-33.08 | [sampleModelMagicTexturePhase.ck](BLD-33/sampleModelMagicTexturePhase.ck) |
| BLD-33.09 | [sampleModelGaborTextureFrequency.ck](BLD-33/sampleModelGaborTextureFrequency.ck) |

## BLD-34

| Capability | Example |
| --- | --- |
| BLD-34.01 | [writeAndReadModelTextureCoordinates.ck](BLD-34/writeAndReadModelTextureCoordinates.ck) |
| BLD-34.02 | [compareModelUvProjections.ck](BLD-34/compareModelUvProjections.ck) |
| BLD-34.03 | [projectModelUvFromLocalCoordinates.ck](BLD-34/projectModelUvFromLocalCoordinates.ck) |
| BLD-34.04 | [projectModelUvFromWorldFrame.ck](BLD-34/projectModelUvFromWorldFrame.ck) |
| BLD-34.05 | [rotateModelTextureCoordinates.ck](BLD-34/rotateModelTextureCoordinates.ck) |

## BLD-35

| Capability | Example |
| --- | --- |
| BLD-35.01 | [deriveModelBumpNormalTexture.ck](BLD-35/deriveModelBumpNormalTexture.ck) |
| BLD-35.02 | [bindModelPbrNormalMap.ck](BLD-35/bindModelPbrNormalMap.ck) |
| BLD-35.03 | [displaceModelMeshByUvHeightMap.ck](BLD-35/displaceModelMeshByUvHeightMap.ck) |
| BLD-35.04 | [bindModelPbrOcclusionMap.ck](BLD-35/bindModelPbrOcclusionMap.ck) |

## BLD-37

| Capability | Example |
| --- | --- |
| BLD-37.01 | [addModelPointLightToScene.ck](BLD-37/addModelPointLightToScene.ck) |
| BLD-37.02 | [directModelSunLight.ck](BLD-37/directModelSunLight.ck) |
| BLD-37.03 | [configureModelSpotLight.ck](BLD-37/configureModelSpotLight.ck) |
| BLD-37.04 | [approximateModelAreaLight.ck](BLD-37/approximateModelAreaLight.ck) |
| BLD-37.05 | [setModelSceneAmbientLight.ck](BLD-37/setModelSceneAmbientLight.ck) |

## BLD-38

| Capability | Example |
| --- | --- |
| BLD-38.01 | [configureModelPerspectiveCamera.ck](BLD-38/configureModelPerspectiveCamera.ck) |
| BLD-38.02 | [configureModelOrthographicCamera.ck](BLD-38/configureModelOrthographicCamera.ck) |
| BLD-38.03 | [composeModelCubeCameraPanorama.ck](BLD-38/composeModelCubeCameraPanorama.ck) |
| BLD-38.04 | [blurModelViewByDepthOfField.ck](BLD-38/blurModelViewByDepthOfField.ck) |
| BLD-38.05 | [compareModelCameraFocalLengths.ck](BLD-38/compareModelCameraFocalLengths.ck) |
| BLD-38.06 | [setModelCameraClipPlanes.ck](BLD-38/setModelCameraClipPlanes.ck) |

## BLD-41

| Capability | Example |
| --- | --- |
| BLD-41.01 | [readModelLinearViewDepth.ck](BLD-41/readModelLinearViewDepth.ck) |
| BLD-41.02 | [readModelWorldNormalPass.ck](BLD-41/readModelWorldNormalPass.ck) |
| BLD-41.03 | [readModelRigidMotionVectors.ck](BLD-41/readModelRigidMotionVectors.ck) |
| BLD-41.04 | [readModelObjectIdPass.ck](BLD-41/readModelObjectIdPass.ck) |
| BLD-41.05 | [readModelEmissiveLightComponent.ck](BLD-41/readModelEmissiveLightComponent.ck) |
| BLD-41.06 | [exportModelObjectCryptomatte.ck](BLD-41/exportModelObjectCryptomatte.ck) |
| BLD-41.07 | [readModelAovWithMaterialOverride.ck](BLD-41/readModelAovWithMaterialOverride.ck) |

## BLD-42

| Capability | Example |
| --- | --- |
| BLD-42.01 | [bakeModelUvLightmap.ck](BLD-42/bakeModelUvLightmap.ck) |
| BLD-42.02 | [bakeModelWorldNormalAtlas.ck](BLD-42/bakeModelWorldNormalAtlas.ck) |
| BLD-42.03 | [bakeModelTextureAtlas.ck](BLD-42/bakeModelTextureAtlas.ck) |
| BLD-42.05 | [renderModelQuantizedDiffuseLight.ck](BLD-42/renderModelQuantizedDiffuseLight.ck) |

## BLD-43

| Capability | Example |
| --- | --- |
| BLD-43.01 | [insertModelTranslationKeyframe.ck](BLD-43/insertModelTranslationKeyframe.ck) |
| BLD-43.02 | [removeModelTranslationKeyframe.ck](BLD-43/removeModelTranslationKeyframe.ck) |
| BLD-43.03 | [duplicateModelTranslationKeyframe.ck](BLD-43/duplicateModelTranslationKeyframe.ck) |
| BLD-43.04 | [interpolateModelTranslationKeys.ck](BLD-43/interpolateModelTranslationKeys.ck) |

## BLD-44

| Capability | Example |
| --- | --- |
| BLD-44.01 | [editModelCurveBezierTangents.ck](BLD-44/editModelCurveBezierTangents.ck) |
| BLD-44.02 | [compareModelCurveInterpolationModes.ck](BLD-44/compareModelCurveInterpolationModes.ck) |
| BLD-44.03 | [extrapolateModelChannelWithSlope.ck](BLD-44/extrapolateModelChannelWithSlope.ck) |
| BLD-44.04 | [cycleModelAnimationCurve.ck](BLD-44/cycleModelAnimationCurve.ck) |
| BLD-44.05 | [sampleModelAnimationNoise.ck](BLD-44/sampleModelAnimationNoise.ck) |
| BLD-44.06 | [modifyModelAnimationCurve.ck](BLD-44/modifyModelAnimationCurve.ck) |

## BLD-45

| Capability | Example |
| --- | --- |
| BLD-45.01 | [driveModelTranslationFromCurve.ck](BLD-45/driveModelTranslationFromCurve.ck) |
| BLD-45.02 | [evaluateModelDriverExpression.ck](BLD-45/evaluateModelDriverExpression.ck) |
| BLD-45.03 | [controlModelTransformWithVariables.ck](BLD-45/controlModelTransformWithVariables.ck) |
| BLD-45.04 | [driveModelWithProceduralControl.ck](BLD-45/driveModelWithProceduralControl.ck) |

## BLD-46

| Capability | Example |
| --- | --- |
| BLD-46.01 | [createModelBoneAnimationClip.ck](BLD-46/createModelBoneAnimationClip.ck) |
| BLD-46.02 | [storeModelAnimationInLibrary.ck](BLD-46/storeModelAnimationInLibrary.ck) |
| BLD-46.03 | [reuseModelAnimationClipIndependently.ck](BLD-46/reuseModelAnimationClipIndependently.ck) |
| BLD-46.04 | [importModelBvhMotion.ck](BLD-46/importModelBvhMotion.ck) |
| BLD-46.05 | [exportModelBvhMotion.ck](BLD-46/exportModelBvhMotion.ck) |

## BLD-47

| Capability | Example |
| --- | --- |
| BLD-47.01 | [overlapModelAnimationClips.ck](BLD-47/overlapModelAnimationClips.ck) |
| BLD-47.02 | [blendModelSkeletalClips.ck](BLD-47/blendModelSkeletalClips.ck) |
| BLD-47.03 | [loopModelSkeletalClip.ck](BLD-47/loopModelSkeletalClip.ck) |
| BLD-47.04 | [concatenateModelAnimationClips.ck](BLD-47/concatenateModelAnimationClips.ck) |

## BLD-48

| Capability | Example |
| --- | --- |
| BLD-48.01 | [createGeneratedModelBones.ck](BLD-48/createGeneratedModelBones.ck) |
| BLD-48.02 | [parentModelSkeletonBones.ck](BLD-48/parentModelSkeletonBones.ck) |
| BLD-48.03 | [poseGeneratedModelSkeleton.ck](BLD-48/poseGeneratedModelSkeleton.ck) |
| BLD-48.04 | [associateModelMeshVerticesWithBones.ck](BLD-48/associateModelMeshVerticesWithBones.ck) |

## BLD-49

| Capability | Example |
| --- | --- |
| BLD-49.01 | [evaluateModelForwardKinematics.ck](BLD-49/evaluateModelForwardKinematics.ck) |
| BLD-49.02 | [solveModelSpatialInverseKinematics.ck](BLD-49/solveModelSpatialInverseKinematics.ck) |
| BLD-49.03 | [solveModelPlanarTwoLinkChain.ck](BLD-49/solveModelPlanarTwoLinkChain.ck) |
| BLD-49.04 | [limitModelIkJointAngles.ck](BLD-49/limitModelIkJointAngles.ck) |

## BLD-50

| Capability | Example |
| --- | --- |
| BLD-50.01 | [constrainModelLocalPosition.ck](BLD-50/constrainModelLocalPosition.ck) |
| BLD-50.02 | [constrainModelLocalRotation.ck](BLD-50/constrainModelLocalRotation.ck) |
| BLD-50.03 | [constrainModelLocalScale.ck](BLD-50/constrainModelLocalScale.ck) |
| BLD-50.04 | [orientModelObjectTowardTarget.ck](BLD-50/orientModelObjectTowardTarget.ck) |
| BLD-50.05 | [constrainModelDistanceToTarget.ck](BLD-50/constrainModelDistanceToTarget.ck) |
| BLD-50.06 | [makeModelObjectFollowTarget.ck](BLD-50/makeModelObjectFollowTarget.ck) |
| BLD-50.07 | [constrainModelPositionToCurve.ck](BLD-50/constrainModelPositionToCurve.ck) |

## BLD-51

| Capability | Example |
| --- | --- |
| BLD-51.01 | [morphModelMeshTowardShape.ck](BLD-51/morphModelMeshTowardShape.ck) |
| BLD-51.02 | [blendModelRelativeShapeKeys.ck](BLD-51/blendModelRelativeShapeKeys.ck) |
| BLD-51.03 | [interpolateModelAbsoluteShapeKeys.ck](BLD-51/interpolateModelAbsoluteShapeKeys.ck) |
| BLD-51.04 | [shapeModelFacialExpression.ck](BLD-51/shapeModelFacialExpression.ck) |
| BLD-51.05 | [correctModelShapeBeforeSkinning.ck](BLD-51/correctModelShapeBeforeSkinning.ck) |

## GIM-01

| Capability | Example |
| --- | --- |
| GIM-01.01 | [createRasterCanvas.ck](GIM-01/createRasterCanvas.ck) |
| GIM-01.02 | [duplicateRasterCanvas.ck](GIM-01/duplicateRasterCanvas.ck) |
| GIM-01.03 | [clearRasterCanvas.ck](GIM-01/clearRasterCanvas.ck) |
| GIM-01.04 | [readRasterCanvasDimensions.ck](GIM-01/readRasterCanvasDimensions.ck) |
| GIM-01.05 | [resizeRasterCanvas.ck](GIM-01/resizeRasterCanvas.ck) |
| GIM-01.06 | [resampleRasterPixels.ck](GIM-01/resampleRasterPixels.ck) |
| GIM-01.07 | [cropRasterRectangle.ck](GIM-01/cropRasterRectangle.ck) |
| GIM-01.08 | [trimRasterTransparentBorder.ck](GIM-01/trimRasterTransparentBorder.ck) |
| GIM-01.11 | [makeRasterThumbnail.ck](GIM-01/makeRasterThumbnail.ck) |
| GIM-01.12 | [fitRasterCanvasToLayers.ck](GIM-01/fitRasterCanvasToLayers.ck) |

## GIM-02

| Capability | Example |
| --- | --- |
| GIM-02.01 | [addRasterLayer.ck](GIM-02/addRasterLayer.ck) |
| GIM-02.02 | [removeRasterLayer.ck](GIM-02/removeRasterLayer.ck) |
| GIM-02.03 | [duplicateRasterLayer.ck](GIM-02/duplicateRasterLayer.ck) |
| GIM-02.04 | [renameRasterLayer.ck](GIM-02/renameRasterLayer.ck) |
| GIM-02.05 | [reorderRasterLayers.ck](GIM-02/reorderRasterLayers.ck) |
| GIM-02.06 | [hideRasterLayer.ck](GIM-02/hideRasterLayer.ck) |
| GIM-02.07 | [lockRasterLayer.ck](GIM-02/lockRasterLayer.ck) |
| GIM-02.08 | [positionRasterLayer.ck](GIM-02/positionRasterLayer.ck) |
| GIM-02.09 | [groupRasterLayers.ck](GIM-02/groupRasterLayers.ck) |
| GIM-02.10 | [nestRasterLayerGroups.ck](GIM-02/nestRasterLayerGroups.ck) |
| GIM-02.11 | [mergeRasterLayerGroup.ck](GIM-02/mergeRasterLayerGroup.ck) |
| GIM-02.12 | [mergeVisibleRasterLayers.ck](GIM-02/mergeVisibleRasterLayers.ck) |
| GIM-02.13 | [flattenRasterLayerStack.ck](GIM-02/flattenRasterLayerStack.ck) |

## GIM-03

| Capability | Example |
| --- | --- |
| GIM-03.01 | [compositeRasterSourceOver.ck](GIM-03/compositeRasterSourceOver.ck) |
| GIM-03.02 | [setRasterLayerOpacity.ck](GIM-03/setRasterLayerOpacity.ck) |
| GIM-03.03 | [dissolveRasterPixelsWithSeed.ck](GIM-03/dissolveRasterPixelsWithSeed.ck) |
| GIM-03.04 | [blendRasterMultiply.ck](GIM-03/blendRasterMultiply.ck) |
| GIM-03.05 | [blendRasterScreen.ck](GIM-03/blendRasterScreen.ck) |
| GIM-03.06 | [blendRasterOverlay.ck](GIM-03/blendRasterOverlay.ck) |
| GIM-03.07 | [blendRasterSoftLight.ck](GIM-03/blendRasterSoftLight.ck) |
| GIM-03.08 | [blendRasterHardLight.ck](GIM-03/blendRasterHardLight.ck) |
| GIM-03.09 | [blendRasterDifference.ck](GIM-03/blendRasterDifference.ck) |
| GIM-03.10 | [blendRasterAddition.ck](GIM-03/blendRasterAddition.ck) |
| GIM-03.11 | [blendRasterSubtraction.ck](GIM-03/blendRasterSubtraction.ck) |
| GIM-03.12 | [blendRasterLighten.ck](GIM-03/blendRasterLighten.ck) |
| GIM-03.13 | [blendRasterDarken.ck](GIM-03/blendRasterDarken.ck) |
| GIM-03.14 | [blendRasterHue.ck](GIM-03/blendRasterHue.ck) |
| GIM-03.15 | [blendRasterSaturation.ck](GIM-03/blendRasterSaturation.ck) |
| GIM-03.16 | [blendRasterLuminosity.ck](GIM-03/blendRasterLuminosity.ck) |
| GIM-03.17 | [blendRasterColor.ck](GIM-03/blendRasterColor.ck) |

## GIM-04

| Capability | Example |
| --- | --- |
| GIM-04.01 | [readRasterChannelAtPixel.ck](GIM-04/readRasterChannelAtPixel.ck) |
| GIM-04.02 | [writeRasterChannel.ck](GIM-04/writeRasterChannel.ck) |
| GIM-04.03 | [extractRasterChannel.ck](GIM-04/extractRasterChannel.ck) |
| GIM-04.04 | [combineRasterChannels.ck](GIM-04/combineRasterChannels.ck) |
| GIM-04.05 | [createAuxiliaryRasterChannel.ck](GIM-04/createAuxiliaryRasterChannel.ck) |
| GIM-04.06 | [duplicateRasterChannel.ck](GIM-04/duplicateRasterChannel.ck) |
| GIM-04.07 | [removeAuxiliaryRasterChannel.ck](GIM-04/removeAuxiliaryRasterChannel.ck) |
| GIM-04.08 | [initializeRasterAlphaChannel.ck](GIM-04/initializeRasterAlphaChannel.ck) |
| GIM-04.09 | [flattenRasterAlphaOverBackground.ck](GIM-04/flattenRasterAlphaOverBackground.ck) |
| GIM-04.10 | [convertRasterColorToAlpha.ck](GIM-04/convertRasterColorToAlpha.ck) |
| GIM-04.11 | [invertRasterChannel.ck](GIM-04/invertRasterChannel.ck) |

## GIM-05

| Capability | Example |
| --- | --- |
| GIM-05.01 | [createRasterLayerMask.ck](GIM-05/createRasterLayerMask.ck) |
| GIM-05.02 | [applyRasterLayerMask.ck](GIM-05/applyRasterLayerMask.ck) |
| GIM-05.03 | [invertRasterLayerMask.ck](GIM-05/invertRasterLayerMask.ck) |
| GIM-05.04 | [copyRasterLayerMask.ck](GIM-05/copyRasterLayerMask.ck) |
| GIM-05.05 | [deleteRasterLayerMask.ck](GIM-05/deleteRasterLayerMask.ck) |
| GIM-05.06 | [enableRasterLayerMask.ck](GIM-05/enableRasterLayerMask.ck) |
| GIM-05.07 | [disableRasterLayerMask.ck](GIM-05/disableRasterLayerMask.ck) |
| GIM-05.08 | [copyRasterAlphaToMask.ck](GIM-05/copyRasterAlphaToMask.ck) |
| GIM-05.09 | [copyRasterSelectionToLayerMask.ck](GIM-05/copyRasterSelectionToLayerMask.ck) |

## GIM-06

| Capability | Example |
| --- | --- |
| GIM-06.01 | [selectRasterRectangle.ck](GIM-06/selectRasterRectangle.ck) |
| GIM-06.02 | [selectRasterEllipse.ck](GIM-06/selectRasterEllipse.ck) |
| GIM-06.03 | [selectRasterPolygon.ck](GIM-06/selectRasterPolygon.ck) |
| GIM-06.04 | [selectRasterPixelsByColor.ck](GIM-06/selectRasterPixelsByColor.ck) |
| GIM-06.05 | [selectContiguousRasterPixels.ck](GIM-06/selectContiguousRasterPixels.ck) |
| GIM-06.06 | [selectWholeRasterCanvas.ck](GIM-06/selectWholeRasterCanvas.ck) |
| GIM-06.07 | [clearRasterSelection.ck](GIM-06/clearRasterSelection.ck) |
| GIM-06.08 | [invertRasterSelection.ck](GIM-06/invertRasterSelection.ck) |
| GIM-06.09 | [unionRasterSelections.ck](GIM-06/unionRasterSelections.ck) |
| GIM-06.10 | [intersectRasterSelections.ck](GIM-06/intersectRasterSelections.ck) |
| GIM-06.11 | [subtractRasterSelections.ck](GIM-06/subtractRasterSelections.ck) |
| GIM-06.12 | [expandRasterSelection.ck](GIM-06/expandRasterSelection.ck) |
| GIM-06.13 | [contractRasterSelection.ck](GIM-06/contractRasterSelection.ck) |
| GIM-06.14 | [featherRasterSelectionEdge.ck](GIM-06/featherRasterSelectionEdge.ck) |
| GIM-06.15 | [outlineRasterSelection.ck](GIM-06/outlineRasterSelection.ck) |
| GIM-06.16 | [saveRasterSelectionSnapshot.ck](GIM-06/saveRasterSelectionSnapshot.ck) |
| GIM-06.17 | [restoreRasterSelectionSnapshot.ck](GIM-06/restoreRasterSelectionSnapshot.ck) |
| GIM-06.18 | [xorRasterSelections.ck](GIM-06/xorRasterSelections.ck) |

## GIM-07

| Capability | Example |
| --- | --- |
| GIM-07.01 | [createRasterWorkPath.ck](GIM-07/createRasterWorkPath.ck) |
| GIM-07.02 | [duplicateRasterWorkPath.ck](GIM-07/duplicateRasterWorkPath.ck) |
| GIM-07.03 | [deleteRasterWorkPath.ck](GIM-07/deleteRasterWorkPath.ck) |
| GIM-07.04 | [joinRasterWorkPaths.ck](GIM-07/joinRasterWorkPaths.ck) |
| GIM-07.05 | [splitRasterPathLineSegment.ck](GIM-07/splitRasterPathLineSegment.ck) |
| GIM-07.06 | [createRasterBezierPath.ck](GIM-07/createRasterBezierPath.ck) |
| GIM-07.07 | [editRasterPathControlPoint.ck](GIM-07/editRasterPathControlPoint.ck) |
| GIM-07.08 | [closeRasterWorkPath.ck](GIM-07/closeRasterWorkPath.ck) |
| GIM-07.09 | [reverseRasterWorkPath.ck](GIM-07/reverseRasterWorkPath.ck) |
| GIM-07.10 | [transformRasterWorkPath.ck](GIM-07/transformRasterWorkPath.ck) |
| GIM-07.11 | [convertRasterSelectionToPath.ck](GIM-07/convertRasterSelectionToPath.ck) |
| GIM-07.12 | [convertVectorPathToRasterSelection.ck](GIM-07/convertVectorPathToRasterSelection.ck) |
| GIM-07.13 | [strokeRasterWorkPath.ck](GIM-07/strokeRasterWorkPath.ck) |
| GIM-07.14 | [fillRasterWorkPath.ck](GIM-07/fillRasterWorkPath.ck) |
| GIM-07.15 | [importSvgRasterWorkPath.ck](GIM-07/importSvgRasterWorkPath.ck) |
| GIM-07.16 | [exportSvgRasterWorkPath.ck](GIM-07/exportSvgRasterWorkPath.ck) |

## GIM-08

| Capability | Example |
| --- | --- |
| GIM-08.01 | [translateRasterPixels.ck](GIM-08/translateRasterPixels.ck) |
| GIM-08.02 | [rotateRasterByArbitraryAngle.ck](GIM-08/rotateRasterByArbitraryAngle.ck) |
| GIM-08.03 | [rotateRasterByQuarterTurn.ck](GIM-08/rotateRasterByQuarterTurn.ck) |
| GIM-08.04 | [rotateRasterByHalfTurn.ck](GIM-08/rotateRasterByHalfTurn.ck) |
| GIM-08.05 | [reflectRasterHorizontally.ck](GIM-08/reflectRasterHorizontally.ck) |
| GIM-08.06 | [reflectRasterVertically.ck](GIM-08/reflectRasterVertically.ck) |
| GIM-08.07 | [scaleRasterUniformly.ck](GIM-08/scaleRasterUniformly.ck) |
| GIM-08.08 | [scaleRasterAxesIndependently.ck](GIM-08/scaleRasterAxesIndependently.ck) |
| GIM-08.09 | [shearRasterPixels.ck](GIM-08/shearRasterPixels.ck) |
| GIM-08.10 | [applyRasterAffineTransform.ck](GIM-08/applyRasterAffineTransform.ck) |
| GIM-08.11 | [warpRasterPerspective.ck](GIM-08/warpRasterPerspective.ck) |
| GIM-08.12 | [project3dPointsOntoRaster.ck](GIM-08/project3dPointsOntoRaster.ck) |
| GIM-08.13 | [interpolateRasterWarpSamples.ck](GIM-08/interpolateRasterWarpSamples.ck) |
| GIM-08.14 | [chooseRasterWarpBorders.ck](GIM-08/chooseRasterWarpBorders.ck) |
| GIM-08.15 | [invertRasterWarpTransform.ck](GIM-08/invertRasterWarpTransform.ck) |

## GIM-09

| Capability | Example |
| --- | --- |
| GIM-09.01 | [moveRasterDeformationLocally.ck](GIM-09/moveRasterDeformationLocally.ck) |
| GIM-09.02 | [expandRasterDeformationLocally.ck](GIM-09/expandRasterDeformationLocally.ck) |
| GIM-09.03 | [contractRasterDeformationLocally.ck](GIM-09/contractRasterDeformationLocally.ck) |
| GIM-09.04 | [twistRasterDeformationClockwise.ck](GIM-09/twistRasterDeformationClockwise.ck) |
| GIM-09.05 | [twistRasterDeformationCounterclockwise.ck](GIM-09/twistRasterDeformationCounterclockwise.ck) |
| GIM-09.06 | [smoothRasterDeformation.ck](GIM-09/smoothRasterDeformation.ck) |
| GIM-09.07 | [eraseRasterDeformationLocally.ck](GIM-09/eraseRasterDeformationLocally.ck) |
| GIM-09.08 | [sampleRasterDeformationGrid.ck](GIM-09/sampleRasterDeformationGrid.ck) |
| GIM-09.09 | [editRasterDeformationControlPoint.ck](GIM-09/editRasterDeformationControlPoint.ck) |
| GIM-09.10 | [warpRasterWithDisplacementMap.ck](GIM-09/warpRasterWithDisplacementMap.ck) |

## GIM-10

| Capability | Example |
| --- | --- |
| GIM-10.01 | [drawRasterPencilStroke.ck](GIM-10/drawRasterPencilStroke.ck) |
| GIM-10.02 | [paintRasterBrushStroke.ck](GIM-10/paintRasterBrushStroke.ck) |
| GIM-10.03 | [buildRasterAirbrushCoverage.ck](GIM-10/buildRasterAirbrushCoverage.ck) |
| GIM-10.04 | [paintRasterInkStroke.ck](GIM-10/paintRasterInkStroke.ck) |
| GIM-10.05 | [eraseRasterBrushStroke.ck](GIM-10/eraseRasterBrushStroke.ck) |
| GIM-10.06 | [smudgeRasterColors.ck](GIM-10/smudgeRasterColors.ck) |
| GIM-10.07 | [drawRasterLine.ck](GIM-10/drawRasterLine.ck) |
| GIM-10.08 | [drawRasterFilledRectangle.ck](GIM-10/drawRasterFilledRectangle.ck) |
| GIM-10.09 | [drawRasterFilledCircle.ck](GIM-10/drawRasterFilledCircle.ck) |
| GIM-10.10 | [drawRasterFilledEllipse.ck](GIM-10/drawRasterFilledEllipse.ck) |
| GIM-10.11 | [drawRasterFilledPolygon.ck](GIM-10/drawRasterFilledPolygon.ck) |
| GIM-10.12 | [outlineRasterRectangleWithBrush.ck](GIM-10/outlineRasterRectangleWithBrush.ck) |
| GIM-10.13 | [paintBrushAlongVectorPath.ck](GIM-10/paintBrushAlongVectorPath.ck) |
| GIM-10.14 | [paintRasterCoordinateSequence.ck](GIM-10/paintRasterCoordinateSequence.ck) |
| GIM-10.15 | [paintRasterCustomBrushTip.ck](GIM-10/paintRasterCustomBrushTip.ck) |

## GIM-11

| Capability | Example |
| --- | --- |
| GIM-11.01 | [varyRasterBrushSize.ck](GIM-11/varyRasterBrushSize.ck) |
| GIM-11.02 | [varyRasterBrushOpacity.ck](GIM-11/varyRasterBrushOpacity.ck) |
| GIM-11.03 | [varyRasterBrushHardness.ck](GIM-11/varyRasterBrushHardness.ck) |
| GIM-11.04 | [varyRasterBrushForce.ck](GIM-11/varyRasterBrushForce.ck) |
| GIM-11.05 | [rotateRasterBrushTip.ck](GIM-11/rotateRasterBrushTip.ck) |
| GIM-11.06 | [varyRasterBrushAspectRatio.ck](GIM-11/varyRasterBrushAspectRatio.ck) |
| GIM-11.07 | [spaceRasterBrushStamps.ck](GIM-11/spaceRasterBrushStamps.ck) |
| GIM-11.08 | [scatterRasterBrushStamps.ck](GIM-11/scatterRasterBrushStamps.ck) |
| GIM-11.09 | [varyRasterBrushFlow.ck](GIM-11/varyRasterBrushFlow.ck) |
| GIM-11.10 | [varyRasterBrushColor.ck](GIM-11/varyRasterBrushColor.ck) |
| GIM-11.11 | [driveRasterBrushFromSpeed.ck](GIM-11/driveRasterBrushFromSpeed.ck) |
| GIM-11.12 | [simulateRasterBrushPressure.ck](GIM-11/simulateRasterBrushPressure.ck) |
| GIM-11.13 | [orientRasterBrushWithStrokeDirection.ck](GIM-11/orientRasterBrushWithStrokeDirection.ck) |
| GIM-11.14 | [progressRasterBrushOpacity.ck](GIM-11/progressRasterBrushOpacity.ck) |
| GIM-11.15 | [repeatRasterBrushRandomness.ck](GIM-11/repeatRasterBrushRandomness.ck) |

## GIM-12

| Capability | Example |
| --- | --- |
| GIM-12.01 | [fillRasterSelectionUniformly.ck](GIM-12/fillRasterSelectionUniformly.ck) |
| GIM-12.02 | [fillRasterContiguousRegion.ck](GIM-12/fillRasterContiguousRegion.ck) |
| GIM-12.03 | [fillRasterMatchingColor.ck](GIM-12/fillRasterMatchingColor.ck) |
| GIM-12.04 | [fillRasterSelectionWithPattern.ck](GIM-12/fillRasterSelectionWithPattern.ck) |
| GIM-12.05 | [repeatRasterPattern.ck](GIM-12/repeatRasterPattern.ck) |
| GIM-12.06 | [createRasterCheckerPattern.ck](GIM-12/createRasterCheckerPattern.ck) |
| GIM-12.07 | [paintRasterLinearGradient.ck](GIM-12/paintRasterLinearGradient.ck) |
| GIM-12.08 | [paintRasterBilinearGradient.ck](GIM-12/paintRasterBilinearGradient.ck) |
| GIM-12.09 | [paintRasterRadialGradient.ck](GIM-12/paintRasterRadialGradient.ck) |
| GIM-12.10 | [paintRasterSquareGradient.ck](GIM-12/paintRasterSquareGradient.ck) |
| GIM-12.11 | [paintRasterSymmetricConicalGradient.ck](GIM-12/paintRasterSymmetricConicalGradient.ck) |
| GIM-12.12 | [paintRasterAsymmetricConicalGradient.ck](GIM-12/paintRasterAsymmetricConicalGradient.ck) |
| GIM-12.13 | [paintRasterSpiralGradient.ck](GIM-12/paintRasterSpiralGradient.ck) |
| GIM-12.14 | [conformRasterGradientToSelection.ck](GIM-12/conformRasterGradientToSelection.ck) |
| GIM-12.15 | [repeatRasterGradientRamp.ck](GIM-12/repeatRasterGradientRamp.ck) |
| GIM-12.16 | [reverseRasterGradientRamp.ck](GIM-12/reverseRasterGradientRamp.ck) |
| GIM-12.17 | [paintRasterMultiStopGradient.ck](GIM-12/paintRasterMultiStopGradient.ck) |
| GIM-12.18 | [compareRasterGradientColorInterpolation.ck](GIM-12/compareRasterGradientColorInterpolation.ck) |
| GIM-12.19 | [transformRasterFillPattern.ck](GIM-12/transformRasterFillPattern.ck) |

## GIM-13

| Capability | Example |
| --- | --- |
| GIM-13.01 | [cloneRasterImageRegion.ck](GIM-13/cloneRasterImageRegion.ck) |
| GIM-13.02 | [cloneRasterPatternWithWrapping.ck](GIM-13/cloneRasterPatternWithWrapping.ck) |
| GIM-13.03 | [cloneRasterWithPerspective.ck](GIM-13/cloneRasterWithPerspective.ck) |
| GIM-13.04 | [healRasterSelectionFromDonor.ck](GIM-13/healRasterSelectionFromDonor.ck) |
| GIM-13.05 | [reduceRasterRedEyeLocally.ck](GIM-13/reduceRasterRedEyeLocally.ck) |
| GIM-13.06 | [lightenRasterSelectionLocally.ck](GIM-13/lightenRasterSelectionLocally.ck) |
| GIM-13.07 | [darkenRasterSelectionLocally.ck](GIM-13/darkenRasterSelectionLocally.ck) |
| GIM-13.08 | [blurRasterSelectionLocally.ck](GIM-13/blurRasterSelectionLocally.ck) |
| GIM-13.09 | [sharpenRasterSelectionLocally.ck](GIM-13/sharpenRasterSelectionLocally.ck) |
| GIM-13.10 | [removeRasterSpeckLocally.ck](GIM-13/removeRasterSpeckLocally.ck) |
| GIM-13.11 | [repairRasterDustAndScratches.ck](GIM-13/repairRasterDustAndScratches.ck) |
| GIM-13.12 | [repairLocalRasterImperfection.ck](GIM-13/repairLocalRasterImperfection.ck) |

## GIM-14

| Capability | Example |
| --- | --- |
| GIM-14.01 | [readRasterRgbComponents.ck](GIM-14/readRasterRgbComponents.ck) |
| GIM-14.02 | [convertRasterRgbToGray.ck](GIM-14/convertRasterRgbToGray.ck) |
| GIM-14.03 | [encodeRasterColorIndices.ck](GIM-14/encodeRasterColorIndices.ck) |
| GIM-14.04 | [convertRasterRgbToHsv.ck](GIM-14/convertRasterRgbToHsv.ck) |
| GIM-14.05 | [convertRasterRgbToHsl.ck](GIM-14/convertRasterRgbToHsl.ck) |
| GIM-14.06 | [convertRasterRgbToLab.ck](GIM-14/convertRasterRgbToLab.ck) |
| GIM-14.07 | [convertRasterLabToLch.ck](GIM-14/convertRasterLabToLch.ck) |
| GIM-14.08 | [measureRasterPixelPrecision.ck](GIM-14/measureRasterPixelPrecision.ck) |
| GIM-14.09 | [linearizeRasterSrgb.ck](GIM-14/linearizeRasterSrgb.ck) |
| GIM-14.15 | [defineRasterIndexedPalette.ck](GIM-14/defineRasterIndexedPalette.ck) |
| GIM-14.16 | [reorderRasterIndexedPalette.ck](GIM-14/reorderRasterIndexedPalette.ck) |
| GIM-14.17 | [ditherRasterIndexedColors.ck](GIM-14/ditherRasterIndexedColors.ck) |

## GIM-15

| Capability | Example |
| --- | --- |
| GIM-15.01 | [adjustRasterBrightness.ck](GIM-15/adjustRasterBrightness.ck) |
| GIM-15.02 | [adjustRasterContrast.ck](GIM-15/adjustRasterContrast.ck) |
| GIM-15.03 | [adjustRasterExposure.ck](GIM-15/adjustRasterExposure.ck) |
| GIM-15.04 | [adjustRasterGamma.ck](GIM-15/adjustRasterGamma.ck) |
| GIM-15.05 | [adjustRasterInputLevels.ck](GIM-15/adjustRasterInputLevels.ck) |
| GIM-15.06 | [applyRasterTonalCurve.ck](GIM-15/applyRasterTonalCurve.ck) |
| GIM-15.07 | [balanceRasterColorChannels.ck](GIM-15/balanceRasterColorChannels.ck) |
| GIM-15.08 | [warmRasterColorTemperature.ck](GIM-15/warmRasterColorTemperature.ck) |
| GIM-15.09 | [shiftRasterHue.ck](GIM-15/shiftRasterHue.ck) |
| GIM-15.10 | [scaleRasterSaturation.ck](GIM-15/scaleRasterSaturation.ck) |
| GIM-15.11 | [adjustRasterLchChroma.ck](GIM-15/adjustRasterLchChroma.ck) |
| GIM-15.12 | [colorizeRasterUniformHue.ck](GIM-15/colorizeRasterUniformHue.ck) |
| GIM-15.13 | [desaturateRasterToGrayscale.ck](GIM-15/desaturateRasterToGrayscale.ck) |
| GIM-15.14 | [invertRasterRgbColors.ck](GIM-15/invertRasterRgbColors.ck) |
| GIM-15.15 | [invertRasterHsvValue.ck](GIM-15/invertRasterHsvValue.ck) |
| GIM-15.16 | [posterizeRasterColorLevels.ck](GIM-15/posterizeRasterColorLevels.ck) |
| GIM-15.17 | [thresholdRasterBrightness.ck](GIM-15/thresholdRasterBrightness.ck) |
| GIM-15.18 | [balanceRasterWhiteAutomatically.ck](GIM-15/balanceRasterWhiteAutomatically.ck) |
| GIM-15.19 | [equalizeRasterLumaHistogram.ck](GIM-15/equalizeRasterLumaHistogram.ck) |
| GIM-15.20 | [expandRasterLumaContrast.ck](GIM-15/expandRasterLumaContrast.ck) |
| GIM-15.21 | [mixRasterColorChannels.ck](GIM-15/mixRasterColorChannels.ck) |
| GIM-15.22 | [replaceRasterColorWithinTolerance.ck](GIM-15/replaceRasterColorWithinTolerance.ck) |
| GIM-15.23 | [rotateRasterHslColors.ck](GIM-15/rotateRasterHslColors.ck) |
| GIM-15.24 | [recoverRasterShadowsAndHighlights.ck](GIM-15/recoverRasterShadowsAndHighlights.ck) |

## GIM-16

| Capability | Example |
| --- | --- |
| GIM-16.01 | [measureGlobalRasterHistogram.ck](GIM-16/measureGlobalRasterHistogram.ck) |
| GIM-16.02 | [measureRasterChannelHistogram.ck](GIM-16/measureRasterChannelHistogram.ck) |
| GIM-16.03 | [measureRegionalRasterHistogram.ck](GIM-16/measureRegionalRasterHistogram.ck) |
| GIM-16.04 | [measureMeanRasterChannel.ck](GIM-16/measureMeanRasterChannel.ck) |
| GIM-16.05 | [measureRasterStandardDeviation.ck](GIM-16/measureRasterStandardDeviation.ck) |
| GIM-16.06 | [measureMedianRasterChannel.ck](GIM-16/measureMedianRasterChannel.ck) |
| GIM-16.07 | [measureRasterChannelPercentile.ck](GIM-16/measureRasterChannelPercentile.ck) |
| GIM-16.08 | [countRasterValuesInRange.ck](GIM-16/countRasterValuesInRange.ck) |
| GIM-16.09 | [measureRasterPercentInRange.ck](GIM-16/measureRasterPercentInRange.ck) |
| GIM-16.10 | [sampleRasterPixelColor.ck](GIM-16/sampleRasterPixelColor.ck) |
| GIM-16.11 | [sampleAverageRasterColor.ck](GIM-16/sampleAverageRasterColor.ck) |
| GIM-16.12 | [compareAlignedRasterImages.ck](GIM-16/compareAlignedRasterImages.ck) |

## GIM-17

| Capability | Example |
| --- | --- |
| GIM-17.01 | [blurRasterWithGaussian.ck](GIM-17/blurRasterWithGaussian.ck) |
| GIM-17.02 | [blurRasterSelectively.ck](GIM-17/blurRasterSelectively.ck) |
| GIM-17.03 | [filterRasterWithMedian.ck](GIM-17/filterRasterWithMedian.ck) |
| GIM-17.04 | [blurRasterWithLinearMotion.ck](GIM-17/blurRasterWithLinearMotion.ck) |
| GIM-17.05 | [blurRasterWithCircularMotion.ck](GIM-17/blurRasterWithCircularMotion.ck) |
| GIM-17.06 | [blurRasterWithRadialMotion.ck](GIM-17/blurRasterWithRadialMotion.ck) |
| GIM-17.07 | [blurRasterWithDiskAperture.ck](GIM-17/blurRasterWithDiskAperture.ck) |
| GIM-17.08 | [focusRasterRegionWithBlurMap.ck](GIM-17/focusRasterRegionWithBlurMap.ck) |
| GIM-17.09 | [varyRasterBlurRadius.ck](GIM-17/varyRasterBlurRadius.ck) |
| GIM-17.10 | [denoiseRasterWithWaveletStages.ck](GIM-17/denoiseRasterWithWaveletStages.ck) |
| GIM-17.11 | [smoothRasterWithMeanCurvature.ck](GIM-17/smoothRasterWithMeanCurvature.ck) |
| GIM-17.12 | [filterRasterWithBilateralWeights.ck](GIM-17/filterRasterWithBilateralWeights.ck) |
| GIM-17.13 | [pixelateRasterBlocks.ck](GIM-17/pixelateRasterBlocks.ck) |

## GIM-18

| Capability | Example |
| --- | --- |
| GIM-18.01 | [sharpenRasterWithUnsharpMask.ck](GIM-18/sharpenRasterWithUnsharpMask.ck) |
| GIM-18.02 | [highPassRasterDetail.ck](GIM-18/highPassRasterDetail.ck) |
| GIM-18.03 | [removeRasterImpulseNoise.ck](GIM-18/removeRasterImpulseNoise.ck) |
| GIM-18.04 | [denoiseRasterWithDct.ck](GIM-18/denoiseRasterWithDct.ck) |
| GIM-18.05 | [denoiseRasterWithoutSmearingEdges.ck](GIM-18/denoiseRasterWithoutSmearingEdges.ck) |
| GIM-18.06 | [smoothRasterEdgeAliases.ck](GIM-18/smoothRasterEdgeAliases.ck) |
| GIM-18.07 | [deinterlaceRasterRows.ck](GIM-18/deinterlaceRasterRows.ck) |
| GIM-18.08 | [enhanceRasterColorSaturation.ck](GIM-18/enhanceRasterColorSaturation.ck) |
| GIM-18.09 | [filterSymmetricRasterNeighbors.ck](GIM-18/filterSymmetricRasterNeighbors.ck) |

## GIM-19

| Capability | Example |
| --- | --- |
| GIM-19.01 | [distortRasterBarrel.ck](GIM-19/distortRasterBarrel.ck) |
| GIM-19.02 | [distortRasterPincushion.ck](GIM-19/distortRasterPincushion.ck) |
| GIM-19.03 | [correctRasterLensDistortion.ck](GIM-19/correctRasterLensDistortion.ck) |
| GIM-19.04 | [refractRasterThroughSphere.ck](GIM-19/refractRasterThroughSphere.ck) |
| GIM-19.05 | [distortRasterSpherically.ck](GIM-19/distortRasterSpherically.ck) |
| GIM-19.06 | [warpRasterWithWaves.ck](GIM-19/warpRasterWithWaves.ck) |
| GIM-19.07 | [rippleRasterRadially.ck](GIM-19/rippleRasterRadially.ck) |
| GIM-19.08 | [twistRasterLocally.ck](GIM-19/twistRasterLocally.ck) |
| GIM-19.09 | [pinchRasterLocally.ck](GIM-19/pinchRasterLocally.ck) |
| GIM-19.10 | [bendRasterWithDisplacementCurve.ck](GIM-19/bendRasterWithDisplacementCurve.ck) |
| GIM-19.11 | [shiftRasterRowsSinusoidally.ck](GIM-19/shiftRasterRowsSinusoidally.ck) |
| GIM-19.12 | [distortRasterIntoMosaicTiles.ck](GIM-19/distortRasterIntoMosaicTiles.ck) |
| GIM-19.13 | [warpRasterPanorama.ck](GIM-19/warpRasterPanorama.ck) |
| GIM-19.14 | [projectRasterAsLittlePlanet.ck](GIM-19/projectRasterAsLittlePlanet.ck) |
| GIM-19.15 | [streakRasterEdgesWithWind.ck](GIM-19/streakRasterEdgesWithWind.ck) |

## GIM-20

| Capability | Example |
| --- | --- |
| GIM-20.01 | [castRasterOuterShadow.ck](GIM-20/castRasterOuterShadow.ck) |
| GIM-20.02 | [castRasterInnerShadow.ck](GIM-20/castRasterInnerShadow.ck) |
| GIM-20.03 | [castRasterLongShadow.ck](GIM-20/castRasterLongShadow.ck) |
| GIM-20.04 | [lightRasterFromDirection.ck](GIM-20/lightRasterFromDirection.ck) |
| GIM-20.05 | [lightRasterWithPointSource.ck](GIM-20/lightRasterWithPointSource.ck) |
| GIM-20.06 | [shadeRasterWithAmbientLight.ck](GIM-20/shadeRasterWithAmbientLight.ck) |
| GIM-20.07 | [embossRasterLuminance.ck](GIM-20/embossRasterLuminance.ck) |
| GIM-20.08 | [addRasterLensReflection.ck](GIM-20/addRasterLensReflection.ck) |
| GIM-20.09 | [renderRasterSupernovaGlow.ck](GIM-20/renderRasterSupernovaGlow.ck) |
| GIM-20.10 | [softenRasterWithGlow.ck](GIM-20/softenRasterWithGlow.ck) |
| GIM-20.11 | [bloomRasterHighlights.ck](GIM-20/bloomRasterHighlights.ck) |
| GIM-20.12 | [glowInsideRasterSilhouette.ck](GIM-20/glowInsideRasterSilhouette.ck) |
| GIM-20.13 | [darkenRasterCornersWithVignette.ck](GIM-20/darkenRasterCornersWithVignette.ck) |
| GIM-20.14 | [bevelRasterAlphaEdge.ck](GIM-20/bevelRasterAlphaEdge.ck) |

## GIM-21

| Capability | Example |
| --- | --- |
| GIM-21.01 | [perturbRasterRgbChannels.ck](GIM-21/perturbRasterRgbChannels.ck) |
| GIM-21.02 | [perturbRasterHsvChannels.ck](GIM-21/perturbRasterHsvChannels.ck) |
| GIM-21.03 | [perturbRasterCielchChannels.ck](GIM-21/perturbRasterCielchChannels.ck) |
| GIM-21.04 | [hurlRasterColors.ck](GIM-21/hurlRasterColors.ck) |
| GIM-21.05 | [pickRasterNeighborColors.ck](GIM-21/pickRasterNeighborColors.ck) |
| GIM-21.06 | [slurRasterColorsUpward.ck](GIM-21/slurRasterColorsUpward.ck) |
| GIM-21.07 | [spreadRasterNeighborColors.ck](GIM-21/spreadRasterNeighborColors.ck) |
| GIM-21.08 | [reproduceRasterNoiseWithSeed.ck](GIM-21/reproduceRasterNoiseWithSeed.ck) |

## GIM-22

| Capability | Example |
| --- | --- |
| GIM-22.01 | [detectRasterEdgesByDifferenceOfGaussians.ck](GIM-22/detectRasterEdgesByDifferenceOfGaussians.ck) |
| GIM-22.02 | [detectRasterSobelEdges.ck](GIM-22/detectRasterSobelEdges.ck) |
| GIM-22.03 | [detectRasterLaplacianEdges.ck](GIM-22/detectRasterLaplacianEdges.ck) |
| GIM-22.04 | [detectRasterPrewittEdges.ck](GIM-22/detectRasterPrewittEdges.ck) |
| GIM-22.05 | [detectRasterRobertsEdges.ck](GIM-22/detectRasterRobertsEdges.ck) |
| GIM-22.06 | [detectRasterKirschEdges.ck](GIM-22/detectRasterKirschEdges.ck) |
| GIM-22.07 | [detectRasterFiniteDifferenceGradient.ck](GIM-22/detectRasterFiniteDifferenceGradient.ck) |
| GIM-22.08 | [colorRasterEdgesWithNeon.ck](GIM-22/colorRasterEdgesWithNeon.ck) |

## GIM-23

| Capability | Example |
| --- | --- |
| GIM-23.01 | [convolveRasterWithCustomKernel.ck](GIM-23/convolveRasterWithCustomKernel.ck) |
| GIM-23.02 | [dilateRasterRedChannel.ck](GIM-23/dilateRasterRedChannel.ck) |
| GIM-23.03 | [erodeRasterRedChannel.ck](GIM-23/erodeRasterRedChannel.ck) |
| GIM-23.04 | [measureRasterMorphologicalDistance.ck](GIM-23/measureRasterMorphologicalDistance.ck) |
| GIM-23.05 | [deriveRasterNormalMap.ck](GIM-23/deriveRasterNormalMap.ck) |
| GIM-23.06 | [findRasterAbsoluteDifference.ck](GIM-23/findRasterAbsoluteDifference.ck) |
| GIM-23.07 | [addRasterPixelValues.ck](GIM-23/addRasterPixelValues.ck) |
| GIM-23.08 | [subtractRasterPixelValues.ck](GIM-23/subtractRasterPixelValues.ck) |
| GIM-23.09 | [multiplyRasterPixelValues.ck](GIM-23/multiplyRasterPixelValues.ck) |
| GIM-23.10 | [divideRasterPixelValues.ck](GIM-23/divideRasterPixelValues.ck) |
| GIM-23.11 | [propagateRasterNeighborValues.ck](GIM-23/propagateRasterNeighborValues.ck) |

## GIM-24

| Capability | Example |
| --- | --- |
| GIM-24.01 | [textureRasterLikeCanvas.ck](GIM-24/textureRasterLikeCanvas.ck) |
| GIM-24.02 | [stylizeRasterAsCartoon.ck](GIM-24/stylizeRasterAsCartoon.ck) |
| GIM-24.03 | [composeRasterCubistTiles.ck](GIM-24/composeRasterCubistTiles.ck) |
| GIM-24.04 | [distortRasterThroughGlassTiles.ck](GIM-24/distortRasterThroughGlassTiles.ck) |
| GIM-24.05 | [stylizeRasterAsOilPaint.ck](GIM-24/stylizeRasterAsOilPaint.ck) |
| GIM-24.06 | [stylizeRasterAsPhotocopy.ck](GIM-24/stylizeRasterAsPhotocopy.ck) |
| GIM-24.07 | [clusterRasterColorsWithSlicStyle.ck](GIM-24/clusterRasterColorsWithSlicStyle.ck) |
| GIM-24.08 | [segmentRasterWithWaterpixelsStyle.ck](GIM-24/segmentRasterWithWaterpixelsStyle.ck) |
| GIM-24.09 | [textureRasterLikeTextile.ck](GIM-24/textureRasterLikeTextile.ck) |
| GIM-24.10 | [stylizeRasterWithImpressionistStrokes.ck](GIM-24/stylizeRasterWithImpressionistStrokes.ck) |
| GIM-24.11 | [integrateRasterColorsAlongIsophotes.ck](GIM-24/integrateRasterColorsAlongIsophotes.ck) |
| GIM-24.12 | [weaveRasterTexture.ck](GIM-24/weaveRasterTexture.ck) |

## GIM-25

| Capability | Example |
| --- | --- |
| GIM-25.01 | [paintRasterSolidBorder.ck](GIM-25/paintRasterSolidBorder.ck) |
| GIM-25.02 | [featherRasterDecorativeBorder.ck](GIM-25/featherRasterDecorativeBorder.ck) |
| GIM-25.03 | [roundRasterDecorativeCorners.ck](GIM-25/roundRasterDecorativeCorners.ck) |
| GIM-25.04 | [ageRasterPhotograph.ck](GIM-25/ageRasterPhotograph.ck) |
| GIM-25.05 | [frameRasterLikeFilmSlide.ck](GIM-25/frameRasterLikeFilmSlide.ck) |
| GIM-25.06 | [addRasterProceduralFog.ck](GIM-25/addRasterProceduralFog.ck) |
| GIM-25.07 | [stainRasterWithProceduralColor.ck](GIM-25/stainRasterWithProceduralColor.ck) |
| GIM-25.08 | [carveRasterStencilRelief.ck](GIM-25/carveRasterStencilRelief.ck) |
| GIM-25.09 | [renderRasterChromeStencil.ck](GIM-25/renderRasterChromeStencil.ck) |
| GIM-25.10 | [embossRasterDecorativeRelief.ck](GIM-25/embossRasterDecorativeRelief.ck) |

## GIM-26

| Capability | Example |
| --- | --- |
| GIM-26.01 | [remapRasterAbsoluteCoordinates.ck](GIM-26/remapRasterAbsoluteCoordinates.ck) |
| GIM-26.02 | [remapRasterRelativeCoordinates.ck](GIM-26/remapRasterRelativeCoordinates.ck) |
| GIM-26.03 | [remapRasterThroughFractalIteration.ck](GIM-26/remapRasterThroughFractalIteration.ck) |
| GIM-26.04 | [remapRasterLikeKaleidoscope.ck](GIM-26/remapRasterLikeKaleidoscope.ck) |
| GIM-26.05 | [compositeRecursiveRasterTransforms.ck](GIM-26/compositeRecursiveRasterTransforms.ck) |
| GIM-26.06 | [compositeRasterPaperTiles.ck](GIM-26/compositeRasterPaperTiles.ck) |
| GIM-26.07 | [samplePeriodicRasterTexture.ck](GIM-26/samplePeriodicRasterTexture.ck) |
| GIM-26.08 | [blendRasterTextureSeam.ck](GIM-26/blendRasterTextureSeam.ck) |
| GIM-26.09 | [repeatRasterMiniatures.ck](GIM-26/repeatRasterMiniatures.ck) |
| GIM-26.10 | [projectRasterTextureOntoPlane.ck](GIM-26/projectRasterTextureOntoPlane.ck) |
| GIM-26.11 | [projectRasterTextureOntoSphere.ck](GIM-26/projectRasterTextureOntoSphere.ck) |
| GIM-26.12 | [projectRasterTextureOntoCylinder.ck](GIM-26/projectRasterTextureOntoCylinder.ck) |
| GIM-26.13 | [projectRasterTextureOntoCubeFace.ck](GIM-26/projectRasterTextureOntoCubeFace.ck) |
| GIM-26.14 | [remapRasterToPolarCoordinates.ck](GIM-26/remapRasterToPolarCoordinates.ck) |

## GIM-27

| Capability | Example |
| --- | --- |
| GIM-27.01 | [paintRasterPerlinNoise.ck](GIM-27/paintRasterPerlinNoise.ck) |
| GIM-27.02 | [paintRasterSimplexNoise.ck](GIM-27/paintRasterSimplexNoise.ck) |
| GIM-27.03 | [paintRasterCellularNoise.ck](GIM-27/paintRasterCellularNoise.ck) |
| GIM-27.04 | [paintRasterSolidNoise.ck](GIM-27/paintRasterSolidNoise.ck) |
| GIM-27.05 | [paintRasterPlasmaNoise.ck](GIM-27/paintRasterPlasmaNoise.ck) |
| GIM-27.06 | [generateRasterCheckerboard.ck](GIM-27/generateRasterCheckerboard.ck) |
| GIM-27.07 | [generateRasterGrid.ck](GIM-27/generateRasterGrid.ck) |
| GIM-27.08 | [generateRasterMazeTiles.ck](GIM-27/generateRasterMazeTiles.ck) |
| GIM-27.09 | [generateRasterMandelbrot.ck](GIM-27/generateRasterMandelbrot.ck) |
| GIM-27.10 | [generateRasterJulia.ck](GIM-27/generateRasterJulia.ck) |
| GIM-27.11 | [generateRasterDiffractionRings.ck](GIM-27/generateRasterDiffractionRings.ck) |
| GIM-27.12 | [generateRasterSineBars.ck](GIM-27/generateRasterSineBars.ck) |
| GIM-27.13 | [generateRasterSpiral.ck](GIM-27/generateRasterSpiral.ck) |
| GIM-27.14 | [generateContinuousRasterNoiseTexture.ck](GIM-27/generateContinuousRasterNoiseTexture.ck) |

## GIM-28

| Capability | Example |
| --- | --- |
| GIM-28.01 | [createRasterTextLayer.ck](GIM-28/createRasterTextLayer.ck) |
| GIM-28.02 | [editRasterTextBeforeRendering.ck](GIM-28/editRasterTextBeforeRendering.ck) |
| GIM-28.03 | [chooseFontForRasterText.ck](GIM-28/chooseFontForRasterText.ck) |
| GIM-28.04 | [setRasterTextFontSize.ck](GIM-28/setRasterTextFontSize.ck) |
| GIM-28.05 | [setRasterTextColor.ck](GIM-28/setRasterTextColor.ck) |
| GIM-28.06 | [rasterizeMixedTextStyles.ck](GIM-28/rasterizeMixedTextStyles.ck) |
| GIM-28.07 | [alignRasterTextParagraph.ck](GIM-28/alignRasterTextParagraph.ck) |
| GIM-28.08 | [spaceRasterTextLines.ck](GIM-28/spaceRasterTextLines.ck) |
| GIM-28.09 | [trackRasterTextCharacters.ck](GIM-28/trackRasterTextCharacters.ck) |
| GIM-28.10 | [indentRasterTextParagraph.ck](GIM-28/indentRasterTextParagraph.ck) |
| GIM-28.11 | [setRasterTextDirection.ck](GIM-28/setRasterTextDirection.ck) |
| GIM-28.12 | [placeRasterGlyphsAlongCurve.ck](GIM-28/placeRasterGlyphsAlongCurve.ck) |
| GIM-28.13 | [convertRasterTextSourceToPaths.ck](GIM-28/convertRasterTextSourceToPaths.ck) |
| GIM-28.14 | [rasterizeTextToImageBuffer.ck](GIM-28/rasterizeTextToImageBuffer.ck) |

## GIM-29

| Capability | Example |
| --- | --- |
| GIM-29.01 | [createRasterSequenceFrames.ck](GIM-29/createRasterSequenceFrames.ck) |
| GIM-29.02 | [duplicateRasterSequenceFrame.ck](GIM-29/duplicateRasterSequenceFrame.ck) |
| GIM-29.03 | [reorderRasterSequenceFrames.ck](GIM-29/reorderRasterSequenceFrames.ck) |
| GIM-29.04 | [removeRasterSequenceFrame.ck](GIM-29/removeRasterSequenceFrame.ck) |
| GIM-29.05 | [timeRasterSequenceFrames.ck](GIM-29/timeRasterSequenceFrames.ck) |
| GIM-29.06 | [compositeIncrementalRasterFrames.ck](GIM-29/compositeIncrementalRasterFrames.ck) |
| GIM-29.07 | [replaceRasterSequenceFrame.ck](GIM-29/replaceRasterSequenceFrame.ck) |
| GIM-29.08 | [repeatRasterSequencePlayback.ck](GIM-29/repeatRasterSequencePlayback.ck) |
| GIM-29.09 | [mergeRepeatedRasterSequenceFrames.ck](GIM-29/mergeRepeatedRasterSequenceFrames.ck) |
| GIM-29.10 | [coalesceRasterGifFrames.ck](GIM-29/coalesceRasterGifFrames.ck) |

## GIM-30

| Capability | Example |
| --- | --- |
| GIM-30.01 | [importRasterImage.ck](GIM-30/importRasterImage.ck) |
| GIM-30.02 | [exportRasterImage.ck](GIM-30/exportRasterImage.ck) |
| GIM-30.03 | [convertRasterFile.ck](GIM-30/convertRasterFile.ck) |
| GIM-30.04 | [importRasterLayers.ck](GIM-30/importRasterLayers.ck) |
| GIM-30.05 | [importMultipageTiff.ck](GIM-30/importMultipageTiff.ck) |
| GIM-30.06 | [exportMultipageTiff.ck](GIM-30/exportMultipageTiff.ck) |
| GIM-30.07 | [importAnimatedRaster.ck](GIM-30/importAnimatedRaster.ck) |
| GIM-30.08 | [exportAnimatedRaster.ck](GIM-30/exportAnimatedRaster.ck) |
| GIM-30.09 | [compressRasterTiff.ck](GIM-30/compressRasterTiff.ck) |
| GIM-30.10 | [setJpegQuality.ck](GIM-30/setJpegQuality.ck) |
| GIM-30.11 | [preserveRasterTransparency.ck](GIM-30/preserveRasterTransparency.ck) |
| GIM-30.12 | [exportSelectedLayers.ck](GIM-30/exportSelectedLayers.ck) |
| GIM-30.13 | [detectRasterFormat.ck](GIM-30/detectRasterFormat.ck) |
| GIM-30.14 | [validateRasterFile.ck](GIM-30/validateRasterFile.ck) |

## GIM-31

| Capability | Example |
| --- | --- |
| GIM-31.01 | [readRasterExif.ck](GIM-31/readRasterExif.ck) |
| GIM-31.02 | [writeRasterExif.ck](GIM-31/writeRasterExif.ck) |
| GIM-31.03 | [readRasterIptc.ck](GIM-31/readRasterIptc.ck) |
| GIM-31.04 | [writeRasterIptc.ck](GIM-31/writeRasterIptc.ck) |
| GIM-31.05 | [readRasterXmp.ck](GIM-31/readRasterXmp.ck) |
| GIM-31.06 | [writeRasterXmp.ck](GIM-31/writeRasterXmp.ck) |
| GIM-31.07 | [removeRasterProfile.ck](GIM-31/removeRasterProfile.ck) |
| GIM-31.08 | [preserveRasterProfiles.ck](GIM-31/preserveRasterProfiles.ck) |
| GIM-31.09 | [writeCustomRasterMetadata.ck](GIM-31/writeCustomRasterMetadata.ck) |
| GIM-31.10 | [applyRasterOrientation.ck](GIM-31/applyRasterOrientation.ck) |
| GIM-31.11 | [setRasterDpi.ck](GIM-31/setRasterDpi.ck) |
| GIM-31.12 | [setRasterResolutionUnits.ck](GIM-31/setRasterResolutionUnits.ck) |

## GIM-32

| Capability | Example |
| --- | --- |
| GIM-32.01 | [createRasterEffect.ck](GIM-32/createRasterEffect.ck) |
| GIM-32.02 | [assignEffectToLayer.ck](GIM-32/assignEffectToLayer.ck) |
| GIM-32.03 | [editEffectParameters.ck](GIM-32/editEffectParameters.ck) |
| GIM-32.04 | [enableRasterEffect.ck](GIM-32/enableRasterEffect.ck) |
| GIM-32.05 | [disableRasterEffect.ck](GIM-32/disableRasterEffect.ck) |
| GIM-32.06 | [reorderRasterEffects.ck](GIM-32/reorderRasterEffects.ck) |
| GIM-32.07 | [removeRasterEffect.ck](GIM-32/removeRasterEffect.ck) |
| GIM-32.08 | [chainRasterEffects.ck](GIM-32/chainRasterEffects.ck) |
| GIM-32.09 | [bakeRasterEffects.ck](GIM-32/bakeRasterEffects.ck) |
| GIM-32.10 | [setRasterEffectOpacity.ck](GIM-32/setRasterEffectOpacity.ck) |
| GIM-32.11 | [blendRasterEffect.ck](GIM-32/blendRasterEffect.ck) |
| GIM-32.12 | [maskRasterEffect.ck](GIM-32/maskRasterEffect.ck) |

## GIM-34

| Capability | Example |
| --- | --- |
| GIM-34.01 | [buildReusableRasterBrushResource.ck](GIM-34/buildReusableRasterBrushResource.ck) |
| GIM-34.02 | [reuseRasterGradientResource.ck](GIM-34/reuseRasterGradientResource.ck) |
| GIM-34.03 | [reuseRasterPatternResource.ck](GIM-34/reuseRasterPatternResource.ck) |
| GIM-34.05 | [enumerateFontsForRasterText.ck](GIM-34/enumerateFontsForRasterText.ck) |
| GIM-34.07 | [duplicateRasterBrushResource.ck](GIM-34/duplicateRasterBrushResource.ck) |
| GIM-34.08 | [removeRasterPatternFromCollection.ck](GIM-34/removeRasterPatternFromCollection.ck) |
| GIM-34.09 | [importRasterPatternResource.ck](GIM-34/importRasterPatternResource.ck) |

## GIM-35

| Capability | Example |
| --- | --- |
| GIM-35.01 | [processRasterHeadlessly.ck](GIM-35/processRasterHeadlessly.ck) |
| GIM-35.02 | [resizeRasterImagesInBatch.ck](GIM-35/resizeRasterImagesInBatch.ck) |
| GIM-35.03 | [sequenceRasterProcessingOperations.ck](GIM-35/sequenceRasterProcessingOperations.ck) |
| GIM-35.04 | [processRasterImageCollection.ck](GIM-35/processRasterImageCollection.ck) |
| GIM-35.05 | [parameterizeRasterEdit.ck](GIM-35/parameterizeRasterEdit.ck) |
| GIM-35.06 | [validateRasterEditInput.ck](GIM-35/validateRasterEditInput.ck) |
| GIM-35.07 | [handleRasterOperationFailure.ck](GIM-35/handleRasterOperationFailure.ck) |
| GIM-35.08 | [repeatRasterChannelAdjustment.ck](GIM-35/repeatRasterChannelAdjustment.ck) |

## GIM-36

| Capability | Example |
| --- | --- |
| GIM-36.01 | [addRasterHorizontalGuide.ck](GIM-36/addRasterHorizontalGuide.ck) |
| GIM-36.02 | [addRasterVerticalGuide.ck](GIM-36/addRasterVerticalGuide.ck) |
| GIM-36.03 | [resolveRasterPercentageGuide.ck](GIM-36/resolveRasterPercentageGuide.ck) |
| GIM-36.04 | [inspectRasterGuides.ck](GIM-36/inspectRasterGuides.ck) |
| GIM-36.05 | [removeRasterGuide.ck](GIM-36/removeRasterGuide.ck) |
| GIM-36.06 | [snapRasterCoordinatesToGrid.ck](GIM-36/snapRasterCoordinatesToGrid.ck) |
| GIM-36.07 | [offsetRasterGridOrigin.ck](GIM-36/offsetRasterGridOrigin.ck) |
| GIM-36.08 | [spaceRasterGridAxesIndependently.ck](GIM-36/spaceRasterGridAxesIndependently.ck) |
| GIM-36.09 | [alignRasterObjectToRightEdge.ck](GIM-36/alignRasterObjectToRightEdge.ck) |
| GIM-36.10 | [alignRasterObjectCenter.ck](GIM-36/alignRasterObjectCenter.ck) |
| GIM-36.11 | [distributeRasterObjectsEvenly.ck](GIM-36/distributeRasterObjectsEvenly.ck) |
| GIM-36.12 | [distributeRasterObjectsByParameter.ck](GIM-36/distributeRasterObjectsByParameter.ck) |
| GIM-36.13 | [alignRasterLayersUsingBounds.ck](GIM-36/alignRasterLayersUsingBounds.ck) |

## GLX-01

| Capability | Example |
| --- | --- |
| GLX-01.01 | [createVectorDocument.ck](GLX-01/createVectorDocument.ck) |
| GLX-01.02 | [duplicateVectorDocument.ck](GLX-01/duplicateVectorDocument.ck) |
| GLX-01.03 | [setInitialVectorDimensions.ck](GLX-01/setInitialVectorDimensions.ck) |
| GLX-01.04 | [resizeVectorCanvas.ck](GLX-01/resizeVectorCanvas.ck) |
| GLX-01.05 | [resizeVectorContent.ck](GLX-01/resizeVectorContent.ck) |
| GLX-01.06 | [setVectorFrameRate.ck](GLX-01/setVectorFrameRate.ck) |
| GLX-01.07 | [setVectorDuration.ck](GLX-01/setVectorDuration.ck) |
| GLX-01.08 | [readVectorMetadata.ck](GLX-01/readVectorMetadata.ck) |
| GLX-01.09 | [writeVectorMetadata.ck](GLX-01/writeVectorMetadata.ck) |

## GLX-02

| Capability | Example |
| --- | --- |
| GLX-02.01 | [drawVectorRectangle.ck](GLX-02/drawVectorRectangle.ck) |
| GLX-02.02 | [drawVectorRoundedRectangle.ck](GLX-02/drawVectorRoundedRectangle.ck) |
| GLX-02.03 | [drawVectorCircle.ck](GLX-02/drawVectorCircle.ck) |
| GLX-02.04 | [drawVectorEllipse.ck](GLX-02/drawVectorEllipse.ck) |
| GLX-02.05 | [drawVectorRegularPolygon.ck](GLX-02/drawVectorRegularPolygon.ck) |
| GLX-02.06 | [drawVectorStar.ck](GLX-02/drawVectorStar.ck) |
| GLX-02.07 | [setVectorStarRadii.ck](GLX-02/setVectorStarRadii.ck) |
| GLX-02.08 | [setVectorPolygonVertexCount.ck](GLX-02/setVectorPolygonVertexCount.ck) |

## GLX-03

| Capability | Example |
| --- | --- |
| GLX-03.01 | [drawOpenVectorPath.ck](GLX-03/drawOpenVectorPath.ck) |
| GLX-03.02 | [drawClosedVectorPath.ck](GLX-03/drawClosedVectorPath.ck) |
| GLX-03.03 | [addVectorLineSegment.ck](GLX-03/addVectorLineSegment.ck) |
| GLX-03.04 | [addVectorBezierSegment.ck](GLX-03/addVectorBezierSegment.ck) |
| GLX-03.05 | [moveVectorPathNode.ck](GLX-03/moveVectorPathNode.ck) |
| GLX-03.06 | [setVectorPathTangent.ck](GLX-03/setVectorPathTangent.ck) |
| GLX-03.07 | [setVectorCornerNode.ck](GLX-03/setVectorCornerNode.ck) |
| GLX-03.08 | [setVectorSmoothNode.ck](GLX-03/setVectorSmoothNode.ck) |
| GLX-03.09 | [setVectorSymmetricNode.ck](GLX-03/setVectorSymmetricNode.ck) |
| GLX-03.10 | [removeVectorPathTangent.ck](GLX-03/removeVectorPathTangent.ck) |

## GLX-04

| Capability | Example |
| --- | --- |
| GLX-04.01 | [insertVectorPathNode.ck](GLX-04/insertVectorPathNode.ck) |
| GLX-04.02 | [removeVectorPathNode.ck](GLX-04/removeVectorPathNode.ck) |
| GLX-04.03 | [splitVectorBezierSegment.ck](GLX-04/splitVectorBezierSegment.ck) |
| GLX-04.04 | [reverseVectorPathDirection.ck](GLX-04/reverseVectorPathDirection.ck) |
| GLX-04.05 | [convertVectorPrimitiveToPath.ck](GLX-04/convertVectorPrimitiveToPath.ck) |

## GLX-05

| Capability | Example |
| --- | --- |
| GLX-05.01 | [createVectorGroup.ck](GLX-05/createVectorGroup.ck) |
| GLX-05.02 | [deleteVectorGroup.ck](GLX-05/deleteVectorGroup.ck) |
| GLX-05.03 | [groupSelectedVectorShapes.ck](GLX-05/groupSelectedVectorShapes.ck) |
| GLX-05.04 | [ungroupVectorShapes.ck](GLX-05/ungroupVectorShapes.ck) |
| GLX-05.05 | [nestVectorGroups.ck](GLX-05/nestVectorGroups.ck) |
| GLX-05.06 | [duplicateVectorGroup.ck](GLX-05/duplicateVectorGroup.ck) |
| GLX-05.07 | [transferVectorObjectToGroup.ck](GLX-05/transferVectorObjectToGroup.ck) |
| GLX-05.08 | [reorderVectorGroupObjects.ck](GLX-05/reorderVectorGroupObjects.ck) |
| GLX-05.09 | [renameVectorGroup.ck](GLX-05/renameVectorGroup.ck) |

## GLX-06

| Capability | Example |
| --- | --- |
| GLX-06.01 | [createVectorLayer.ck](GLX-06/createVectorLayer.ck) |
| GLX-06.02 | [deleteVectorLayer.ck](GLX-06/deleteVectorLayer.ck) |
| GLX-06.03 | [nestVectorLayers.ck](GLX-06/nestVectorLayers.ck) |
| GLX-06.04 | [reorderVectorLayers.ck](GLX-06/reorderVectorLayers.ck) |
| GLX-06.05 | [hideVectorLayer.ck](GLX-06/hideVectorLayer.ck) |
| GLX-06.06 | [lockVectorLayer.ck](GLX-06/lockVectorLayer.ck) |
| GLX-06.07 | [timeVectorLayerVisibility.ck](GLX-06/timeVectorLayerVisibility.ck) |
| GLX-06.08 | [convertVectorGroupToLayer.ck](GLX-06/convertVectorGroupToLayer.ck) |
| GLX-06.09 | [convertVectorLayerToGroup.ck](GLX-06/convertVectorLayerToGroup.ck) |
| GLX-06.10 | [reparentVectorLayer.ck](GLX-06/reparentVectorLayer.ck) |

## GLX-07

| Capability | Example |
| --- | --- |
| GLX-07.01 | [translateVectorShape.ck](GLX-07/translateVectorShape.ck) |
| GLX-07.02 | [rotateVectorShape.ck](GLX-07/rotateVectorShape.ck) |
| GLX-07.03 | [scaleVectorAxes.ck](GLX-07/scaleVectorAxes.ck) |
| GLX-07.04 | [reflectVectorShape.ck](GLX-07/reflectVectorShape.ck) |
| GLX-07.05 | [anchorVectorRotation.ck](GLX-07/anchorVectorRotation.ck) |
| GLX-07.06 | [inheritVectorGroupTransform.ck](GLX-07/inheritVectorGroupTransform.ck) |
| GLX-07.07 | [composeVectorTransforms.ck](GLX-07/composeVectorTransforms.ck) |

## GLX-08

| Capability | Example |
| --- | --- |
| GLX-08.01 | [setVectorSolidFill.ck](GLX-08/setVectorSolidFill.ck) |
| GLX-08.02 | [setVectorFillOpacity.ck](GLX-08/setVectorFillOpacity.ck) |
| GLX-08.03 | [toggleVectorFill.ck](GLX-08/toggleVectorFill.ck) |
| GLX-08.04 | [fillVectorWithNonzeroRule.ck](GLX-08/fillVectorWithNonzeroRule.ck) |
| GLX-08.05 | [fillVectorWithEvenOddRule.ck](GLX-08/fillVectorWithEvenOddRule.ck) |
| GLX-08.06 | [animateVectorFillColor.ck](GLX-08/animateVectorFillColor.ck) |
| GLX-08.07 | [animateVectorFillOpacity.ck](GLX-08/animateVectorFillOpacity.ck) |

## GLX-09

| Capability | Example |
| --- | --- |
| GLX-09.01 | [setVectorStrokeColor.ck](GLX-09/setVectorStrokeColor.ck) |
| GLX-09.02 | [setVectorStrokeOpacity.ck](GLX-09/setVectorStrokeOpacity.ck) |
| GLX-09.03 | [setVectorStrokeWidth.ck](GLX-09/setVectorStrokeWidth.ck) |
| GLX-09.04 | [toggleVectorStroke.ck](GLX-09/toggleVectorStroke.ck) |
| GLX-09.05 | [setVectorStrokeCaps.ck](GLX-09/setVectorStrokeCaps.ck) |
| GLX-09.06 | [setVectorStrokeJoins.ck](GLX-09/setVectorStrokeJoins.ck) |
| GLX-09.07 | [setVectorMiterLimit.ck](GLX-09/setVectorMiterLimit.ck) |
| GLX-09.08 | [animateVectorStrokeWidth.ck](GLX-09/animateVectorStrokeWidth.ck) |
| GLX-09.09 | [animateVectorStrokePaint.ck](GLX-09/animateVectorStrokePaint.ck) |

## GLX-10

| Capability | Example |
| --- | --- |
| GLX-10.01 | [fillVectorWithLinearGradient.ck](GLX-10/fillVectorWithLinearGradient.ck) |
| GLX-10.02 | [fillVectorWithRadialGradient.ck](GLX-10/fillVectorWithRadialGradient.ck) |
| GLX-10.03 | [moveVectorGradientEndpoints.ck](GLX-10/moveVectorGradientEndpoints.ck) |
| GLX-10.04 | [moveVectorRadialGradientFocus.ck](GLX-10/moveVectorRadialGradientFocus.ck) |
| GLX-10.05 | [insertVectorGradientStop.ck](GLX-10/insertVectorGradientStop.ck) |
| GLX-10.06 | [removeVectorGradientStop.ck](GLX-10/removeVectorGradientStop.ck) |
| GLX-10.07 | [moveVectorGradientStop.ck](GLX-10/moveVectorGradientStop.ck) |
| GLX-10.08 | [recolorVectorGradientStop.ck](GLX-10/recolorVectorGradientStop.ck) |
| GLX-10.09 | [sampleVectorGradientColorInterpolation.ck](GLX-10/sampleVectorGradientColorInterpolation.ck) |
| GLX-10.10 | [assignVectorFillAndStrokeGradients.ck](GLX-10/assignVectorFillAndStrokeGradients.ck) |
| GLX-10.11 | [animateVectorGradientParameter.ck](GLX-10/animateVectorGradientParameter.ck) |

## GLX-11

| Capability | Example |
| --- | --- |
| GLX-11.01 | [clipVectorWithPathMask.ck](GLX-11/clipVectorWithPathMask.ck) |
| GLX-11.02 | [maskVectorWithAlpha.ck](GLX-11/maskVectorWithAlpha.ck) |
| GLX-11.03 | [maskVectorWithLuminance.ck](GLX-11/maskVectorWithLuminance.ck) |
| GLX-11.04 | [invertVectorPathMask.ck](GLX-11/invertVectorPathMask.ck) |
| GLX-11.05 | [animateVectorMaskGeometry.ck](GLX-11/animateVectorMaskGeometry.ck) |
| GLX-11.06 | [animateVectorMaskOpacity.ck](GLX-11/animateVectorMaskOpacity.ck) |

## GLX-12

| Capability | Example |
| --- | --- |
| GLX-12.01 | [setVectorTrimStart.ck](GLX-12/setVectorTrimStart.ck) |
| GLX-12.02 | [setVectorTrimEnd.ck](GLX-12/setVectorTrimEnd.ck) |
| GLX-12.03 | [offsetVectorTrimWindow.ck](GLX-12/offsetVectorTrimWindow.ck) |
| GLX-12.04 | [inflateVectorPath.ck](GLX-12/inflateVectorPath.ck) |
| GLX-12.05 | [offsetVectorContour.ck](GLX-12/offsetVectorContour.ck) |
| GLX-12.06 | [zigzagVectorPath.ck](GLX-12/zigzagVectorPath.ck) |
| GLX-12.07 | [chainVectorPathModifiers.ck](GLX-12/chainVectorPathModifiers.ck) |
| GLX-12.08 | [animateVectorTrimEnd.ck](GLX-12/animateVectorTrimEnd.ck) |

## GLX-13

| Capability | Example |
| --- | --- |
| GLX-13.01 | [setVectorRepeaterCount.ck](GLX-13/setVectorRepeaterCount.ck) |
| GLX-13.02 | [translateVectorCopies.ck](GLX-13/translateVectorCopies.ck) |
| GLX-13.03 | [rotateVectorCopies.ck](GLX-13/rotateVectorCopies.ck) |
| GLX-13.04 | [scaleVectorCopies.ck](GLX-13/scaleVectorCopies.ck) |
| GLX-13.05 | [anchorVectorRepeater.ck](GLX-13/anchorVectorRepeater.ck) |
| GLX-13.06 | [animateVectorRepeaterTranslation.ck](GLX-13/animateVectorRepeaterTranslation.ck) |

## GLX-14

| Capability | Example |
| --- | --- |
| GLX-14.01 | [insertVectorKeyframe.ck](GLX-14/insertVectorKeyframe.ck) |
| GLX-14.02 | [deleteVectorKeyframe.ck](GLX-14/deleteVectorKeyframe.ck) |
| GLX-14.03 | [duplicateVectorKeyframe.ck](GLX-14/duplicateVectorKeyframe.ck) |
| GLX-14.04 | [moveVectorKeyframeInTime.ck](GLX-14/moveVectorKeyframeInTime.ck) |
| GLX-14.05 | [editVectorKeyframeValue.ck](GLX-14/editVectorKeyframeValue.ck) |
| GLX-14.06 | [animateVectorScalarProperty.ck](GLX-14/animateVectorScalarProperty.ck) |
| GLX-14.07 | [animateVectorPositionAxes.ck](GLX-14/animateVectorPositionAxes.ck) |
| GLX-14.08 | [animateVectorRgbChannels.ck](GLX-14/animateVectorRgbChannels.ck) |
| GLX-14.09 | [animateVectorPathGeometry.ck](GLX-14/animateVectorPathGeometry.ck) |
| GLX-14.10 | [sampleVectorAtChosenTime.ck](GLX-14/sampleVectorAtChosenTime.ck) |

## GLX-15

| Capability | Example |
| --- | --- |
| GLX-15.01 | [sampleVectorLinearInterpolation.ck](GLX-15/sampleVectorLinearInterpolation.ck) |
| GLX-15.02 | [holdVectorKeyframeValue.ck](GLX-15/holdVectorKeyframeValue.ck) |
| GLX-15.03 | [easeInVectorKeyframes.ck](GLX-15/easeInVectorKeyframes.ck) |
| GLX-15.04 | [easeOutVectorKeyframes.ck](GLX-15/easeOutVectorKeyframes.ck) |
| GLX-15.05 | [smoothVectorKeyframes.ck](GLX-15/smoothVectorKeyframes.ck) |
| GLX-15.06 | [setVectorBezierEasing.ck](GLX-15/setVectorBezierEasing.ck) |
| GLX-15.07 | [setVectorIncomingTransition.ck](GLX-15/setVectorIncomingTransition.ck) |
| GLX-15.08 | [setVectorOutgoingTransition.ck](GLX-15/setVectorOutgoingTransition.ck) |

## GLX-16

| Capability | Example |
| --- | --- |
| GLX-16.01 | [morphCompatibleVectorPaths.ck](GLX-16/morphCompatibleVectorPaths.ck) |
| GLX-16.02 | [interpolateVectorPathNodes.ck](GLX-16/interpolateVectorPathNodes.ck) |
| GLX-16.03 | [interpolateVectorPathTangents.ck](GLX-16/interpolateVectorPathTangents.ck) |
| GLX-16.04 | [checkVectorMorphTopology.ck](GLX-16/checkVectorMorphTopology.ck) |

## GLX-17

| Capability | Example |
| --- | --- |
| GLX-17.01 | [assignVectorMotionTrajectory.ck](GLX-17/assignVectorMotionTrajectory.ck) |
| GLX-17.02 | [driveVectorMotionProgress.ck](GLX-17/driveVectorMotionProgress.ck) |
| GLX-17.03 | [sampleVectorPositionOnTrajectory.ck](GLX-17/sampleVectorPositionOnTrajectory.ck) |

## GLX-18

| Capability | Example |
| --- | --- |
| GLX-18.01 | [createVectorComposition.ck](GLX-18/createVectorComposition.ck) |
| GLX-18.02 | [precomposeVectorLayers.ck](GLX-18/precomposeVectorLayers.ck) |
| GLX-18.03 | [nestVectorCompositions.ck](GLX-18/nestVectorCompositions.ck) |
| GLX-18.04 | [instantiateVectorComposition.ck](GLX-18/instantiateVectorComposition.ck) |
| GLX-18.05 | [duplicateVectorCompositionInstance.ck](GLX-18/duplicateVectorCompositionInstance.ck) |
| GLX-18.06 | [propagateVectorCompositionEdit.ck](GLX-18/propagateVectorCompositionEdit.ck) |
| GLX-18.07 | [transformVectorInstancesIndependently.ck](GLX-18/transformVectorInstancesIndependently.ck) |

## GLX-19

| Capability | Example |
| --- | --- |
| GLX-19.01 | [offsetVectorInstanceTime.ck](GLX-19/offsetVectorInstanceTime.ck) |
| GLX-19.02 | [speedUpVectorCompositionInstance.ck](GLX-19/speedUpVectorCompositionInstance.ck) |
| GLX-19.03 | [limitVectorInstanceDuration.ck](GLX-19/limitVectorInstanceDuration.ck) |
| GLX-19.04 | [setVectorLayerStartTime.ck](GLX-19/setVectorLayerStartTime.ck) |
| GLX-19.05 | [setVectorLayerEndTime.ck](GLX-19/setVectorLayerEndTime.ck) |
| GLX-19.06 | [staggerVectorCompositionInstances.ck](GLX-19/staggerVectorCompositionInstances.ck) |

## GLX-20

| Capability | Example |
| --- | --- |
| GLX-20.01 | [createVectorTextObject.ck](GLX-20/createVectorTextObject.ck) |
| GLX-20.02 | [editVectorTextContent.ck](GLX-20/editVectorTextContent.ck) |
| GLX-20.03 | [chooseVectorTextFont.ck](GLX-20/chooseVectorTextFont.ck) |
| GLX-20.04 | [sizeVectorText.ck](GLX-20/sizeVectorText.ck) |
| GLX-20.05 | [styleVectorText.ck](GLX-20/styleVectorText.ck) |
| GLX-20.06 | [transformVectorText.ck](GLX-20/transformVectorText.ck) |
| GLX-20.07 | [convertVectorTextToPath.ck](GLX-20/convertVectorTextToPath.ck) |

## GLX-21

| Capability | Example |
| --- | --- |
| GLX-21.01 | [importPngIntoVectorCanvas.ck](GLX-21/importPngIntoVectorCanvas.ck) |
| GLX-21.02 | [linkVectorPngSource.ck](GLX-21/linkVectorPngSource.ck) |
| GLX-21.03 | [embedPixelsInVectorDocument.ck](GLX-21/embedPixelsInVectorDocument.ck) |
| GLX-21.04 | [replaceVectorEmbeddedImage.ck](GLX-21/replaceVectorEmbeddedImage.ck) |
| GLX-21.05 | [transformVectorRasterObject.ck](GLX-21/transformVectorRasterObject.ck) |

## GLX-22

| Capability | Example |
| --- | --- |
| GLX-22.01 | [traceVectorClosestPaletteColor.ck](GLX-22/traceVectorClosestPaletteColor.ck) |
| GLX-22.02 | [traceVectorExactColors.ck](GLX-22/traceVectorExactColors.ck) |
| GLX-22.03 | [traceVectorTransparency.ck](GLX-22/traceVectorTransparency.ck) |
| GLX-22.04 | [vectorizeIndividualPixels.ck](GLX-22/vectorizeIndividualPixels.ck) |
| GLX-22.05 | [detectVectorTracePalette.ck](GLX-22/detectVectorTracePalette.ck) |
| GLX-22.06 | [countVectorTraceColors.ck](GLX-22/countVectorTraceColors.ck) |
| GLX-22.07 | [editVectorTracePalette.ck](GLX-22/editVectorTracePalette.ck) |
| GLX-22.08 | [sortVectorTraceColors.ck](GLX-22/sortVectorTraceColors.ck) |
| GLX-22.09 | [setVectorTraceColorTolerance.ck](GLX-22/setVectorTraceColorTolerance.ck) |
| GLX-22.10 | [expandVectorTraceContour.ck](GLX-22/expandVectorTraceContour.ck) |
| GLX-22.11 | [colorVectorAlphaTrace.ck](GLX-22/colorVectorAlphaTrace.ck) |
| GLX-22.12 | [invertVectorTraceAlpha.ck](GLX-22/invertVectorTraceAlpha.ck) |
| GLX-22.13 | [thresholdVectorTraceAlpha.ck](GLX-22/thresholdVectorTraceAlpha.ck) |
| GLX-22.14 | [smoothVectorTraceCorners.ck](GLX-22/smoothVectorTraceCorners.ck) |
| GLX-22.15 | [filterSmallVectorTraceAreas.ck](GLX-22/filterSmallVectorTraceAreas.ck) |

## GLX-23

| Capability | Example |
| --- | --- |
| GLX-23.01 | [registerVectorSharedColor.ck](GLX-23/registerVectorSharedColor.ck) |
| GLX-23.02 | [linkVectorObjectsToColor.ck](GLX-23/linkVectorObjectsToColor.ck) |
| GLX-23.03 | [unlinkVectorObjectColor.ck](GLX-23/unlinkVectorObjectColor.ck) |
| GLX-23.04 | [updateVectorSharedColor.ck](GLX-23/updateVectorSharedColor.ck) |
| GLX-23.05 | [collectVectorDocumentPalette.ck](GLX-23/collectVectorDocumentPalette.ck) |
| GLX-23.06 | [importVectorColorPalette.ck](GLX-23/importVectorColorPalette.ck) |
| GLX-23.07 | [exportVectorColorPalette.ck](GLX-23/exportVectorColorPalette.ck) |
| GLX-23.08 | [shareVectorGradient.ck](GLX-23/shareVectorGradient.ck) |
| GLX-23.09 | [replaceVectorSharedFont.ck](GLX-23/replaceVectorSharedFont.ck) |
| GLX-23.10 | [shareVectorImageResource.ck](GLX-23/shareVectorImageResource.ck) |
| GLX-23.11 | [shareVectorCompositionResource.ck](GLX-23/shareVectorCompositionResource.ck) |
| GLX-23.12 | [importLocalVectorEmoji.ck](GLX-23/importLocalVectorEmoji.ck) |

## GLX-24

| Capability | Example |
| --- | --- |
| GLX-24.01 | [alignVectorObjectsToCanvas.ck](GLX-24/alignVectorObjectsToCanvas.ck) |
| GLX-24.02 | [alignVectorObjectsToSelectionBounds.ck](GLX-24/alignVectorObjectsToSelectionBounds.ck) |
| GLX-24.03 | [alignVectorHorizontalEdges.ck](GLX-24/alignVectorHorizontalEdges.ck) |
| GLX-24.04 | [alignVectorVerticalEdges.ck](GLX-24/alignVectorVerticalEdges.ck) |
| GLX-24.05 | [distributeVectorObjectsHorizontally.ck](GLX-24/distributeVectorObjectsHorizontally.ck) |
| GLX-24.06 | [distributeVectorObjectsVertically.ck](GLX-24/distributeVectorObjectsVertically.ck) |
| GLX-24.07 | [shiftVectorSelectionTogether.ck](GLX-24/shiftVectorSelectionTogether.ck) |

## GLX-25

| Capability | Example |
| --- | --- |
| GLX-25.01 | [renderVectorStillFrame.ck](GLX-25/renderVectorStillFrame.ck) |
| GLX-25.02 | [renderVectorAtChosenTime.ck](GLX-25/renderVectorAtChosenTime.ck) |
| GLX-25.03 | [renderVectorAnimationFrames.ck](GLX-25/renderVectorAnimationFrames.ck) |
| GLX-25.04 | [renderVectorAtOutputResolution.ck](GLX-25/renderVectorAtOutputResolution.ck) |
| GLX-25.05 | [renderSelectedVectorObjects.ck](GLX-25/renderSelectedVectorObjects.ck) |

## GLX-26

| Capability | Example |
| --- | --- |
| GLX-26.01 | [exportEditableVector.ck](GLX-26/exportEditableVector.ck) |
| GLX-26.02 | [exportSmilAnimation.ck](GLX-26/exportSmilAnimation.ck) |
| GLX-26.03 | [exportLottieAnimation.ck](GLX-26/exportLottieAnimation.ck) |
| GLX-26.04 | [exportTgsAnimation.ck](GLX-26/exportTgsAnimation.ck) |
| GLX-26.06 | [exportAndroidVector.ck](GLX-26/exportAndroidVector.ck) |
| GLX-26.07 | [exportAndroidAnimation.ck](GLX-26/exportAndroidAnimation.ck) |
| GLX-26.10 | [exportVectorGif.ck](GLX-26/exportVectorGif.ck) |
| GLX-26.11 | [exportVectorWebp.ck](GLX-26/exportVectorWebp.ck) |
| GLX-26.12 | [renderVectorFrame.ck](GLX-26/renderVectorFrame.ck) |
| GLX-26.13 | [renderVectorSequence.ck](GLX-26/renderVectorSequence.ck) |
| GLX-26.14 | [renderVectorSpritesheet.ck](GLX-26/renderVectorSpritesheet.ck) |
| GLX-26.15 | [exportVectorMovie.ck](GLX-26/exportVectorMovie.ck) |

## GLX-27

| Capability | Example |
| --- | --- |
| GLX-27.01 | [checkVectorExportCompatibility.ck](GLX-27/checkVectorExportCompatibility.ck) |
| GLX-27.02 | [checkVectorFormatRestrictions.ck](GLX-27/checkVectorFormatRestrictions.ck) |
| GLX-27.03 | [reportVectorExportDiagnostic.ck](GLX-27/reportVectorExportDiagnostic.ck) |

## GLX-29

| Capability | Example |
| --- | --- |
| GLX-29.01 | [generateVectorShapesProgrammatically.ck](GLX-29/generateVectorShapesProgrammatically.ck) |
| GLX-29.02 | [processVectorDocumentsInBatch.ck](GLX-29/processVectorDocumentsInBatch.ck) |
| GLX-29.03 | [useVectorPixelsInRasterPipeline.ck](GLX-29/useVectorPixelsInRasterPipeline.ck) |

## KDN-01

| Capability | Example |
| --- | --- |
| KDN-01.01 | [createVideoProject.ck](KDN-01/createVideoProject.ck) |
| KDN-01.04 | [duplicateVideoProject.ck](KDN-01/duplicateVideoProject.ck) |

## KDN-02

| Capability | Example |
| --- | --- |
| KDN-02.01 | [setVideoProfileResolution.ck](KDN-02/setVideoProfileResolution.ck) |
| KDN-02.02 | [setVideoPixelAspectRatio.ck](KDN-02/setVideoPixelAspectRatio.ck) |
| KDN-02.03 | [useRationalVideoFrameRate.ck](KDN-02/useRationalVideoFrameRate.ck) |
| KDN-02.04 | [inspectVideoFieldOrder.ck](KDN-02/inspectVideoFieldOrder.ck) |

## KDN-03

| Capability | Example |
| --- | --- |
| KDN-03.01 | [importVideoTimelineClip.ck](KDN-03/importVideoTimelineClip.ck) |
| KDN-03.02 | [addVideoTimelineAudioAsset.ck](KDN-03/addVideoTimelineAudioAsset.ck) |
| KDN-03.03 | [addVideoTimelineStill.ck](KDN-03/addVideoTimelineStill.ck) |
| KDN-03.04 | [sampleVectorAnimationForVideo.ck](KDN-03/sampleVectorAnimationForVideo.ck) |
| KDN-03.05 | [addVideoTimelineImageSequence.ck](KDN-03/addVideoTimelineImageSequence.ck) |
| KDN-03.06 | [generateVideoTimelineGraphic.ck](KDN-03/generateVideoTimelineGraphic.ck) |

## KDN-04

| Capability | Example |
| --- | --- |
| KDN-04.01 | [organizeVideoTimelineSources.ck](KDN-04/organizeVideoTimelineSources.ck) |
| KDN-04.02 | [useStableVideoSourceIds.ck](KDN-04/useStableVideoSourceIds.ck) |
| KDN-04.05 | [readVideoContainerTag.ck](KDN-04/readVideoContainerTag.ck) |

## KDN-05

| Capability | Example |
| --- | --- |
| KDN-05.01 | [reuseVideoTimelineSource.ck](KDN-05/reuseVideoTimelineSource.ck) |
| KDN-05.02 | [saveVideoIntervalAsCompound.ck](KDN-05/saveVideoIntervalAsCompound.ck) |

## KDN-06

| Capability | Example |
| --- | --- |
| KDN-06.01 | [generateVideoTimelineProxy.ck](KDN-06/generateVideoTimelineProxy.ck) |
| KDN-06.02 | [useVideoTimelineProxy.ck](KDN-06/useVideoTimelineProxy.ck) |

## KDN-07

| Capability | Example |
| --- | --- |
| KDN-07.01 | [assembleVideoTimeline.ck](KDN-07/assembleVideoTimeline.ck) |
| KDN-07.02 | [measureVideoTimelineDuration.ck](KDN-07/measureVideoTimelineDuration.ck) |
| KDN-07.03 | [placeVideoTimelineInterval.ck](KDN-07/placeVideoTimelineInterval.ck) |
| KDN-07.04 | [convertVideoFramesToTime.ck](KDN-07/convertVideoFramesToTime.ck) |

## KDN-08

| Capability | Example |
| --- | --- |
| KDN-08.01 | [addVideoTimelineTrack.ck](KDN-08/addVideoTimelineTrack.ck) |
| KDN-08.02 | [reorderVideoTimelineTracks.ck](KDN-08/reorderVideoTimelineTracks.ck) |
| KDN-08.03 | [hideVideoTimelineTrack.ck](KDN-08/hideVideoTimelineTrack.ck) |
| KDN-08.04 | [compositeVideoTimelineTracks.ck](KDN-08/compositeVideoTimelineTracks.ck) |

## KDN-09

| Capability | Example |
| --- | --- |
| KDN-09.01 | [createVideoTimelineAudioTrack.ck](KDN-09/createVideoTimelineAudioTrack.ck) |
| KDN-09.02 | [reorderVideoTimelineAudioTracks.ck](KDN-09/reorderVideoTimelineAudioTracks.ck) |
| KDN-09.03 | [muteVideoTimelineAudioTrack.ck](KDN-09/muteVideoTimelineAudioTrack.ck) |
| KDN-09.04 | [soloVideoTimelineAudioTrack.ck](KDN-09/soloVideoTimelineAudioTrack.ck) |
| KDN-09.05 | [mixVideoTimelineAudioTracks.ck](KDN-09/mixVideoTimelineAudioTracks.ck) |

## KDN-10

| Capability | Example |
| --- | --- |
| KDN-10.01 | [positionVideoTimelineRegion.ck](KDN-10/positionVideoTimelineRegion.ck) |
| KDN-10.02 | [measureVideoTimelineRegion.ck](KDN-10/measureVideoTimelineRegion.ck) |
| KDN-10.03 | [offsetVideoTimelineRegionSource.ck](KDN-10/offsetVideoTimelineRegionSource.ck) |
| KDN-10.04 | [setVideoTimelineRegionOpacity.ck](KDN-10/setVideoTimelineRegionOpacity.ck) |

## KDN-11

| Capability | Example |
| --- | --- |
| KDN-11.01 | [keepVideoTimelinesIndependent.ck](KDN-11/keepVideoTimelinesIndependent.ck) |

## KDN-12

| Capability | Example |
| --- | --- |
| KDN-12.01 | [nestVideoTimeline.ck](KDN-12/nestVideoTimeline.ck) |

## KDN-13

| Capability | Example |
| --- | --- |
| KDN-13.01 | [moveLinkedVideoAndAudio.ck](KDN-13/moveLinkedVideoAndAudio.ck) |

## KDN-14

| Capability | Example |
| --- | --- |
| KDN-14.01 | [markVideoTimelinePoint.ck](KDN-14/markVideoTimelinePoint.ck) |
| KDN-14.02 | [markVideoTimelineRange.ck](KDN-14/markVideoTimelineRange.ck) |
| KDN-14.03 | [categorizeVideoTimelineMarker.ck](KDN-14/categorizeVideoTimelineMarker.ck) |

## KDN-15

| Capability | Example |
| --- | --- |
| KDN-15.01 | [cutVideoTimelineRegion.ck](KDN-15/cutVideoTimelineRegion.ck) |
| KDN-15.02 | [copyVideoTimelineRegion.ck](KDN-15/copyVideoTimelineRegion.ck) |
| KDN-15.03 | [pasteVideoTimelineRegion.ck](KDN-15/pasteVideoTimelineRegion.ck) |
| KDN-15.04 | [removeVideoTimelineRegion.ck](KDN-15/removeVideoTimelineRegion.ck) |
| KDN-15.05 | [duplicateVideoTimelineRegion.ck](KDN-15/duplicateVideoTimelineRegion.ck) |

## KDN-16

| Capability | Example |
| --- | --- |
| KDN-16.01 | [changeVideoSourceInPoint.ck](KDN-16/changeVideoSourceInPoint.ck) |
| KDN-16.02 | [changeVideoSourceOutPoint.ck](KDN-16/changeVideoSourceOutPoint.ck) |

## KDN-17

| Capability | Example |
| --- | --- |
| KDN-17.01 | [rippleDeleteVideoFrames.ck](KDN-17/rippleDeleteVideoFrames.ck) |

## KDN-18

| Capability | Example |
| --- | --- |
| KDN-18.01 | [rollVideoEditPoint.ck](KDN-18/rollVideoEditPoint.ck) |

## KDN-19

| Capability | Example |
| --- | --- |
| KDN-19.01 | [slipVideoSourceWindow.ck](KDN-19/slipVideoSourceWindow.ck) |

## KDN-20

| Capability | Example |
| --- | --- |
| KDN-20.01 | [insertVideoFramesIntoRegion.ck](KDN-20/insertVideoFramesIntoRegion.ck) |
| KDN-20.02 | [overwriteVideoFramesWithinRegion.ck](KDN-20/overwriteVideoFramesWithinRegion.ck) |

## KDN-21

| Capability | Example |
| --- | --- |
| KDN-21.01 | [extractTimelineAudioFromVideo.ck](KDN-21/extractTimelineAudioFromVideo.ck) |
| KDN-21.02 | [remuxVideoWithSeparateAudio.ck](KDN-21/remuxVideoWithSeparateAudio.ck) |
| KDN-21.03 | [replaceVideoSoundtrack.ck](KDN-21/replaceVideoSoundtrack.ck) |
| KDN-21.04 | [replacePictureKeepAudio.ck](KDN-21/replacePictureKeepAudio.ck) |

## KDN-22

| Capability | Example |
| --- | --- |
| KDN-22.01 | [synchronizeVideoCameraOrigins.ck](KDN-22/synchronizeVideoCameraOrigins.ck) |
| KDN-22.02 | [selectVideoCameraOverTime.ck](KDN-22/selectVideoCameraOverTime.ck) |

## KDN-23

| Capability | Example |
| --- | --- |
| KDN-23.01 | [alignCamerasByAudio.ck](KDN-23/alignCamerasByAudio.ck) |
| KDN-23.02 | [alignCamerasByTimecode.ck](KDN-23/alignCamerasByTimecode.ck) |

## KDN-24

| Capability | Example |
| --- | --- |
| KDN-24.01 | [speedUpVideo.ck](KDN-24/speedUpVideo.ck) |
| KDN-24.02 | [slowDownVideo.ck](KDN-24/slowDownVideo.ck) |

## KDN-25

| Capability | Example |
| --- | --- |
| KDN-25.01 | [reverseVideoFrames.ck](KDN-25/reverseVideoFrames.ck) |

## KDN-26

| Capability | Example |
| --- | --- |
| KDN-26.01 | [remapVideoTimeWithKeyframes.ck](KDN-26/remapVideoTimeWithKeyframes.ck) |

## KDN-27

| Capability | Example |
| --- | --- |
| KDN-27.01 | [freezeVideoFrame.ck](KDN-27/freezeVideoFrame.ck) |

## KDN-28

| Capability | Example |
| --- | --- |
| KDN-28.01 | [convertVideoSourceFrameRate.ck](KDN-28/convertVideoSourceFrameRate.ck) |

## KDN-29

| Capability | Example |
| --- | --- |
| KDN-29.01 | [holdSourceVideoFrames.ck](KDN-29/holdSourceVideoFrames.ck) |
| KDN-29.02 | [blendAdjacentVideoFrames.ck](KDN-29/blendAdjacentVideoFrames.ck) |

## KDN-30

| Capability | Example |
| --- | --- |
| KDN-30.01 | [stretchVideoAudioAtFixedPitch.ck](KDN-30/stretchVideoAudioAtFixedPitch.ck) |

## KDN-31

| Capability | Example |
| --- | --- |
| KDN-31.01 | [crossfadeVideoFrames.ck](KDN-31/crossfadeVideoFrames.ck) |
| KDN-31.02 | [fadeInVideoSource.ck](KDN-31/fadeInVideoSource.ck) |
| KDN-31.03 | [fadeOutVideoSource.ck](KDN-31/fadeOutVideoSource.ck) |

## KDN-32

| Capability | Example |
| --- | --- |
| KDN-32.01 | [wipeVideoLinearly.ck](KDN-32/wipeVideoLinearly.ck) |
| KDN-32.02 | [wipeVideoRadially.ck](KDN-32/wipeVideoRadially.ck) |
| KDN-32.03 | [wipeVideoWithDiamond.ck](KDN-32/wipeVideoWithDiamond.ck) |
| KDN-32.04 | [setVideoWipeDirection.ck](KDN-32/setVideoWipeDirection.ck) |

## KDN-33

| Capability | Example |
| --- | --- |
| KDN-33.01 | [transitionVideoByLuminance.ck](KDN-33/transitionVideoByLuminance.ck) |
| KDN-33.02 | [useCustomVideoTransitionMask.ck](KDN-33/useCustomVideoTransitionMask.ck) |
| KDN-33.03 | [blendVideoWithGrayscaleMask.ck](KDN-33/blendVideoWithGrayscaleMask.ck) |
| KDN-33.04 | [animateVideoTransitionMask.ck](KDN-33/animateVideoTransitionMask.ck) |
| KDN-33.05 | [mapMaskedVideoToMesh.ck](KDN-33/mapMaskedVideoToMesh.ck) |
| KDN-33.06 | [mapTwoVideoFramesToMeshes.ck](KDN-33/mapTwoVideoFramesToMeshes.ck) |

## KDN-34

| Capability | Example |
| --- | --- |
| KDN-34.01 | [crossfadeTransparentVideo.ck](KDN-34/crossfadeTransparentVideo.ck) |
| KDN-34.02 | [overlayTranslucentVideo.ck](KDN-34/overlayTranslucentVideo.ck) |

## KDN-35

| Capability | Example |
| --- | --- |
| KDN-35.01 | [blendVideoByAddition.ck](KDN-35/blendVideoByAddition.ck) |
| KDN-35.02 | [blendVideoBySubtraction.ck](KDN-35/blendVideoBySubtraction.ck) |
| KDN-35.03 | [multiplyVideoFrames.ck](KDN-35/multiplyVideoFrames.ck) |
| KDN-35.04 | [screenVideoFrames.ck](KDN-35/screenVideoFrames.ck) |
| KDN-35.05 | [blendVideoOverlayMode.ck](KDN-35/blendVideoOverlayMode.ck) |
| KDN-35.06 | [blendVideoByDifference.ck](KDN-35/blendVideoByDifference.ck) |

## KDN-36

| Capability | Example |
| --- | --- |
| KDN-36.01 | [resizeVideoOverlaySource.ck](KDN-36/resizeVideoOverlaySource.ck) |
| KDN-36.02 | [positionVideoOverlay.ck](KDN-36/positionVideoOverlay.ck) |

## KDN-37

| Capability | Example |
| --- | --- |
| KDN-37.01 | [translateVideoFrame.ck](KDN-37/translateVideoFrame.ck) |
| KDN-37.02 | [rotateVideoFrame.ck](KDN-37/rotateVideoFrame.ck) |
| KDN-37.03 | [zoomVideoFrame.ck](KDN-37/zoomVideoFrame.ck) |
| KDN-37.04 | [animateVideoFrameTransform.ck](KDN-37/animateVideoFrameTransform.ck) |

## KDN-38

| Capability | Example |
| --- | --- |
| KDN-38.01 | [associateVideoTransitionSources.ck](KDN-38/associateVideoTransitionSources.ck) |
| KDN-38.02 | [orderVideoCompositeTracks.ck](KDN-38/orderVideoCompositeTracks.ck) |
| KDN-38.03 | [compositeOverlappingVideoTracks.ck](KDN-38/compositeOverlappingVideoTracks.ck) |

## KDN-39

| Capability | Example |
| --- | --- |
| KDN-39.01 | [brightenVideoFrame.ck](KDN-39/brightenVideoFrame.ck) |
| KDN-39.02 | [changeVideoFrameContrast.ck](KDN-39/changeVideoFrameContrast.ck) |
| KDN-39.03 | [changeVideoFrameExposure.ck](KDN-39/changeVideoFrameExposure.ck) |
| KDN-39.04 | [changeVideoFrameGamma.ck](KDN-39/changeVideoFrameGamma.ck) |
| KDN-39.05 | [setVideoFrameLevels.ck](KDN-39/setVideoFrameLevels.ck) |

## KDN-40

| Capability | Example |
| --- | --- |
| KDN-40.01 | [warmVideoFrame.ck](KDN-40/warmVideoFrame.ck) |
| KDN-40.02 | [tintVideoFrame.ck](KDN-40/tintVideoFrame.ck) |
| KDN-40.03 | [balanceVideoFrameWhite.ck](KDN-40/balanceVideoFrameWhite.ck) |

## KDN-41

| Capability | Example |
| --- | --- |
| KDN-41.01 | [rotateVideoFrameHue.ck](KDN-41/rotateVideoFrameHue.ck) |
| KDN-41.02 | [saturateVideoFrame.ck](KDN-41/saturateVideoFrame.ck) |
| KDN-41.03 | [boostVideoFrameVibrance.ck](KDN-41/boostVideoFrameVibrance.ck) |
| KDN-41.04 | [desaturateVideoFrame.ck](KDN-41/desaturateVideoFrame.ck) |

## KDN-42

| Capability | Example |
| --- | --- |
| KDN-42.01 | [applyVideoRgbCurve.ck](KDN-42/applyVideoRgbCurve.ck) |
| KDN-42.02 | [applyVideoChannelCurves.ck](KDN-42/applyVideoChannelCurves.ck) |

## KDN-43

| Capability | Example |
| --- | --- |
| KDN-43.01 | [liftVideoShadows.ck](KDN-43/liftVideoShadows.ck) |
| KDN-43.02 | [liftVideoMidtones.ck](KDN-43/liftVideoMidtones.ck) |
| KDN-43.03 | [liftVideoHighlights.ck](KDN-43/liftVideoHighlights.ck) |
| KDN-43.04 | [gradeVideoLiftGammaGain.ck](KDN-43/gradeVideoLiftGammaGain.ck) |

## KDN-44

| Capability | Example |
| --- | --- |
| KDN-44.01 | [applyVideoLookupTable.ck](KDN-44/applyVideoLookupTable.ck) |
| KDN-44.02 | [applyMaskedVideo3dLut.ck](KDN-44/applyMaskedVideo3dLut.ck) |
| KDN-44.03 | [loadVideoCubeLut.ck](KDN-44/loadVideoCubeLut.ck) |
| KDN-44.04 | [loadVideo3dlLut.ck](KDN-44/loadVideo3dlLut.ck) |
| KDN-44.05 | [loadVideoDatLut.ck](KDN-44/loadVideoDatLut.ck) |
| KDN-44.06 | [loadVideoM3dLut.ck](KDN-44/loadVideoM3dLut.ck) |

## KDN-45

| Capability | Example |
| --- | --- |
| KDN-45.01 | [replaceVideoColorRange.ck](KDN-45/replaceVideoColorRange.ck) |
| KDN-45.02 | [correctVideoColorWithMask.ck](KDN-45/correctVideoColorWithMask.ck) |

## KDN-46

| Capability | Example |
| --- | --- |
| KDN-46.01 | [convertVideoColorComponents.ck](KDN-46/convertVideoColorComponents.ck) |
| KDN-46.02 | [expandRestrictedVideoRange.ck](KDN-46/expandRestrictedVideoRange.ck) |
| KDN-46.03 | [convertVideoTransferCurve.ck](KDN-46/convertVideoTransferCurve.ck) |
| KDN-46.04 | [convertVideoSdrProfile.ck](KDN-46/convertVideoSdrProfile.ck) |

## KDN-47

| Capability | Example |
| --- | --- |
| KDN-47.01 | [blurVideoGaussian.ck](KDN-47/blurVideoGaussian.ck) |
| KDN-47.02 | [blurVideoBox.ck](KDN-47/blurVideoBox.ck) |
| KDN-47.03 | [filterVideoMedian.ck](KDN-47/filterVideoMedian.ck) |
| KDN-47.04 | [blurVideoDirectionally.ck](KDN-47/blurVideoDirectionally.ck) |
| KDN-47.05 | [blurVideoSelectively.ck](KDN-47/blurVideoSelectively.ck) |

## KDN-48

| Capability | Example |
| --- | --- |
| KDN-48.01 | [sharpenVideoFrame.ck](KDN-48/sharpenVideoFrame.ck) |
| KDN-48.02 | [applyVideoUnsharpMask.ck](KDN-48/applyVideoUnsharpMask.ck) |
| KDN-48.03 | [extractVideoHighFrequencyDetail.ck](KDN-48/extractVideoHighFrequencyDetail.ck) |

## KDN-49

| Capability | Example |
| --- | --- |
| KDN-49.01 | [addVideoGrain.ck](KDN-49/addVideoGrain.ck) |
| KDN-49.02 | [addVideoRandomNoise.ck](KDN-49/addVideoRandomNoise.ck) |
| KDN-49.03 | [denoiseVideoFrame.ck](KDN-49/denoiseVideoFrame.ck) |

## KDN-50

| Capability | Example |
| --- | --- |
| KDN-50.01 | [vignetteVideoFrame.ck](KDN-50/vignetteVideoFrame.ck) |
| KDN-50.02 | [bloomVideoHighlights.ck](KDN-50/bloomVideoHighlights.ck) |
| KDN-50.03 | [addVideoLensFlare.ck](KDN-50/addVideoLensFlare.ck) |
| KDN-50.04 | [offsetVideoColorChannels.ck](KDN-50/offsetVideoColorChannels.ck) |

## KDN-51

| Capability | Example |
| --- | --- |
| KDN-51.01 | [scaleVideoAroundCenter.ck](KDN-51/scaleVideoAroundCenter.ck) |
| KDN-51.02 | [rotateVideoAroundCenter.ck](KDN-51/rotateVideoAroundCenter.ck) |
| KDN-51.03 | [translateVideoWithOffsets.ck](KDN-51/translateVideoWithOffsets.ck) |
| KDN-51.04 | [reflectVideoHorizontally.ck](KDN-51/reflectVideoHorizontally.ck) |
| KDN-51.05 | [cropVideoFrame.ck](KDN-51/cropVideoFrame.ck) |
| KDN-51.06 | [warpVideoPerspective.ck](KDN-51/warpVideoPerspective.ck) |

## KDN-52

| Capability | Example |
| --- | --- |
| KDN-52.01 | [waveVideoFrame.ck](KDN-52/waveVideoFrame.ck) |
| KDN-52.02 | [rippleVideoFrame.ck](KDN-52/rippleVideoFrame.ck) |
| KDN-52.03 | [deformVideoFrame.ck](KDN-52/deformVideoFrame.ck) |
| KDN-52.04 | [displaceVideoFramePixels.ck](KDN-52/displaceVideoFramePixels.ck) |

## KDN-53

| Capability | Example |
| --- | --- |
| KDN-53.01 | [posterizeVideoFrame.ck](KDN-53/posterizeVideoFrame.ck) |
| KDN-53.02 | [cartoonVideoFrame.ck](KDN-53/cartoonVideoFrame.ck) |
| KDN-53.03 | [pixelateVideoFrame.ck](KDN-53/pixelateVideoFrame.ck) |
| KDN-53.04 | [tintVideoSepia.ck](KDN-53/tintVideoSepia.ck) |
| KDN-53.05 | [embossVideoFrame.ck](KDN-53/embossVideoFrame.ck) |
| KDN-53.06 | [detectVideoFrameEdges.ck](KDN-53/detectVideoFrameEdges.ck) |

## KDN-54

| Capability | Example |
| --- | --- |
| KDN-54.01 | [trailVideoFrames.ck](KDN-54/trailVideoFrames.ck) |
| KDN-54.02 | [persistVideoFrames.ck](KDN-54/persistVideoFrames.ck) |
| KDN-54.03 | [strobeVideoFrames.ck](KDN-54/strobeVideoFrames.ck) |
| KDN-54.04 | [blendVideoFrameHistory.ck](KDN-54/blendVideoFrameHistory.ck) |

## KDN-55

| Capability | Example |
| --- | --- |
| KDN-55.01 | [reconstructVideoScanlines.ck](KDN-55/reconstructVideoScanlines.ck) |
| KDN-55.02 | [stabilizeVideoTranslation.ck](KDN-55/stabilizeVideoTranslation.ck) |
| KDN-55.03 | [deflickerVideoFrames.ck](KDN-55/deflickerVideoFrames.ck) |

## KDN-57

| Capability | Example |
| --- | --- |
| KDN-57.01 | [keyVideoGreenScreen.ck](KDN-57/keyVideoGreenScreen.ck) |

## KDN-58

| Capability | Example |
| --- | --- |
| KDN-58.01 | [keyVideoByLuminance.ck](KDN-58/keyVideoByLuminance.ck) |

## KDN-59

| Capability | Example |
| --- | --- |
| KDN-59.01 | [maskVideoWithRectangle.ck](KDN-59/maskVideoWithRectangle.ck) |
| KDN-59.02 | [maskVideoWithEllipse.ck](KDN-59/maskVideoWithEllipse.ck) |
| KDN-59.03 | [maskVideoWithPolygon.ck](KDN-59/maskVideoWithPolygon.ck) |
| KDN-59.04 | [maskVideoWithCustomCoverage.ck](KDN-59/maskVideoWithCustomCoverage.ck) |

## KDN-60

| Capability | Example |
| --- | --- |
| KDN-60.01 | [animateVectorVideoMatte.ck](KDN-60/animateVectorVideoMatte.ck) |

## KDN-61

| Capability | Example |
| --- | --- |
| KDN-61.01 | [detectVideoRegionMotion.ck](KDN-61/detectVideoRegionMotion.ck) |
| KDN-61.02 | [trackVideoRegionAcrossFrames.ck](KDN-61/trackVideoRegionAcrossFrames.ck) |

## KDN-63

| Capability | Example |
| --- | --- |
| KDN-63.01 | [limitVideoEffectToMask.ck](KDN-63/limitVideoEffectToMask.ck) |

## KDN-64

| Capability | Example |
| --- | --- |
| KDN-64.01 | [renderVideoTitleText.ck](KDN-64/renderVideoTitleText.ck) |
| KDN-64.02 | [positionVideoTitleText.ck](KDN-64/positionVideoTitleText.ck) |
| KDN-64.03 | [chooseVideoTitleFont.ck](KDN-64/chooseVideoTitleFont.ck) |
| KDN-64.04 | [formatVideoTitleText.ck](KDN-64/formatVideoTitleText.ck) |

## KDN-65

| Capability | Example |
| --- | --- |
| KDN-65.01 | [addVideoTitleShape.ck](KDN-65/addVideoTitleShape.ck) |
| KDN-65.02 | [addVideoTitleBackground.ck](KDN-65/addVideoTitleBackground.ck) |
| KDN-65.03 | [gradientVideoTitleGraphic.ck](KDN-65/gradientVideoTitleGraphic.ck) |
| KDN-65.04 | [strokeVideoTitleGraphic.ck](KDN-65/strokeVideoTitleGraphic.ck) |
| KDN-65.05 | [shadowVideoTitleGraphic.ck](KDN-65/shadowVideoTitleGraphic.ck) |

## KDN-66

| Capability | Example |
| --- | --- |
| KDN-66.01 | [scrollVideoTitleGraphic.ck](KDN-66/scrollVideoTitleGraphic.ck) |
| KDN-66.02 | [transformVideoTitleOverTime.ck](KDN-66/transformVideoTitleOverTime.ck) |
| KDN-66.03 | [fadeVideoTitleOverlay.ck](KDN-66/fadeVideoTitleOverlay.ck) |
| KDN-66.04 | [animateVideoTitleOpacityCurve.ck](KDN-66/animateVideoTitleOpacityCurve.ck) |

## KDN-68

| Capability | Example |
| --- | --- |
| KDN-68.01 | [timeVideoCaptionInterval.ck](KDN-68/timeVideoCaptionInterval.ck) |
| KDN-68.02 | [renderVideoCaptionText.ck](KDN-68/renderVideoCaptionText.ck) |
| KDN-68.03 | [styleVideoCaptionText.ck](KDN-68/styleVideoCaptionText.ck) |
| KDN-68.04 | [positionVideoCaptionCue.ck](KDN-68/positionVideoCaptionCue.ck) |
| KDN-68.05 | [layerVideoCaptionCues.ck](KDN-68/layerVideoCaptionCues.ck) |

## KDN-69

| Capability | Example |
| --- | --- |
| KDN-69.01 | [readVideoSrtCaption.ck](KDN-69/readVideoSrtCaption.ck) |
| KDN-69.02 | [readVideoAssCaption.ck](KDN-69/readVideoAssCaption.ck) |
| KDN-69.03 | [readVideoVttCaption.ck](KDN-69/readVideoVttCaption.ck) |
| KDN-69.04 | [extractEmbeddedVideoCaptions.ck](KDN-69/extractEmbeddedVideoCaptions.ck) |
| KDN-69.05 | [convertVideoCaptionsWithLossReport.ck](KDN-69/convertVideoCaptionsWithLossReport.ck) |

## KDN-74

| Capability | Example |
| --- | --- |
| KDN-74.01 | [generateVideoColorBars.ck](KDN-74/generateVideoColorBars.ck) |
| KDN-74.02 | [generateSeededVideoNoise.ck](KDN-74/generateSeededVideoNoise.ck) |
| KDN-74.03 | [generateUniformVideoFrame.ck](KDN-74/generateUniformVideoFrame.ck) |

## KDN-75

| Capability | Example |
| --- | --- |
| KDN-75.01 | [formatVideoFrameCounter.ck](KDN-75/formatVideoFrameCounter.ck) |
| KDN-75.02 | [formatVideoCountdown.ck](KDN-75/formatVideoCountdown.ck) |
| KDN-75.03 | [overlayVideoFrameNumber.ck](KDN-75/overlayVideoFrameNumber.ck) |
| KDN-75.04 | [formatVideoDropFrameTimecode.ck](KDN-75/formatVideoDropFrameTimecode.ck) |

## KDN-77

| Capability | Example |
| --- | --- |
| KDN-77.01 | [setVideoAudioGain.ck](KDN-77/setVideoAudioGain.ck) |
| KDN-77.02 | [normalizeVideoAudio.ck](KDN-77/normalizeVideoAudio.ck) |
| KDN-77.03 | [fadeVideoAudio.ck](KDN-77/fadeVideoAudio.ck) |

## KDN-78

| Capability | Example |
| --- | --- |
| KDN-78.01 | [compressVideoAudio.ck](KDN-78/compressVideoAudio.ck) |
| KDN-78.02 | [limitVideoAudio.ck](KDN-78/limitVideoAudio.ck) |
| KDN-78.03 | [gateVideoAudio.ck](KDN-78/gateVideoAudio.ck) |

## KDN-79

| Capability | Example |
| --- | --- |
| KDN-79.01 | [equalizeVideoSoundtrack.ck](KDN-79/equalizeVideoSoundtrack.ck) |
| KDN-79.02 | [filterVideoSoundtrack.ck](KDN-79/filterVideoSoundtrack.ck) |

## KDN-80

| Capability | Example |
| --- | --- |
| KDN-80.01 | [reverbVideoSoundtrack.ck](KDN-80/reverbVideoSoundtrack.ck) |
| KDN-80.02 | [echoVideoSoundtrack.ck](KDN-80/echoVideoSoundtrack.ck) |
| KDN-80.03 | [delayVideoSoundtrack.ck](KDN-80/delayVideoSoundtrack.ck) |
| KDN-80.04 | [modulateVideoSoundtrack.ck](KDN-80/modulateVideoSoundtrack.ck) |

## KDN-81

| Capability | Example |
| --- | --- |
| KDN-81.01 | [panVideoSoundtrack.ck](KDN-81/panVideoSoundtrack.ck) |
| KDN-81.02 | [balanceVideoSoundtrack.ck](KDN-81/balanceVideoSoundtrack.ck) |
| KDN-81.03 | [setVideoStereoWidth.ck](KDN-81/setVideoStereoWidth.ck) |
| KDN-81.04 | [spatializeVideoAudioBinaurally.ck](KDN-81/spatializeVideoAudioBinaurally.ck) |

## KDN-82

| Capability | Example |
| --- | --- |
| KDN-82.01 | [extractVideoAudioChannel.ck](KDN-82/extractVideoAudioChannel.ck) |
| KDN-82.02 | [remapVideoAudioChannels.ck](KDN-82/remapVideoAudioChannels.ck) |
| KDN-82.03 | [duplicateVideoAudioChannel.ck](KDN-82/duplicateVideoAudioChannel.ck) |
| KDN-82.04 | [convertVideoAudioChannelCount.ck](KDN-82/convertVideoAudioChannelCount.ck) |

## KDN-83

| Capability | Example |
| --- | --- |
| KDN-83.01 | [exportEntireVideoTimeline.ck](KDN-83/exportEntireVideoTimeline.ck) |
| KDN-83.02 | [exportPartialVideoTimeline.ck](KDN-83/exportPartialVideoTimeline.ck) |

## KDN-84

| Capability | Example |
| --- | --- |
| KDN-84.01 | [renderMultipleVideoIntervals.ck](KDN-84/renderMultipleVideoIntervals.ck) |
| KDN-84.02 | [exportIndependentVideoSequences.ck](KDN-84/exportIndependentVideoSequences.ck) |

## KDN-85

| Capability | Example |
| --- | --- |
| KDN-85.01 | [chooseVideoCodec.ck](KDN-85/chooseVideoCodec.ck) |
| KDN-85.02 | [chooseVideoContainer.ck](KDN-85/chooseVideoContainer.ck) |
| KDN-85.03 | [setVideoExportResolution.ck](KDN-85/setVideoExportResolution.ck) |
| KDN-85.04 | [setVideoCrf.ck](KDN-85/setVideoCrf.ck) |
| KDN-85.05 | [setVideoBitrate.ck](KDN-85/setVideoBitrate.ck) |

## KDN-86

| Capability | Example |
| --- | --- |
| KDN-86.01 | [encodeVideoTwoPass.ck](KDN-86/encodeVideoTwoPass.ck) |
| KDN-86.03 | [setVideoEncoderThreads.ck](KDN-86/setVideoEncoderThreads.ck) |

## KDN-87

| Capability | Example |
| --- | --- |
| KDN-87.01 | [exportSeparateVideoAudio.ck](KDN-87/exportSeparateVideoAudio.ck) |
| KDN-87.02 | [exportVideoWithoutAudio.ck](KDN-87/exportVideoWithoutAudio.ck) |
| KDN-87.03 | [exportSubtitleSidecar.ck](KDN-87/exportSubtitleSidecar.ck) |
| KDN-87.04 | [exportCombinedVideoAudio.ck](KDN-87/exportCombinedVideoAudio.ck) |

## KDN-88

| Capability | Example |
| --- | --- |
| KDN-88.01 | [exportVideoFrames.ck](KDN-88/exportVideoFrames.ck) |
| KDN-88.02 | [exportTransparentVideoFrame.ck](KDN-88/exportTransparentVideoFrame.ck) |
| KDN-88.03 | [numberExportedVideoFrames.ck](KDN-88/numberExportedVideoFrames.ck) |

## KDN-90

| Capability | Example |
| --- | --- |
| KDN-90.01 | [reorderVideoEffects.ck](KDN-90/reorderVideoEffects.ck) |
| KDN-90.02 | [toggleVideoEffect.ck](KDN-90/toggleVideoEffect.ck) |
| KDN-90.03 | [bypassVideoChain.ck](KDN-90/bypassVideoChain.ck) |
| KDN-90.04 | [chainVideoEffects.ck](KDN-90/chainVideoEffects.ck) |

## KDN-91

| Capability | Example |
| --- | --- |
| KDN-91.01 | [keyframeVideoEffect.ck](KDN-91/keyframeVideoEffect.ck) |
| KDN-91.02 | [interpolateVideoEffectParameter.ck](KDN-91/interpolateVideoEffectParameter.ck) |

## KDN-93

| Capability | Example |
| --- | --- |
| KDN-93.01 | [cacheProcessedVideoFrame.ck](KDN-93/cacheProcessedVideoFrame.ck) |
| KDN-93.02 | [reuseCachedVideoFrame.ck](KDN-93/reuseCachedVideoFrame.ck) |

## KDN-94

| Capability | Example |
| --- | --- |
| KDN-94.03 | [backupVideoFile.ck](KDN-94/backupVideoFile.ck) |
| KDN-94.04 | [restoreVideoBackup.ck](KDN-94/restoreVideoBackup.ck) |

## KDN-95

| Capability | Example |
| --- | --- |
| KDN-95.01 | [queueVideoRenders.ck](KDN-95/queueVideoRenders.ck) |
| KDN-95.02 | [generateVideoRenderJobs.ck](KDN-95/generateVideoRenderJobs.ck) |
| KDN-95.03 | [transcodeVideoFilesInBatch.ck](KDN-95/transcodeVideoFilesInBatch.ck) |

## MXML-01

| Capability | Example |
| --- | --- |
| MXML-01.01 | [createMusicScore.ck](MXML-01/createMusicScore.ck) |
| MXML-01.02 | [groupScoreParts.ck](MXML-01/groupScoreParts.ck) |
| MXML-01.03 | [addScoreParts.ck](MXML-01/addScoreParts.ck) |
| MXML-01.04 | [addScoreMeasures.ck](MXML-01/addScoreMeasures.ck) |
| MXML-01.05 | [organizeScoreVoices.ck](MXML-01/organizeScoreVoices.ck) |
| MXML-01.06 | [assignScoreStaffInstrument.ck](MXML-01/assignScoreStaffInstrument.ck) |

## MXML-02

| Capability | Example |
| --- | --- |
| MXML-02.01 | [setScorePitch.ck](MXML-02/setScorePitch.ck) |
| MXML-02.02 | [shiftScoreOctave.ck](MXML-02/shiftScoreOctave.ck) |
| MXML-02.03 | [setScoreAccidental.ck](MXML-02/setScoreAccidental.ck) |
| MXML-02.04 | [addRationalScoreDurations.ck](MXML-02/addRationalScoreDurations.ck) |
| MXML-02.05 | [insertScoreRest.ck](MXML-02/insertScoreRest.ck) |

## MXML-03

| Capability | Example |
| --- | --- |
| MXML-03.01 | [buildScoreChord.ck](MXML-03/buildScoreChord.ck) |
| MXML-03.02 | [alignSimultaneousScoreNotes.ck](MXML-03/alignSimultaneousScoreNotes.ck) |
| MXML-03.03 | [writeIndependentScoreVoices.ck](MXML-03/writeIndependentScoreVoices.ck) |

## MXML-04

| Capability | Example |
| --- | --- |
| MXML-04.01 | [setScoreMeter.ck](MXML-04/setScoreMeter.ck) |
| MXML-04.02 | [dotScoreRhythm.ck](MXML-04/dotScoreRhythm.ck) |
| MXML-04.03 | [notateScoreTuplet.ck](MXML-04/notateScoreTuplet.ck) |
| MXML-04.04 | [setNotatedScoreRhythm.ck](MXML-04/setNotatedScoreRhythm.ck) |

## MXML-05

| Capability | Example |
| --- | --- |
| MXML-05.01 | [setScoreKeySignature.ck](MXML-05/setScoreKeySignature.ck) |
| MXML-05.02 | [assignScoreClefs.ck](MXML-05/assignScoreClefs.ck) |
| MXML-05.03 | [transposeScoreStaff.ck](MXML-05/transposeScoreStaff.ck) |

## MXML-06

| Capability | Example |
| --- | --- |
| MXML-06.01 | [setScoreTempo.ck](MXML-06/setScoreTempo.ck) |
| MXML-06.02 | [mapScoreTempoChanges.ck](MXML-06/mapScoreTempoChanges.ck) |
| MXML-06.03 | [markScoreRubato.ck](MXML-06/markScoreRubato.ck) |

## MXML-07

| Capability | Example |
| --- | --- |
| MXML-07.01 | [markScoreDynamics.ck](MXML-07/markScoreDynamics.ck) |
| MXML-07.02 | [markScoreArticulation.ck](MXML-07/markScoreArticulation.ck) |
| MXML-07.03 | [markScoreOrnament.ck](MXML-07/markScoreOrnament.ck) |

## MXML-08

| Capability | Example |
| --- | --- |
| MXML-08.01 | [tieScoreNotes.ck](MXML-08/tieScoreNotes.ck) |
| MXML-08.02 | [slurScorePhrase.ck](MXML-08/slurScorePhrase.ck) |

## MXML-09

| Capability | Example |
| --- | --- |
| MXML-09.01 | [repeatScoreMeasures.ck](MXML-09/repeatScoreMeasures.ck) |
| MXML-09.02 | [setAlternateScoreEndings.ck](MXML-09/setAlternateScoreEndings.ck) |
| MXML-09.03 | [markScoreCoda.ck](MXML-09/markScoreCoda.ck) |
| MXML-09.04 | [markScoreSegno.ck](MXML-09/markScoreSegno.ck) |

## MXML-10

| Capability | Example |
| --- | --- |
| MXML-10.01 | [addScoreLyricSyllable.ck](MXML-10/addScoreLyricSyllable.ck) |
| MXML-10.02 | [annotateScoreChordSymbol.ck](MXML-10/annotateScoreChordSymbol.ck) |
| MXML-10.03 | [addScoreTextDirection.ck](MXML-10/addScoreTextDirection.ck) |

## MXML-11

| Capability | Example |
| --- | --- |
| MXML-11.01 | [insertScoreElement.ck](MXML-11/insertScoreElement.ck) |
| MXML-11.02 | [replaceScoreNote.ck](MXML-11/replaceScoreNote.ck) |
| MXML-11.03 | [queryScoreNote.ck](MXML-11/queryScoreNote.ck) |
| MXML-11.04 | [removeScoreNote.ck](MXML-11/removeScoreNote.ck) |

## MXML-C

| Capability | Example |
| --- | --- |
| MXML-C01 | [importMidiNoteDurations.ck](MXML-C/importMidiNoteDurations.ck) |
| MXML-C02 | [inferScoreRestsFromMidi.ck](MXML-C/inferScoreRestsFromMidi.ck) |
| MXML-C03 | [splitMidiIntoScoreMeasures.ck](MXML-C/splitMidiIntoScoreMeasures.ck) |
| MXML-C04 | [inferScoreChordsFromMidi.ck](MXML-C/inferScoreChordsFromMidi.ck) |
| MXML-C05 | [inferScoreVoicesFromMidi.ck](MXML-C/inferScoreVoicesFromMidi.ck) |
| MXML-C06 | [quantizeMidiForNotation.ck](MXML-C/quantizeMidiForNotation.ck) |
| MXML-C07 | [importMidiKeySignature.ck](MXML-C/importMidiKeySignature.ck) |
| MXML-C08 | [importMidiChannelInstrument.ck](MXML-C/importMidiChannelInstrument.ck) |
| MXML-C09 | [importMidiTempoMeter.ck](MXML-C/importMidiTempoMeter.ck) |
| MXML-C10 | [importMidiVelocity.ck](MXML-C/importMidiVelocity.ck) |
| MXML-C11 | [importMidiPedalController.ck](MXML-C/importMidiPedalController.ck) |
| MXML-C12 | [exportMidiNotePairs.ck](MXML-C/exportMidiNotePairs.ck) |
| MXML-C13 | [convertScoreDurationToTicks.ck](MXML-C/convertScoreDurationToTicks.ck) |
| MXML-C14 | [mergeScoreTiesInMidi.ck](MXML-C/mergeScoreTiesInMidi.ck) |
| MXML-C15 | [exportScoreDynamicsToMidi.ck](MXML-C/exportScoreDynamicsToMidi.ck) |
| MXML-C16 | [gateMidiScoreArticulation.ck](MXML-C/gateMidiScoreArticulation.ck) |
| MXML-C17 | [expandScoreOrnamentToMidi.ck](MXML-C/expandScoreOrnamentToMidi.ck) |
| MXML-C18 | [expandScoreRepeatsForMidi.ck](MXML-C/expandScoreRepeatsForMidi.ck) |
| MXML-C19 | [exportScoreConductorEvents.ck](MXML-C/exportScoreConductorEvents.ck) |
| MXML-C20 | [exportScoreMidiInstrument.ck](MXML-C/exportScoreMidiInstrument.ck) |
| MXML-C21 | [exportScoreMidiController.ck](MXML-C/exportScoreMidiController.ck) |
| MXML-C22 | [scheduleScoreInChucK.ck](MXML-C/scheduleScoreInChucK.ck) |
| MXML-C24 | [customizeScoreMidiPolicy.ck](MXML-C/customizeScoreMidiPolicy.ck) |

## MXML-IO

| Capability | Example |
| --- | --- |
| MXML-IO.01 | [importMusicXml.ck](MXML-IO/importMusicXml.ck) |
| MXML-IO.02 | [exportMusicXml.ck](MXML-IO/exportMusicXml.ck) |
| MXML-IO.03 | [importCompressedMusicXml.ck](MXML-IO/importCompressedMusicXml.ck) |
| MXML-IO.04 | [exportCompressedMusicXml.ck](MXML-IO/exportCompressedMusicXml.ck) |
| MXML-IO.05 | [convertMusicXmlOrientation.ck](MXML-IO/convertMusicXmlOrientation.ck) |
| MXML-IO.06 | [parseMusicXmlInMemory.ck](MXML-IO/parseMusicXmlInMemory.ck) |
| MXML-IO.07 | [exchangeMusicXmlTitles.ck](MXML-IO/exchangeMusicXmlTitles.ck) |
| MXML-IO.08 | [validateMusicXmlPitch.ck](MXML-IO/validateMusicXmlPitch.ck) |
| MXML-IO.09 | [reportMusicConversionLoss.ck](MXML-IO/reportMusicConversionLoss.ck) |

## SCR-01

| Capability | Example |
| --- | --- |
| SCR-01.01 | [createTextFolio.ck](SCR-01/createTextFolio.ck) |
| SCR-01.02 | [loadNativeFolio.ck](SCR-01/loadNativeFolio.ck) |
| SCR-01.03 | [saveNativeFolio.ck](SCR-01/saveNativeFolio.ck) |
| SCR-01.04 | [duplicateTextFolio.ck](SCR-01/duplicateTextFolio.ck) |

## SCR-02

| Capability | Example |
| --- | --- |
| SCR-02.01 | [insertFolioPage.ck](SCR-02/insertFolioPage.ck) |
| SCR-02.02 | [removeFolioPage.ck](SCR-02/removeFolioPage.ck) |
| SCR-02.03 | [duplicateFolioPage.ck](SCR-02/duplicateFolioPage.ck) |
| SCR-02.04 | [moveFolioPage.ck](SCR-02/moveFolioPage.ck) |

## SCR-03

| Capability | Example |
| --- | --- |
| SCR-03.01 | [useFolioPaperFormat.ck](SCR-03/useFolioPaperFormat.ck) |
| SCR-03.02 | [setCustomFolioPaper.ck](SCR-03/setCustomFolioPaper.ck) |
| SCR-03.03 | [orientFolioPaper.ck](SCR-03/orientFolioPaper.ck) |
| SCR-03.04 | [convertFolioPhysicalUnits.ck](SCR-03/convertFolioPhysicalUnits.ck) |

## SCR-04

| Capability | Example |
| --- | --- |
| SCR-04.01 | [renderSingleFolioPage.ck](SCR-04/renderSingleFolioPage.ck) |
| SCR-04.02 | [renderFacingFolioPages.ck](SCR-04/renderFacingFolioPages.ck) |
| SCR-04.03 | [writeMultipageFolio.ck](SCR-04/writeMultipageFolio.ck) |

## SCR-05

| Capability | Example |
| --- | --- |
| SCR-05.01 | [repeatFolioPageFurniture.ck](SCR-05/repeatFolioPageFurniture.ck) |
| SCR-05.02 | [addFolioRunningHeader.ck](SCR-05/addFolioRunningHeader.ck) |
| SCR-05.03 | [addFolioRunningFooter.ck](SCR-05/addFolioRunningFooter.ck) |
| SCR-05.04 | [applyFolioPageTemplate.ck](SCR-05/applyFolioPageTemplate.ck) |

## SCR-06

| Capability | Example |
| --- | --- |
| SCR-06.01 | [restartFolioPageNumbering.ck](SCR-06/restartFolioPageNumbering.ck) |
| SCR-06.02 | [prefixFolioPageLabels.ck](SCR-06/prefixFolioPageLabels.ck) |
| SCR-06.03 | [divideFolioIntoSections.ck](SCR-06/divideFolioIntoSections.ck) |

## SCR-07

| Capability | Example |
| --- | --- |
| SCR-07.01 | [reorderFolioLayers.ck](SCR-07/reorderFolioLayers.ck) |
| SCR-07.02 | [hideFolioLayer.ck](SCR-07/hideFolioLayer.ck) |
| SCR-07.03 | [makeFolioLayerNonprinting.ck](SCR-07/makeFolioLayerNonprinting.ck) |
| SCR-07.04 | [setFolioLayerOpacity.ck](SCR-07/setFolioLayerOpacity.ck) |
| SCR-07.05 | [blendFolioLayers.ck](SCR-07/blendFolioLayers.ck) |

## SCR-08

| Capability | Example |
| --- | --- |
| SCR-08.01 | [positionFolioFrame.ck](SCR-08/positionFolioFrame.ck) |
| SCR-08.02 | [resizeFolioFrame.ck](SCR-08/resizeFolioFrame.ck) |
| SCR-08.03 | [shapeFolioFrame.ck](SCR-08/shapeFolioFrame.ck) |
| SCR-08.04 | [rotateFolioFrame.ck](SCR-08/rotateFolioFrame.ck) |
| SCR-08.05 | [attachFolioFrameContent.ck](SCR-08/attachFolioFrameContent.ck) |

## SCR-09

| Capability | Example |
| --- | --- |
| SCR-09.01 | [attachFolioRasterImage.ck](SCR-09/attachFolioRasterImage.ck) |
| SCR-09.02 | [attachFolioVectorImage.ck](SCR-09/attachFolioVectorImage.ck) |

## SCR-10

| Capability | Example |
| --- | --- |
| SCR-10.01 | [padFolioTextFrame.ck](SCR-10/padFolioTextFrame.ck) |
| SCR-10.02 | [setFolioOuterMargins.ck](SCR-10/setFolioOuterMargins.ck) |
| SCR-10.03 | [spaceFolioFrameContents.ck](SCR-10/spaceFolioFrameContents.ck) |
| SCR-10.04 | [indentFolioParagraph.ck](SCR-10/indentFolioParagraph.ck) |

## SCR-11

| Capability | Example |
| --- | --- |
| SCR-11.01 | [setFolioColumnCount.ck](SCR-11/setFolioColumnCount.ck) |
| SCR-11.02 | [sizeFolioColumns.ck](SCR-11/sizeFolioColumns.ck) |
| SCR-11.03 | [spaceFolioColumns.ck](SCR-11/spaceFolioColumns.ck) |
| SCR-11.04 | [flowTextAcrossFolioColumns.ck](SCR-11/flowTextAcrossFolioColumns.ck) |

## SCR-12

| Capability | Example |
| --- | --- |
| SCR-12.01 | [makeFolioGeometryGrid.ck](SCR-12/makeFolioGeometryGrid.ck) |
| SCR-12.02 | [makeFolioTypeGrid.ck](SCR-12/makeFolioTypeGrid.ck) |
| SCR-12.03 | [snapFolioTextBaselines.ck](SCR-12/snapFolioTextBaselines.ck) |

## SCR-13

| Capability | Example |
| --- | --- |
| SCR-13.01 | [placeFolioGuide.ck](SCR-13/placeFolioGuide.ck) |
| SCR-13.02 | [alignFolioObjectToGuide.ck](SCR-13/alignFolioObjectToGuide.ck) |
| SCR-13.03 | [snapFolioCoordinate.ck](SCR-13/snapFolioCoordinate.ck) |

## SCR-14

| Capability | Example |
| --- | --- |
| SCR-14.01 | [centerFolioObject.ck](SCR-14/centerFolioObject.ck) |
| SCR-14.02 | [rightAlignFolioObject.ck](SCR-14/rightAlignFolioObject.ck) |
| SCR-14.03 | [distributeFolioObjects.ck](SCR-14/distributeFolioObjects.ck) |

## SCR-15

| Capability | Example |
| --- | --- |
| SCR-15.01 | [fitFolioFrameToImage.ck](SCR-15/fitFolioFrameToImage.ck) |
| SCR-15.02 | [fitFolioImageToFrame.ck](SCR-15/fitFolioImageToFrame.ck) |

## SCR-16

| Capability | Example |
| --- | --- |
| SCR-16.01 | [registerFolioFontFile.ck](SCR-16/registerFolioFontFile.ck) |
| SCR-16.02 | [listFolioFontFamilies.ck](SCR-16/listFolioFontFamilies.ck) |
| SCR-16.03 | [selectFolioFontFamily.ck](SCR-16/selectFolioFontFamily.ck) |
| SCR-16.04 | [inspectFolioFontFamily.ck](SCR-16/inspectFolioFontFamily.ck) |
| SCR-16.05 | [styleFolioFontVariant.ck](SCR-16/styleFolioFontVariant.ck) |

## SCR-17

| Capability | Example |
| --- | --- |
| SCR-17.01 | [measureFolioTextHeight.ck](SCR-17/measureFolioTextHeight.ck) |
| SCR-17.02 | [measureFolioFontAscent.ck](SCR-17/measureFolioFontAscent.ck) |
| SCR-17.03 | [measureFolioFontDescent.ck](SCR-17/measureFolioFontDescent.ck) |
| SCR-17.04 | [measureFolioTextWidth.ck](SCR-17/measureFolioTextWidth.ck) |
| SCR-17.05 | [measureFolioTextBaseline.ck](SCR-17/measureFolioTextBaseline.ck) |

## SCR-18

| Capability | Example |
| --- | --- |
| SCR-18.01 | [setFolioKerning.ck](SCR-18/setFolioKerning.ck) |
| SCR-18.02 | [trackFolioLetters.ck](SCR-18/trackFolioLetters.ck) |
| SCR-18.03 | [setFolioLineSpacing.ck](SCR-18/setFolioLineSpacing.ck) |
| SCR-18.04 | [spaceFolioWords.ck](SCR-18/spaceFolioWords.ck) |

## SCR-19

| Capability | Example |
| --- | --- |
| SCR-19.01 | [shapeFolioLigatures.ck](SCR-19/shapeFolioLigatures.ck) |
| SCR-19.02 | [shapeFolioContextualAlternates.ck](SCR-19/shapeFolioContextualAlternates.ck) |
| SCR-19.03 | [shapeFolioSmallCaps.ck](SCR-19/shapeFolioSmallCaps.ck) |
| SCR-19.04 | [shapeFolioAlternateGlyphs.ck](SCR-19/shapeFolioAlternateGlyphs.ck) |

## SCR-20

| Capability | Example |
| --- | --- |
| SCR-20.01 | [raiseFolioSuperscript.ck](SCR-20/raiseFolioSuperscript.ck) |
| SCR-20.02 | [lowerFolioSubscript.ck](SCR-20/lowerFolioSubscript.ck) |
| SCR-20.03 | [underlineFolioGlyphs.ck](SCR-20/underlineFolioGlyphs.ck) |
| SCR-20.04 | [strikeFolioGlyphs.ck](SCR-20/strikeFolioGlyphs.ck) |
| SCR-20.05 | [outlineFolioGlyphs.ck](SCR-20/outlineFolioGlyphs.ck) |
| SCR-20.06 | [shadowFolioGlyphs.ck](SCR-20/shadowFolioGlyphs.ck) |

## SCR-21

| Capability | Example |
| --- | --- |
| SCR-21.01 | [alignFolioParagraph.ck](SCR-21/alignFolioParagraph.ck) |
| SCR-21.02 | [justifyFolioParagraph.ck](SCR-21/justifyFolioParagraph.ck) |
| SCR-21.03 | [indentFolioFirstLine.ck](SCR-21/indentFolioFirstLine.ck) |
| SCR-21.04 | [setFolioTabStops.ck](SCR-21/setFolioTabStops.ck) |
| SCR-21.05 | [spaceFolioParagraphs.ck](SCR-21/spaceFolioParagraphs.ck) |

## SCR-22

| Capability | Example |
| --- | --- |
| SCR-22.03 | [breakFolioWordAtSoftHyphen.ck](SCR-22/breakFolioWordAtSoftHyphen.ck) |

## SCR-23

| Capability | Example |
| --- | --- |
| SCR-23.01 | [renderFolioUnicodeText.ck](SCR-23/renderFolioUnicodeText.ck) |
| SCR-23.02 | [renderFolioBidirectionalText.ck](SCR-23/renderFolioBidirectionalText.ck) |
| SCR-23.03 | [shapeFolioComplexScript.ck](SCR-23/shapeFolioComplexScript.ck) |
| SCR-23.04 | [setFolioParagraphLanguage.ck](SCR-23/setFolioParagraphLanguage.ck) |

## SCR-24

| Capability | Example |
| --- | --- |
| SCR-24.01 | [continueTextInFolioFrame.ck](SCR-24/continueTextInFolioFrame.ck) |
| SCR-24.02 | [continueTextOnFolioPage.ck](SCR-24/continueTextOnFolioPage.ck) |

## SCR-25

| Capability | Example |
| --- | --- |
| SCR-25.01 | [detectFolioTextOverflow.ck](SCR-25/detectFolioTextOverflow.ck) |
| SCR-25.02 | [recoverFolioFlowSpace.ck](SCR-25/recoverFolioFlowSpace.ck) |

## SCR-26

| Capability | Example |
| --- | --- |
| SCR-26.01 | [wrapFolioTextAroundPolygon.ck](SCR-26/wrapFolioTextAroundPolygon.ck) |

## SCR-27

| Capability | Example |
| --- | --- |
| SCR-27.01 | [reuseFolioCharacterStyle.ck](SCR-27/reuseFolioCharacterStyle.ck) |

## SCR-28

| Capability | Example |
| --- | --- |
| SCR-28.01 | [composeFolioParagraphStyle.ck](SCR-28/composeFolioParagraphStyle.ck) |
| SCR-28.02 | [inheritFolioParagraphStyle.ck](SCR-28/inheritFolioParagraphStyle.ck) |
| SCR-28.03 | [updateManyFolioParagraphs.ck](SCR-28/updateManyFolioParagraphs.ck) |

## SCR-29

| Capability | Example |
| --- | --- |
| SCR-29.01 | [numberFolioListItems.ck](SCR-29/numberFolioListItems.ck) |
| SCR-29.02 | [bulletFolioListItems.ck](SCR-29/bulletFolioListItems.ck) |
| SCR-29.03 | [nestFolioLists.ck](SCR-29/nestFolioLists.ck) |
| SCR-29.04 | [enlargeFolioInitial.ck](SCR-29/enlargeFolioInitial.ck) |

## SCR-30

| Capability | Example |
| --- | --- |
| SCR-30.01 | [placeFolioFootnotes.ck](SCR-30/placeFolioFootnotes.ck) |
| SCR-30.02 | [assembleFolioEndnotes.ck](SCR-30/assembleFolioEndnotes.ck) |
| SCR-30.03 | [resolveFolioNoteReferences.ck](SCR-30/resolveFolioNoteReferences.ck) |
| SCR-30.04 | [renumberFolioNoteMarkers.ck](SCR-30/renumberFolioNoteMarkers.ck) |

## SCR-31

| Capability | Example |
| --- | --- |
| SCR-31.01 | [countFolioTableRows.ck](SCR-31/countFolioTableRows.ck) |
| SCR-31.02 | [countFolioTableColumns.ck](SCR-31/countFolioTableColumns.ck) |
| SCR-31.03 | [editFolioTableCell.ck](SCR-31/editFolioTableCell.ck) |
| SCR-31.04 | [insertFolioTableAxes.ck](SCR-31/insertFolioTableAxes.ck) |
| SCR-31.05 | [deleteFolioTableAxes.ck](SCR-31/deleteFolioTableAxes.ck) |

## SCR-32

| Capability | Example |
| --- | --- |
| SCR-32.01 | [weightFolioTableColumns.ck](SCR-32/weightFolioTableColumns.ck) |
| SCR-32.02 | [setFolioTableRowHeight.ck](SCR-32/setFolioTableRowHeight.ck) |
| SCR-32.03 | [distributeFolioTableCells.ck](SCR-32/distributeFolioTableCells.ck) |
| SCR-32.04 | [growFolioTableToContent.ck](SCR-32/growFolioTableToContent.ck) |

## SCR-33

| Capability | Example |
| --- | --- |
| SCR-33.01 | [spanFolioTableRows.ck](SCR-33/spanFolioTableRows.ck) |
| SCR-33.02 | [spanFolioTableColumns.ck](SCR-33/spanFolioTableColumns.ck) |
| SCR-33.03 | [splitFolioTableCell.ck](SCR-33/splitFolioTableCell.ck) |

## SCR-34

| Capability | Example |
| --- | --- |
| SCR-34.01 | [borderFolioTableCell.ck](SCR-34/borderFolioTableCell.ck) |
| SCR-34.02 | [backgroundFolioTableCell.ck](SCR-34/backgroundFolioTableCell.ck) |
| SCR-34.03 | [fillFolioTableCell.ck](SCR-34/fillFolioTableCell.ck) |
| SCR-34.04 | [padFolioTableCell.ck](SCR-34/padFolioTableCell.ck) |
| SCR-34.05 | [alignFolioTableCell.ck](SCR-34/alignFolioTableCell.ck) |

## SCR-35

| Capability | Example |
| --- | --- |
| SCR-35.01 | [styleFolioTableText.ck](SCR-35/styleFolioTableText.ck) |
| SCR-35.02 | [copyFolioFlowIntoCell.ck](SCR-35/copyFolioFlowIntoCell.ck) |

## SCR-36

| Capability | Example |
| --- | --- |
| SCR-36.01 | [reuseFolioTableSettings.ck](SCR-36/reuseFolioTableSettings.ck) |
| SCR-36.02 | [reuseFolioCellSettings.ck](SCR-36/reuseFolioCellSettings.ck) |

## SCR-44

| Capability | Example |
| --- | --- |
| SCR-44.01 | [embedFolioImage.ck](SCR-44/embedFolioImage.ck) |
| SCR-44.02 | [refreshLinkedFolioImage.ck](SCR-44/refreshLinkedFolioImage.ck) |

## SCR-45

| Capability | Example |
| --- | --- |
| SCR-45.01 | [scaleFolioImageToFrame.ck](SCR-45/scaleFolioImageToFrame.ck) |
| SCR-45.02 | [cropFolioImageCopy.ck](SCR-45/cropFolioImageCopy.ck) |
| SCR-45.03 | [centerFolioImageWithinFrame.ck](SCR-45/centerFolioImageWithinFrame.ck) |
| SCR-45.04 | [preserveFolioImageAspectRatio.ck](SCR-45/preserveFolioImageAspectRatio.ck) |

## SCR-47

| Capability | Example |
| --- | --- |
| SCR-47.01 | [clipFolioImageToVectorPath.ck](SCR-47/clipFolioImageToVectorPath.ck) |
| SCR-47.02 | [maskFolioImageAlpha.ck](SCR-47/maskFolioImageAlpha.ck) |
| SCR-47.03 | [setFolioImageFrameShape.ck](SCR-47/setFolioImageFrameShape.ck) |

## SCR-50

| Capability | Example |
| --- | --- |
| SCR-50.01 | [packFolioRgbColor.ck](SCR-50/packFolioRgbColor.ck) |
| SCR-50.02 | [convertFolioHsvToRgb.ck](SCR-50/convertFolioHsvToRgb.ck) |

## SCR-51

| Capability | Example |
| --- | --- |
| SCR-51.01 | [representFolioCmyk.ck](SCR-51/representFolioCmyk.ck) |
| SCR-51.02 | [convertFolioCmykToRgb.ck](SCR-51/convertFolioCmykToRgb.ck) |

## SCR-52

| Capability | Example |
| --- | --- |
| SCR-52.01 | [nameFolioSpotSwatch.ck](SCR-52/nameFolioSpotSwatch.ck) |

## SCR-56

| Capability | Example |
| --- | --- |
| SCR-56.01 | [resolveFolioNamedColor.ck](SCR-56/resolveFolioNamedColor.ck) |
| SCR-56.02 | [manageFolioSwatches.ck](SCR-56/manageFolioSwatches.ck) |
| SCR-56.03 | [importFolioSwatches.ck](SCR-56/importFolioSwatches.ck) |
| SCR-56.04 | [reuseFolioSwatches.ck](SCR-56/reuseFolioSwatches.ck) |

## SCR-64

| Capability | Example |
| --- | --- |
| SCR-64.01 | [exportCompletePdf.ck](SCR-64/exportCompletePdf.ck) |
| SCR-64.02 | [exportPartialPdf.ck](SCR-64/exportPartialPdf.ck) |
| SCR-64.03 | [exportPdfPageRange.ck](SCR-64/exportPdfPageRange.ck) |

## SCR-66

| Capability | Example |
| --- | --- |
| SCR-66.01 | [embedPdfFont.ck](SCR-66/embedPdfFont.ck) |
| SCR-66.02 | [subsetPdfFont.ck](SCR-66/subsetPdfFont.ck) |
| SCR-66.03 | [outlinePdfText.ck](SCR-66/outlinePdfText.ck) |

## SCR-67

| Capability | Example |
| --- | --- |
| SCR-67.01 | [compressPdfStreams.ck](SCR-67/compressPdfStreams.ck) |
| SCR-67.02 | [resamplePdfImage.ck](SCR-67/resamplePdfImage.ck) |
| SCR-67.03 | [choosePdfImageFilter.ck](SCR-67/choosePdfImageFilter.ck) |
| SCR-67.04 | [limitPdfOutputSize.ck](SCR-67/limitPdfOutputSize.ck) |

## SCR-68

| Capability | Example |
| --- | --- |
| SCR-68.01 | [bookmarkPdfPages.ck](SCR-68/bookmarkPdfPages.ck) |
| SCR-68.02 | [linkPdfPages.ck](SCR-68/linkPdfPages.ck) |
| SCR-68.03 | [linkPdfExternalUri.ck](SCR-68/linkPdfExternalUri.ck) |

## SCR-71

| Capability | Example |
| --- | --- |
| SCR-71.01 | [buildFolioContents.ck](SCR-71/buildFolioContents.ck) |
| SCR-71.02 | [buildFolioSubjectIndex.ck](SCR-71/buildFolioSubjectIndex.ck) |

## SCR-72

| Capability | Example |
| --- | --- |
| SCR-72.01 | [numberFolioPages.ck](SCR-72/numberFolioPages.ck) |
| SCR-72.02 | [numberFolioSections.ck](SCR-72/numberFolioSections.ck) |
| SCR-72.03 | [updateFolioPageReference.ck](SCR-72/updateFolioPageReference.ck) |

## SCR-73

| Capability | Example |
| --- | --- |
| SCR-73.01 | [drawCode39Barcode.ck](SCR-73/drawCode39Barcode.ck) |
| SCR-73.02 | [drawQrCode.ck](SCR-73/drawQrCode.ck) |

## SCR-76

| Capability | Example |
| --- | --- |
| SCR-76.01 | [drawFolioStructureDiagram.ck](SCR-76/drawFolioStructureDiagram.ck) |
| SCR-76.02 | [drawFolioBarChart.ck](SCR-76/drawFolioBarChart.ck) |

## SCR-83

| Capability | Example |
| --- | --- |
| SCR-83.03 | [reuseFolioComposition.ck](SCR-83/reuseFolioComposition.ck) |

## SCR-84

| Capability | Example |
| --- | --- |
| SCR-84.02 | [reuseFolioPaletteColor.ck](SCR-84/reuseFolioPaletteColor.ck) |

## SCR-85

| Capability | Example |
| --- | --- |
| SCR-85.01 | [makeFolioFromStructuredRows.ck](SCR-85/makeFolioFromStructuredRows.ck) |

## SCR-86

| Capability | Example |
| --- | --- |
| SCR-86.01 | [exportFolioBatch.ck](SCR-86/exportFolioBatch.ck) |
| SCR-86.02 | [exportFolioInTwoFormats.ck](SCR-86/exportFolioInTwoFormats.ck) |

## SCR-87

| Capability | Example |
| --- | --- |
| SCR-87.03 | [backupNativeFolio.ck](SCR-87/backupNativeFolio.ck) |
| SCR-87.04 | [restoreNativeFolio.ck](SCR-87/restoreNativeFolio.ck) |

## SCR-88

| Capability | Example |
| --- | --- |
| SCR-88.01 | [checkFolioResourceFiles.ck](SCR-88/checkFolioResourceFiles.ck) |
| SCR-88.02 | [checkFolioStructure.ck](SCR-88/checkFolioStructure.ck) |
| SCR-88.03 | [validateFolioBeforePublication.ck](SCR-88/validateFolioBeforePublication.ck) |
