# The Great Project examples

Examples are grouped by canonical capability family. Family folder names describe their capabilities in English. Each script demonstrates one capability and lists its original ID in the first comment. The index covers all 1,867 applicable capabilities in canonical registry revision 427 across 402 families.

Build the optional multimedia chugins using the [multimedia build guide](../../tools/multimedia/README.md). Run examples from the repository root with the installed chugin directory on the auto-load path. The Windows build uses the following path.

    chuck --silent --chugin-path-auto-load:build/multimedia-windows/install/chugins examples/TheGreatProject/Raster-Effect-Chains/maskRasterEffect.ck

Capture examples use synthetic inputs and can run without physical audio, video or MIDI devices. File examples list their arguments in the script header. Use an existing media file for each input argument and an unused path or prefix in an existing writable directory for each output argument. Separate arguments with colons and use relative paths on Windows.

    chuck --silent --chugin-path-auto-load:build/multimedia-windows/install/chugins examples/TheGreatProject/Uncompressed-Audio-File-Exchange/roundTripWav.ck:build/example.wav

Image file examples use the installed ImageMagick coders. The Windows build script reports the coder directory under ImageMagick coders. In a separate shell, set MAGICK_CODER_MODULE_PATH to that directory, set MAGICK_HOME to the MSYS2 UCRT64 directory, and include its bin directory on PATH.

## Validation

The examples were verified in batches on Windows with ChucK 1.5.5.9 and local chugins. The final model batch passed 46 headless checks and 11 GPU checks. Headless checks exercise model data, animation and BVH file exchange. The GPU checks read back synthetic render passes and validate a Cryptomatte EXR. These checks cover the sampled inputs and outputs used by the examples. They are separate from the multimedia regression suite.

BLD-41 and BLD-42 require a GPU and a ChuGL build with the render-pass and texture-readback APIs used by the scripts. Run them with ChuGL rendering enabled by omitting `--silent`.

<a id="ard-01"></a>

## Media Timeline Session Creation and Duplication (ARD-01)

| Capability | Example |
| --- | --- |
| ARD-01.01 | [createMediaTimelineSession.ck](Media-Timeline-Session-Creation-and-Duplication/createMediaTimelineSession.ck) |
| ARD-01.04 | [copyMediaTimelineSession.ck](Media-Timeline-Session-Creation-and-Duplication/copyMediaTimelineSession.ck) |

<a id="ard-02"></a>

## Media Session Configuration (ARD-02)

| Capability | Example |
| --- | --- |
| ARD-02.01 | [configureMediaSessionSampleRate.ck](Media-Session-Configuration/configureMediaSessionSampleRate.ck) |
| ARD-02.02 | [configureMediaSessionChannels.ck](Media-Session-Configuration/configureMediaSessionChannels.ck) |
| ARD-02.03 | [configureMediaSessionTempo.ck](Media-Session-Configuration/configureMediaSessionTempo.ck) |

<a id="ard-03"></a>

## Media Session Snapshots and Restoration (ARD-03)

| Capability | Example |
| --- | --- |
| ARD-03.01 | [snapshotMediaSession.ck](Media-Session-Snapshots-and-Restoration/snapshotMediaSession.ck) |
| ARD-03.02 | [restoreMediaSessionSnapshot.ck](Media-Session-Snapshots-and-Restoration/restoreMediaSessionSnapshot.ck) |

<a id="ard-05"></a>

## Media Session Source Management (ARD-05)

| Capability | Example |
| --- | --- |
| ARD-05.01 | [registerMediaSessionAudioSource.ck](Media-Session-Source-Management/registerMediaSessionAudioSource.ck) |
| ARD-05.02 | [registerMediaSessionMidiSource.ck](Media-Session-Source-Management/registerMediaSessionMidiSource.ck) |
| ARD-05.03 | [referenceMediaSessionSource.ck](Media-Session-Source-Management/referenceMediaSessionSource.ck) |
| ARD-05.04 | [linkRegionsToSharedAudioSource.ck](Media-Session-Source-Management/linkRegionsToSharedAudioSource.ck) |

<a id="ard-06"></a>

## Media Session Metadata (ARD-06)

| Capability | Example |
| --- | --- |
| ARD-06.01 | [inspectMediaSessionAuthor.ck](Media-Session-Metadata/inspectMediaSessionAuthor.ck) |
| ARD-06.02 | [inspectMediaSessionTitle.ck](Media-Session-Metadata/inspectMediaSessionTitle.ck) |
| ARD-06.03 | [inspectMediaSessionIdentifier.ck](Media-Session-Metadata/inspectMediaSessionIdentifier.ck) |
| ARD-06.04 | [inspectMediaSessionDescription.ck](Media-Session-Metadata/inspectMediaSessionDescription.ck) |

<a id="ard-07"></a>

## Media Asset Archives and Backup (ARD-07)

| Capability | Example |
| --- | --- |
| ARD-07.01 | [inspectMediaAssetBackup.ck](Media-Asset-Archives-and-Backup/inspectMediaAssetBackup.ck) |
| ARD-07.02 | [verifyConsolidatedMediaAssets.ck](Media-Asset-Archives-and-Backup/verifyConsolidatedMediaAssets.ck) |
| ARD-07.03 | [inspectMediaAssetCompression.ck](Media-Asset-Archives-and-Backup/inspectMediaAssetCompression.ck) |
| ARD-07.04 | [checkTransferredMediaAsset.ck](Media-Asset-Archives-and-Backup/checkTransferredMediaAsset.ck) |

<a id="ard-08"></a>

## Media Timeline Tracks (ARD-08)

| Capability | Example |
| --- | --- |
| ARD-08.01 | [addMediaAudioTrack.ck](Media-Timeline-Tracks/addMediaAudioTrack.ck) |
| ARD-08.02 | [addMediaMidiTrack.ck](Media-Timeline-Tracks/addMediaMidiTrack.ck) |
| ARD-08.03 | [addMediaMonoTrack.ck](Media-Timeline-Tracks/addMediaMonoTrack.ck) |
| ARD-08.04 | [addMediaStereoTrack.ck](Media-Timeline-Tracks/addMediaStereoTrack.ck) |
| ARD-08.05 | [addMediaMultichannelTrack.ck](Media-Timeline-Tracks/addMediaMultichannelTrack.ck) |

<a id="ard-09"></a>

## Media Timeline Region Placement (ARD-09)

| Capability | Example |
| --- | --- |
| ARD-09.01 | [placeMediaAudioRegion.ck](Media-Timeline-Region-Placement/placeMediaAudioRegion.ck) |
| ARD-09.02 | [placeMediaMidiRegion.ck](Media-Timeline-Region-Placement/placeMediaMidiRegion.ck) |
| ARD-09.03 | [setMediaRegionDuration.ck](Media-Timeline-Region-Placement/setMediaRegionDuration.ck) |
| ARD-09.04 | [positionMediaRegion.ck](Media-Timeline-Region-Placement/positionMediaRegion.ck) |

<a id="ard-10"></a>

## Media Playlists (ARD-10)

| Capability | Example |
| --- | --- |
| ARD-10.01 | [editAlternateMediaPlaylist.ck](Media-Playlists/editAlternateMediaPlaylist.ck) |
| ARD-10.02 | [copyMediaPlaylist.ck](Media-Playlists/copyMediaPlaylist.ck) |
| ARD-10.03 | [switchMediaPlaylists.ck](Media-Playlists/switchMediaPlaylists.ck) |

<a id="ard-11"></a>

## Media Region Editing (ARD-11)

| Capability | Example |
| --- | --- |
| ARD-11.01 | [splitMediaRegion.ck](Media-Region-Editing/splitMediaRegion.ck) |
| ARD-11.02 | [trimMediaRegion.ck](Media-Region-Editing/trimMediaRegion.ck) |
| ARD-11.03 | [concatenateMediaRegions.ck](Media-Region-Editing/concatenateMediaRegions.ck) |
| ARD-11.04 | [deleteMediaRegion.ck](Media-Region-Editing/deleteMediaRegion.ck) |
| ARD-11.05 | [insertMediaRegion.ck](Media-Region-Editing/insertMediaRegion.ck) |

<a id="ard-12"></a>

## Media Ripple Editing (ARD-12)

| Capability | Example |
| --- | --- |
| ARD-12.01 | [rippleDeleteMediaInterval.ck](Media-Ripple-Editing/rippleDeleteMediaInterval.ck) |

<a id="ard-13"></a>

## Media Region Overlap and Mixing (ARD-13)

| Capability | Example |
| --- | --- |
| ARD-13.01 | [overlapMediaRegions.ck](Media-Region-Overlap-and-Mixing/overlapMediaRegions.ck) |
| ARD-13.02 | [mixOverlappingMediaRegions.ck](Media-Region-Overlap-and-Mixing/mixOverlappingMediaRegions.ck) |
| ARD-13.03 | [prioritizeMediaRegion.ck](Media-Region-Overlap-and-Mixing/prioritizeMediaRegion.ck) |
| ARD-13.04 | [setMediaRegionOpacity.ck](Media-Region-Overlap-and-Mixing/setMediaRegionOpacity.ck) |

<a id="ard-14"></a>

## Media Region Processing and Envelopes (ARD-14)

| Capability | Example |
| --- | --- |
| ARD-14.01 | [setMediaRegionGain.ck](Media-Region-Processing-and-Envelopes/setMediaRegionGain.ck) |
| ARD-14.02 | [automateMediaRegionEnvelope.ck](Media-Region-Processing-and-Envelopes/automateMediaRegionEnvelope.ck) |
| ARD-14.03 | [fadeMediaRegionIn.ck](Media-Region-Processing-and-Envelopes/fadeMediaRegionIn.ck) |
| ARD-14.04 | [reverseMediaRegion.ck](Media-Region-Processing-and-Envelopes/reverseMediaRegion.ck) |
| ARD-14.05 | [changeMediaRegionTempo.ck](Media-Region-Processing-and-Envelopes/changeMediaRegionTempo.ck) |
| ARD-14.06 | [changeMediaRegionPitch.ck](Media-Region-Processing-and-Envelopes/changeMediaRegionPitch.ck) |

<a id="ard-15"></a>

## Media Region Grouping (ARD-15)

| Capability | Example |
| --- | --- |
| ARD-15.01 | [groupMediaRegions.ck](Media-Region-Grouping/groupMediaRegions.ck) |
| ARD-15.02 | [ungroupMediaRegions.ck](Media-Region-Grouping/ungroupMediaRegions.ck) |

<a id="ard-16"></a>

## Timeline Audio and MIDI Recording (ARD-16)

| Capability | Example |
| --- | --- |
| ARD-16.01 | [recordTimelineAudio.ck](Timeline-Audio-and-MIDI-Recording/recordTimelineAudio.ck) |
| ARD-16.02 | [placeCapturedMidi.ck](Timeline-Audio-and-MIDI-Recording/placeCapturedMidi.ck) |
| ARD-16.03 | [recordTimelineTracks.ck](Timeline-Audio-and-MIDI-Recording/recordTimelineTracks.ck) |

<a id="ard-17"></a>

## Audio Punch Recording (ARD-17)

| Capability | Example |
| --- | --- |
| ARD-17.01 | [punchInAudio.ck](Audio-Punch-Recording/punchInAudio.ck) |
| ARD-17.02 | [punchOutAudio.ck](Audio-Punch-Recording/punchOutAudio.ck) |

<a id="ard-18"></a>

## Audio Loop Recording and Alternate Takes (ARD-18)

| Capability | Example |
| --- | --- |
| ARD-18.01 | [cycleAudioRecording.ck](Audio-Loop-Recording-and-Alternate-Takes/cycleAudioRecording.ck) |
| ARD-18.02 | [selectAlternateTake.ck](Audio-Loop-Recording-and-Alternate-Takes/selectAlternateTake.ck) |

<a id="ard-19"></a>

## Audio Take Comping (ARD-19)

| Capability | Example |
| --- | --- |
| ARD-19.01 | [compAudioTakes.ck](Audio-Take-Comping/compAudioTakes.ck) |

<a id="ard-20"></a>

## Timeline Capture Scheduling and Triggers (ARD-20)

| Capability | Example |
| --- | --- |
| ARD-20.01 | [gateTimelineCapture.ck](Timeline-Capture-Scheduling-and-Triggers/gateTimelineCapture.ck) |
| ARD-20.02 | [triggerTimelineCapture.ck](Timeline-Capture-Scheduling-and-Triggers/triggerTimelineCapture.ck) |
| ARD-20.03 | [scheduleTimelineCapture.ck](Timeline-Capture-Scheduling-and-Triggers/scheduleTimelineCapture.ck) |

<a id="ard-21"></a>

## Timeline Input Monitoring (ARD-21)

| Capability | Example |
| --- | --- |
| ARD-21.01 | [monitorDryInput.ck](Timeline-Input-Monitoring/monitorDryInput.ck) |
| ARD-21.02 | [monitorRecordedTake.ck](Timeline-Input-Monitoring/monitorRecordedTake.ck) |
| ARD-21.03 | [monitorProcessedInput.ck](Timeline-Input-Monitoring/monitorProcessedInput.ck) |

<a id="ard-22"></a>

## Mixer Input Capture (ARD-22)

| Capability | Example |
| --- | --- |
| ARD-22.01 | [captureRawMixerInput.ck](Mixer-Input-Capture/captureRawMixerInput.ck) |
| ARD-22.02 | [captureProcessedMixerInput.ck](Mixer-Input-Capture/captureProcessedMixerInput.ck) |

<a id="ard-23"></a>

## Audio and MIDI Patch Routing (ARD-23)

| Capability | Example |
| --- | --- |
| ARD-23.01 | [patchSoftwareMidiPort.ck](Audio-and-MIDI-Patch-Routing/patchSoftwareMidiPort.ck) |
| ARD-23.02 | [repatchMixerConnection.ck](Audio-and-MIDI-Patch-Routing/repatchMixerConnection.ck) |
| ARD-23.03 | [routeHostAudioThroughMixer.ck](Audio-and-MIDI-Patch-Routing/routeHostAudioThroughMixer.ck) |

<a id="ard-24"></a>

## Mixer Bus Routing (ARD-24)

| Capability | Example |
| --- | --- |
| ARD-24.01 | [routeMixerAuxiliaryBus.ck](Mixer-Bus-Routing/routeMixerAuxiliaryBus.ck) |
| ARD-24.02 | [routeMixerSubgroupBus.ck](Mixer-Bus-Routing/routeMixerSubgroupBus.ck) |
| ARD-24.03 | [routeMixerMasterBus.ck](Mixer-Bus-Routing/routeMixerMasterBus.ck) |
| ARD-24.04 | [routeMixerMonitorBus.ck](Mixer-Bus-Routing/routeMixerMonitorBus.ck) |

<a id="ard-25"></a>

## Mixer Source Fanout and Summing (ARD-25)

| Capability | Example |
| --- | --- |
| ARD-25.01 | [routeOneMixerSourceToOneBus.ck](Mixer-Source-Fanout-and-Summing/routeOneMixerSourceToOneBus.ck) |
| ARD-25.02 | [fanOutMixerSource.ck](Mixer-Source-Fanout-and-Summing/fanOutMixerSource.ck) |
| ARD-25.03 | [sumManyMixerSources.ck](Mixer-Source-Fanout-and-Summing/sumManyMixerSources.ck) |
| ARD-25.04 | [routeManyMixerSourcesToManyBuses.ck](Mixer-Source-Fanout-and-Summing/routeManyMixerSourcesToManyBuses.ck) |

<a id="ard-26"></a>

## Mixer Sends and Returns (ARD-26)

| Capability | Example |
| --- | --- |
| ARD-26.01 | [sendMixerSignalPreFader.ck](Mixer-Sends-and-Returns/sendMixerSignalPreFader.ck) |
| ARD-26.02 | [sendMixerSignalPostFader.ck](Mixer-Sends-and-Returns/sendMixerSignalPostFader.ck) |
| ARD-26.03 | [returnMixerAuxToMaster.ck](Mixer-Sends-and-Returns/returnMixerAuxToMaster.ck) |
| ARD-26.04 | [routeParallelMixerPaths.ck](Mixer-Sends-and-Returns/routeParallelMixerPaths.ck) |

<a id="ard-27"></a>

## Mixer Track Groups (ARD-27)

| Capability | Example |
| --- | --- |
| ARD-27.01 | [changeMixerGroupGain.ck](Mixer-Track-Groups/changeMixerGroupGain.ck) |
| ARD-27.02 | [muteMixerGroup.ck](Mixer-Track-Groups/muteMixerGroup.ck) |
| ARD-27.03 | [soloMixerGroup.ck](Mixer-Track-Groups/soloMixerGroup.ck) |
| ARD-27.04 | [armMixerGroup.ck](Mixer-Track-Groups/armMixerGroup.ck) |

<a id="ard-28"></a>

## Mixer VCA Control (ARD-28)

| Capability | Example |
| --- | --- |
| ARD-28.01 | [multiplyMixerFaderByVca.ck](Mixer-VCA-Control/multiplyMixerFaderByVca.ck) |

<a id="ard-29"></a>

## Mixer Stereo Panning and Width (ARD-29)

| Capability | Example |
| --- | --- |
| ARD-29.01 | [panMonoMixerTrack.ck](Mixer-Stereo-Panning-and-Width/panMonoMixerTrack.ck) |
| ARD-29.02 | [balanceStereoMixerTrack.ck](Mixer-Stereo-Panning-and-Width/balanceStereoMixerTrack.ck) |
| ARD-29.03 | [positionMixerTrackInStereo.ck](Mixer-Stereo-Panning-and-Width/positionMixerTrackInStereo.ck) |
| ARD-29.04 | [setMixerStereoWidth.ck](Mixer-Stereo-Panning-and-Width/setMixerStereoWidth.ck) |

<a id="ard-30"></a>

## Mixer Monitoring and Foldback (ARD-30)

| Capability | Example |
| --- | --- |
| ARD-30.01 | [buildIndependentMixerOutputs.ck](Mixer-Monitoring-and-Foldback/buildIndependentMixerOutputs.ck) |
| ARD-30.02 | [buildPreFaderFoldbackMix.ck](Mixer-Monitoring-and-Foldback/buildPreFaderFoldbackMix.ck) |
| ARD-30.03 | [listenToMixerAfterFader.ck](Mixer-Monitoring-and-Foldback/listenToMixerAfterFader.ck) |
| ARD-30.04 | [listenToMixerBeforeFader.ck](Mixer-Monitoring-and-Foldback/listenToMixerBeforeFader.ck) |
| ARD-30.05 | [isolateMixerTrackForListening.ck](Mixer-Monitoring-and-Foldback/isolateMixerTrackForListening.ck) |

<a id="ard-31"></a>

## Mixer Automation Point Editing (ARD-31)

| Capability | Example |
| --- | --- |
| ARD-31.01 | [insertMixerAutomationPoints.ck](Mixer-Automation-Point-Editing/insertMixerAutomationPoints.ck) |
| ARD-31.02 | [removeMixerAutomationPoint.ck](Mixer-Automation-Point-Editing/removeMixerAutomationPoint.ck) |
| ARD-31.03 | [editMixerAutomationValue.ck](Mixer-Automation-Point-Editing/editMixerAutomationValue.ck) |
| ARD-31.04 | [reorderMixerAutomationPoints.ck](Mixer-Automation-Point-Editing/reorderMixerAutomationPoints.ck) |

<a id="ard-32"></a>

## Mixer Automation Interpolation and Time (ARD-32)

| Capability | Example |
| --- | --- |
| ARD-32.01 | [interpolateAutomationContinuously.ck](Mixer-Automation-Interpolation-and-Time/interpolateAutomationContinuously.ck) |
| ARD-32.02 | [stepAutomationValues.ck](Mixer-Automation-Interpolation-and-Time/stepAutomationValues.ck) |
| ARD-32.03 | [mapAutomationSessionTime.ck](Mixer-Automation-Interpolation-and-Time/mapAutomationSessionTime.ck) |

<a id="ard-33"></a>

## Automation Lane Management (ARD-33)

| Capability | Example |
| --- | --- |
| ARD-33.01 | [readAutomationLane.ck](Automation-Lane-Management/readAutomationLane.ck) |
| ARD-33.02 | [writeAutomationLaneKey.ck](Automation-Lane-Management/writeAutomationLaneKey.ck) |
| ARD-33.03 | [replaceAutomationLaneKey.ck](Automation-Lane-Management/replaceAutomationLaneKey.ck) |

<a id="ard-34"></a>

## Mixer Parameter Automation (ARD-34)

| Capability | Example |
| --- | --- |
| ARD-34.01 | [automateMixerGain.ck](Mixer-Parameter-Automation/automateMixerGain.ck) |
| ARD-34.02 | [automateMixerPan.ck](Mixer-Parameter-Automation/automateMixerPan.ck) |
| ARD-34.03 | [automateMixerMute.ck](Mixer-Parameter-Automation/automateMixerMute.ck) |
| ARD-34.04 | [automateMixerSend.ck](Mixer-Parameter-Automation/automateMixerSend.ck) |

<a id="ard-35"></a>

## MIDI Controller Automation (ARD-35)

| Capability | Example |
| --- | --- |
| ARD-35.01 | [automateMidiController.ck](MIDI-Controller-Automation/automateMidiController.ck) |
| ARD-35.02 | [automateMidiPitchBend.ck](MIDI-Controller-Automation/automateMidiPitchBend.ck) |
| ARD-35.03 | [automateMidiAftertouch.ck](MIDI-Controller-Automation/automateMidiAftertouch.ck) |
| ARD-35.04 | [automateMidiProgramChange.ck](MIDI-Controller-Automation/automateMidiProgramChange.ck) |

<a id="ard-36"></a>

## Mixer Scenes (ARD-36)

| Capability | Example |
| --- | --- |
| ARD-36.01 | [captureMixerScene.ck](Mixer-Scenes/captureMixerScene.ck) |
| ARD-36.02 | [recallMixerScene.ck](Mixer-Scenes/recallMixerScene.ck) |

<a id="ard-37"></a>

## MIDI Note Editing (ARD-37)

| Capability | Example |
| --- | --- |
| ARD-37.01 | [editMidiNotePitch.ck](MIDI-Note-Editing/editMidiNotePitch.ck) |
| ARD-37.02 | [moveMidiNoteOnset.ck](MIDI-Note-Editing/moveMidiNoteOnset.ck) |
| ARD-37.03 | [resizeMidiNoteDuration.ck](MIDI-Note-Editing/resizeMidiNoteDuration.ck) |
| ARD-37.04 | [editMidiNoteVelocity.ck](MIDI-Note-Editing/editMidiNoteVelocity.ck) |
| ARD-37.05 | [changeMidiNoteChannel.ck](MIDI-Note-Editing/changeMidiNoteChannel.ck) |

<a id="ard-38"></a>

## MIDI Event Editing (ARD-38)

| Capability | Example |
| --- | --- |
| ARD-38.01 | [insertMidiTrackEvent.ck](MIDI-Event-Editing/insertMidiTrackEvent.ck) |
| ARD-38.02 | [removeMidiTrackEvent.ck](MIDI-Event-Editing/removeMidiTrackEvent.ck) |
| ARD-38.03 | [duplicateMidiTrackEvent.ck](MIDI-Event-Editing/duplicateMidiTrackEvent.ck) |
| ARD-38.04 | [orderMidiTrackEvents.ck](MIDI-Event-Editing/orderMidiTrackEvents.ck) |
| ARD-38.05 | [editMidiTrackEvent.ck](MIDI-Event-Editing/editMidiTrackEvent.ck) |

<a id="ard-39"></a>

## MIDI Quantization and Swing (ARD-39)

| Capability | Example |
| --- | --- |
| ARD-39.01 | [quantizeMidiNoteGrid.ck](MIDI-Quantization-and-Swing/quantizeMidiNoteGrid.ck) |
| ARD-39.02 | [quantizeMidiWithPartialStrength.ck](MIDI-Quantization-and-Swing/quantizeMidiWithPartialStrength.ck) |
| ARD-39.03 | [limitMidiQuantizeDistance.ck](MIDI-Quantization-and-Swing/limitMidiQuantizeDistance.ck) |
| ARD-39.04 | [applyMidiQuantizeSwing.ck](MIDI-Quantization-and-Swing/applyMidiQuantizeSwing.ck) |

<a id="ard-40"></a>

## MIDI Note Transposition (ARD-40)

| Capability | Example |
| --- | --- |
| ARD-40.01 | [transposeMidiBySemitones.ck](MIDI-Note-Transposition/transposeMidiBySemitones.ck) |
| ARD-40.02 | [transposeMidiByOctave.ck](MIDI-Note-Transposition/transposeMidiByOctave.ck) |
| ARD-40.03 | [transposeSelectedMidiNotes.ck](MIDI-Note-Transposition/transposeSelectedMidiNotes.ck) |

<a id="ard-41"></a>

## MIDI Note Articulation and Splitting (ARD-41)

| Capability | Example |
| --- | --- |
| ARD-41.01 | [joinMidiArticulationLegato.ck](MIDI-Note-Articulation-and-Splitting/joinMidiArticulationLegato.ck) |
| ARD-41.02 | [overlapMidiArticulation.ck](MIDI-Note-Articulation-and-Splitting/overlapMidiArticulation.ck) |
| ARD-41.03 | [splitMidiNoteAtTick.ck](MIDI-Note-Articulation-and-Splitting/splitMidiNoteAtTick.ck) |
| ARD-41.04 | [joinAdjacentMidiNotes.ck](MIDI-Note-Articulation-and-Splitting/joinAdjacentMidiNotes.ck) |

<a id="ard-42"></a>

## MIDI Chords (ARD-42)

| Capability | Example |
| --- | --- |
| ARD-42.01 | [insertMidiChord.ck](MIDI-Chords/insertMidiChord.ck) |
| ARD-42.02 | [editMidiChordAsGroup.ck](MIDI-Chords/editMidiChordAsGroup.ck) |
| ARD-42.03 | [buildMidiChordFromScale.ck](MIDI-Chords/buildMidiChordFromScale.ck) |

<a id="ard-43"></a>

## MIDI Note Group Editing (ARD-43)

| Capability | Example |
| --- | --- |
| ARD-43.01 | [shiftMidiNoteGroup.ck](MIDI-Note-Group-Editing/shiftMidiNoteGroup.ck) |
| ARD-43.02 | [resizeMidiNoteGroup.ck](MIDI-Note-Group-Editing/resizeMidiNoteGroup.ck) |
| ARD-43.03 | [transposeMidiNoteGroupAtomically.ck](MIDI-Note-Group-Editing/transposeMidiNoteGroupAtomically.ck) |
| ARD-43.04 | [changeMidiGroupVelocity.ck](MIDI-Note-Group-Editing/changeMidiGroupVelocity.ck) |

<a id="ard-44"></a>

## MIDI Scales and Tuning (ARD-44)

| Capability | Example |
| --- | --- |
| ARD-44.01 | [chooseMidiScaleNotes.ck](MIDI-Scales-and-Tuning/chooseMidiScaleNotes.ck) |
| ARD-44.02 | [convertMidiTuningFrequency.ck](MIDI-Scales-and-Tuning/convertMidiTuningFrequency.ck) |
| ARD-44.03 | [tuneMidiQuarterTone.ck](MIDI-Scales-and-Tuning/tuneMidiQuarterTone.ck) |

<a id="ard-45"></a>

## MIDI Instrument Banks and Programs (ARD-45)

| Capability | Example |
| --- | --- |
| ARD-45.01 | [selectMidiInstrumentProgram.ck](MIDI-Instrument-Banks-and-Programs/selectMidiInstrumentProgram.ck) |
| ARD-45.02 | [selectMidiInstrumentBank.ck](MIDI-Instrument-Banks-and-Programs/selectMidiInstrumentBank.ck) |

<a id="ard-46"></a>

## MIDI Regions and Channel Isolation (ARD-46)

| Capability | Example |
| --- | --- |
| ARD-46.01 | [duplicateLinkedMidiRegion.ck](MIDI-Regions-and-Channel-Isolation/duplicateLinkedMidiRegion.ck) |
| ARD-46.02 | [duplicateIndependentMidiRegion.ck](MIDI-Regions-and-Channel-Isolation/duplicateIndependentMidiRegion.ck) |
| ARD-46.03 | [isolateMidiChannelFromRegion.ck](MIDI-Regions-and-Channel-Isolation/isolateMidiChannelFromRegion.ck) |

<a id="ard-47"></a>

## MIDI Tempo Changes (ARD-47)

| Capability | Example |
| --- | --- |
| ARD-47.01 | [setMidiInitialTempo.ck](MIDI-Tempo-Changes/setMidiInitialTempo.ck) |
| ARD-47.02 | [changeMidiTempoAtTick.ck](MIDI-Tempo-Changes/changeMidiTempoAtTick.ck) |
| ARD-47.03 | [rampMidiTempoOverTicks.ck](MIDI-Tempo-Changes/rampMidiTempoOverTicks.ck) |

<a id="ard-48"></a>

## MIDI Meter and Time Signatures (ARD-48)

| Capability | Example |
| --- | --- |
| ARD-48.01 | [setMidiTimeSignature.ck](MIDI-Meter-and-Time-Signatures/setMidiTimeSignature.ck) |
| ARD-48.02 | [readMidiMeterChanges.ck](MIDI-Meter-and-Time-Signatures/readMidiMeterChanges.ck) |
| ARD-48.03 | [resolveMidiBarLength.ck](MIDI-Meter-and-Time-Signatures/resolveMidiBarLength.ck) |
| ARD-48.04 | [resolveMidiFractionalBeat.ck](MIDI-Meter-and-Time-Signatures/resolveMidiFractionalBeat.ck) |

<a id="ard-49"></a>

## Musical Time Conversion (ARD-49)

| Capability | Example |
| --- | --- |
| ARD-49.01 | [mapMidiTicksToSamples.ck](Musical-Time-Conversion/mapMidiTicksToSamples.ck) |
| ARD-49.02 | [mapMidiTicksToSeconds.ck](Musical-Time-Conversion/mapMidiTicksToSeconds.ck) |
| ARD-49.03 | [mapMidiTicksToBeats.ck](Musical-Time-Conversion/mapMidiTicksToBeats.ck) |
| ARD-49.04 | [mapMidiTicksToBars.ck](Musical-Time-Conversion/mapMidiTicksToBars.ck) |
| ARD-49.05 | [mapVideoFramesToMidiTicks.ck](Musical-Time-Conversion/mapVideoFramesToMidiTicks.ck) |

<a id="ard-50"></a>

## Absolute and Musical Time Anchoring (ARD-50)

| Capability | Example |
| --- | --- |
| ARD-50.01 | [anchorMediaToAbsoluteSeconds.ck](Absolute-and-Musical-Time-Anchoring/anchorMediaToAbsoluteSeconds.ck) |
| ARD-50.02 | [anchorMediaToMusicalTicks.ck](Absolute-and-Musical-Time-Anchoring/anchorMediaToMusicalTicks.ck) |

<a id="ard-51"></a>

## Metronome and Beat Subdivision (ARD-51)

| Capability | Example |
| --- | --- |
| ARD-51.01 | [playMediaMetronomeClick.ck](Metronome-and-Beat-Subdivision/playMediaMetronomeClick.ck) |
| ARD-51.02 | [accentMediaMetronomeDownbeat.ck](Metronome-and-Beat-Subdivision/accentMediaMetronomeDownbeat.ck) |
| ARD-51.03 | [subdivideMediaMetronomeBeats.ck](Metronome-and-Beat-Subdivision/subdivideMediaMetronomeBeats.ck) |
| ARD-51.04 | [configureMediaMetronome.ck](Metronome-and-Beat-Subdivision/configureMediaMetronome.ck) |

<a id="ard-52"></a>

## Media Synchronization Protocols (ARD-52)

| Capability | Example |
| --- | --- |
| ARD-52.01 | [emitMediaMidiClock.ck](Media-Synchronization-Protocols/emitMediaMidiClock.ck) |
| ARD-52.02 | [decodeMediaMidiTimecode.ck](Media-Synchronization-Protocols/decodeMediaMidiTimecode.ck) |
| ARD-52.03 | [roundTripMediaLtc.ck](Media-Synchronization-Protocols/roundTripMediaLtc.ck) |
| ARD-52.04 | [encodeMediaMachineCommand.ck](Media-Synchronization-Protocols/encodeMediaMachineCommand.ck) |

<a id="ard-53"></a>

## Media Latency Compensation (ARD-53)

| Capability | Example |
| --- | --- |
| ARD-53.01 | [alignMediaSignalPaths.ck](Media-Latency-Compensation/alignMediaSignalPaths.ck) |
| ARD-53.02 | [compensateRecordedMediaOffset.ck](Media-Latency-Compensation/compensateRecordedMediaOffset.ck) |

<a id="ard-54"></a>

## Reusable Audio and MIDI Clips (ARD-54)

| Capability | Example |
| --- | --- |
| ARD-54.01 | [bindReusableAudioClipCue.ck](Reusable-Audio-and-MIDI-Clips/bindReusableAudioClipCue.ck) |
| ARD-54.02 | [bindReusableMidiClipCue.ck](Reusable-Audio-and-MIDI-Clips/bindReusableMidiClipCue.ck) |

<a id="ard-55"></a>

## Clip and Scene Launching (ARD-55)

| Capability | Example |
| --- | --- |
| ARD-55.01 | [launchSingleMediaClip.ck](Clip-and-Scene-Launching/launchSingleMediaClip.ck) |
| ARD-55.02 | [launchSynchronizedMediaScene.ck](Clip-and-Scene-Launching/launchSynchronizedMediaScene.ck) |

<a id="ard-56"></a>

## Quantized Clip Launching (ARD-56)

| Capability | Example |
| --- | --- |
| ARD-56.01 | [launchClipOnNextBeat.ck](Quantized-Clip-Launching/launchClipOnNextBeat.ck) |
| ARD-56.02 | [launchClipOnNextBar.ck](Quantized-Clip-Launching/launchClipOnNextBar.ck) |
| ARD-56.03 | [launchClipOnBeatSubdivision.ck](Quantized-Clip-Launching/launchClipOnBeatSubdivision.ck) |

<a id="ard-57"></a>

## Clip Follow Actions (ARD-57)

| Capability | Example |
| --- | --- |
| ARD-57.01 | [repeatLaunchedMediaCues.ck](Clip-Follow-Actions/repeatLaunchedMediaCues.ck) |
| ARD-57.02 | [stopMediaClipFollow.ck](Clip-Follow-Actions/stopMediaClipFollow.ck) |
| ARD-57.03 | [chainMediaClipFollow.ck](Clip-Follow-Actions/chainMediaClipFollow.ck) |
| ARD-57.04 | [chooseWeightedMediaClipFollow.ck](Clip-Follow-Actions/chooseWeightedMediaClipFollow.ck) |

<a id="ard-58"></a>

## Clip Time Fitting and Arrangement (ARD-58)

| Capability | Example |
| --- | --- |
| ARD-58.01 | [fitMediaCueToMusicalTime.ck](Clip-Time-Fitting-and-Arrangement/fitMediaCueToMusicalTime.ck) |
| ARD-58.02 | [placeMediaSceneIntoLinearPlaylists.ck](Clip-Time-Fitting-and-Arrangement/placeMediaSceneIntoLinearPlaylists.ck) |
| ARD-58.03 | [preservePitchWhenFittingMediaCue.ck](Clip-Time-Fitting-and-Arrangement/preservePitchWhenFittingMediaCue.ck) |

<a id="ard-59"></a>

## Audio Peak and Level Metering (ARD-59)

| Capability | Example |
| --- | --- |
| ARD-59.01 | [measureAudioSamplePeak.ck](Audio-Peak-and-Level-Metering/measureAudioSamplePeak.ck) |
| ARD-59.02 | [measureAudioRmsLevel.ck](Audio-Peak-and-Level-Metering/measureAudioRmsLevel.ck) |
| ARD-59.03 | [holdAudioMeterPeak.ck](Audio-Peak-and-Level-Metering/holdAudioMeterPeak.ck) |
| ARD-59.04 | [readAudioVuMeter.ck](Audio-Peak-and-Level-Metering/readAudioVuMeter.ck) |
| ARD-59.05 | [readAudioPpmMeter.ck](Audio-Peak-and-Level-Metering/readAudioPpmMeter.ck) |
| ARD-59.06 | [measureAudioIntersamplePeak.ck](Audio-Peak-and-Level-Metering/measureAudioIntersamplePeak.ck) |

<a id="ard-60"></a>

## Audio Loudness Metering (ARD-60)

| Capability | Example |
| --- | --- |
| ARD-60.01 | [measureMomentaryAudioLoudness.ck](Audio-Loudness-Metering/measureMomentaryAudioLoudness.ck) |
| ARD-60.02 | [measureShortTermAudioLoudness.ck](Audio-Loudness-Metering/measureShortTermAudioLoudness.ck) |
| ARD-60.03 | [measureIntegratedAudioLoudness.ck](Audio-Loudness-Metering/measureIntegratedAudioLoudness.ck) |
| ARD-60.04 | [measureAudioLoudnessRange.ck](Audio-Loudness-Metering/measureAudioLoudnessRange.ck) |

<a id="ard-61"></a>

## Media Audio Spectral Analysis (ARD-61)

| Capability | Example |
| --- | --- |
| ARD-61.01 | [analyzeMediaAudioFft.ck](Media-Audio-Spectral-Analysis/analyzeMediaAudioFft.ck) |
| ARD-61.02 | [exportMediaAudioSpectrogram.ck](Media-Audio-Spectral-Analysis/exportMediaAudioSpectrogram.ck) |
| ARD-61.03 | [compareMediaAudioSignals.ck](Media-Audio-Spectral-Analysis/compareMediaAudioSignals.ck) |

<a id="ard-62"></a>

## Media Audio Attack and Rhythm Analysis (ARD-62)

| Capability | Example |
| --- | --- |
| ARD-62.01 | [findMediaAudioAttacks.ck](Media-Audio-Attack-and-Rhythm-Analysis/findMediaAudioAttacks.ck) |
| ARD-62.02 | [segmentMediaAudioRhythm.ck](Media-Audio-Attack-and-Rhythm-Analysis/segmentMediaAudioRhythm.ck) |

<a id="ard-63"></a>

## Media Audio Normalization (ARD-63)

| Capability | Example |
| --- | --- |
| ARD-63.01 | [normalizeMediaSamplePeak.ck](Media-Audio-Normalization/normalizeMediaSamplePeak.ck) |
| ARD-63.02 | [normalizeMediaIntegratedLoudness.ck](Media-Audio-Normalization/normalizeMediaIntegratedLoudness.ck) |
| ARD-63.03 | [normalizeMediaTruePeak.ck](Media-Audio-Normalization/normalizeMediaTruePeak.ck) |

<a id="ard-64"></a>

## Media Audio Measurement and Verification (ARD-64)

| Capability | Example |
| --- | --- |
| ARD-64.01 | [auditMediaAudioStatistics.ck](Media-Audio-Measurement-and-Verification/auditMediaAudioStatistics.ck) |
| ARD-64.02 | [compareMediaExportToReference.ck](Media-Audio-Measurement-and-Verification/compareMediaExportToReference.ck) |
| ARD-64.03 | [verifyMediaExportTolerances.ck](Media-Audio-Measurement-and-Verification/verifyMediaExportTolerances.ck) |

<a id="ard-65"></a>

## Video Association with Media Sessions (ARD-65)

| Capability | Example |
| --- | --- |
| ARD-65.01 | [bindVideoToMediaSession.ck](Video-Association-with-Media-Sessions/bindVideoToMediaSession.ck) |

<a id="ard-66"></a>

## Media Session Video Audio Extraction (ARD-66)

| Capability | Example |
| --- | --- |
| ARD-66.01 | [extractMediaVideoAudio.ck](Media-Session-Video-Audio-Extraction/extractMediaVideoAudio.ck) |

<a id="ard-67"></a>

## Frame Aligned Audio and MIDI Rendering (ARD-67)

| Capability | Example |
| --- | --- |
| ARD-67.01 | [writeVideoWithFrameAlignedAudio.ck](Frame-Aligned-Audio-and-MIDI-Rendering/writeVideoWithFrameAlignedAudio.ck) |
| ARD-67.02 | [renderMidiAtVideoSessionTempo.ck](Frame-Aligned-Audio-and-MIDI-Rendering/renderMidiAtVideoSessionTempo.ck) |

<a id="ard-68"></a>

## Video Dubbing and Soundtrack Replacement (ARD-68)

| Capability | Example |
| --- | --- |
| ARD-68.01 | [replaceMediaVideoAudioStream.ck](Video-Dubbing-and-Soundtrack-Replacement/replaceMediaVideoAudioStream.ck) |
| ARD-68.02 | [writeMediaVideoDubbingAtOffset.ck](Video-Dubbing-and-Soundtrack-Replacement/writeMediaVideoDubbingAtOffset.ck) |
| ARD-68.03 | [overlayMediaVideoSoundtracks.ck](Video-Dubbing-and-Soundtrack-Replacement/overlayMediaVideoSoundtracks.ck) |

<a id="ard-69"></a>

## Media Timeline Soundtrack Multiplexing (ARD-69)

| Capability | Example |
| --- | --- |
| ARD-69.01 | [muxMediaTimelineFinalSoundtrack.ck](Media-Timeline-Soundtrack-Multiplexing/muxMediaTimelineFinalSoundtrack.ck) |

<a id="ard-70"></a>

## Media Timeline Playback and Offline Mixing (ARD-70)

| Capability | Example |
| --- | --- |
| ARD-70.01 | [playMediaTimelineInRealTime.ck](Media-Timeline-Playback-and-Offline-Mixing/playMediaTimelineInRealTime.ck) |
| ARD-70.02 | [mixMediaTimelineOffline.ck](Media-Timeline-Playback-and-Offline-Mixing/mixMediaTimelineOffline.ck) |

<a id="ard-71"></a>

## Media Timeline Stem Export (ARD-71)

| Capability | Example |
| --- | --- |
| ARD-71.01 | [captureMediaTrackStem.ck](Media-Timeline-Stem-Export/captureMediaTrackStem.ck) |
| ARD-71.02 | [captureMediaGroupStem.ck](Media-Timeline-Stem-Export/captureMediaGroupStem.ck) |
| ARD-71.03 | [captureMediaBusStem.ck](Media-Timeline-Stem-Export/captureMediaBusStem.ck) |

<a id="ard-72"></a>

## Media Timeline Audio Export Settings (ARD-72)

| Capability | Example |
| --- | --- |
| ARD-72.01 | [exportTimelineAudioFormat.ck](Media-Timeline-Audio-Export-Settings/exportTimelineAudioFormat.ck) |
| ARD-72.02 | [resampleMediaAudioForExport.ck](Media-Timeline-Audio-Export-Settings/resampleMediaAudioForExport.ck) |
| ARD-72.03 | [normalizeTimelineAudioExport.ck](Media-Timeline-Audio-Export-Settings/normalizeTimelineAudioExport.ck) |
| ARD-72.04 | [ditherTimelineAudioExport.ck](Media-Timeline-Audio-Export-Settings/ditherTimelineAudioExport.ck) |

<a id="ard-73"></a>

## Media Timeline Region and Range Export (ARD-73)

| Capability | Example |
| --- | --- |
| ARD-73.01 | [exportTimelineTimeRange.ck](Media-Timeline-Region-and-Range-Export/exportTimelineTimeRange.ck) |
| ARD-73.02 | [exportTimelineRegion.ck](Media-Timeline-Region-and-Range-Export/exportTimelineRegion.ck) |

<a id="ard-74"></a>

## Timeline Audio and MIDI Import (ARD-74)

| Capability | Example |
| --- | --- |
| ARD-74.01 | [importTimelineAudioAndMidi.ck](Timeline-Audio-and-MIDI-Import/importTimelineAudioAndMidi.ck) |

<a id="ard-76"></a>

## Programmable Media Session Control (ARD-76)

| Capability | Example |
| --- | --- |
| ARD-76.01 | [editMediaSessionProgrammatically.ck](Programmable-Media-Session-Control/editMediaSessionProgrammatically.ck) |
| ARD-76.02 | [notifyScheduledMediaSessionEdit.ck](Programmable-Media-Session-Control/notifyScheduledMediaSessionEdit.ck) |
| ARD-76.03 | [applyAtomicMediaSessionBatch.ck](Programmable-Media-Session-Control/applyAtomicMediaSessionBatch.ck) |
| ARD-76.04 | [dispatchLocalMediaSessionOscEdit.ck](Programmable-Media-Session-Control/dispatchLocalMediaSessionOscEdit.ck) |

<a id="aud-01"></a>

## Wave Audio Project Management (AUD-01)

| Capability | Example |
| --- | --- |
| AUD-01.01 | [createAudioWaveProject.ck](Wave-Audio-Project-Management/createAudioWaveProject.ck) |
| AUD-01.04 | [duplicateAudioWaveProject.ck](Wave-Audio-Project-Management/duplicateAudioWaveProject.ck) |

<a id="aud-02"></a>

## Wave Audio Tracks (AUD-02)

| Capability | Example |
| --- | --- |
| AUD-02.01 | [addMonoWaveTrack.ck](Wave-Audio-Tracks/addMonoWaveTrack.ck) |
| AUD-02.02 | [addStereoWaveTrack.ck](Wave-Audio-Tracks/addStereoWaveTrack.ck) |
| AUD-02.03 | [addMultipleWaveTracks.ck](Wave-Audio-Tracks/addMultipleWaveTracks.ck) |
| AUD-02.04 | [reorderWaveTracks.ck](Wave-Audio-Tracks/reorderWaveTracks.ck) |
| AUD-02.05 | [groupWaveTracks.ck](Wave-Audio-Tracks/groupWaveTracks.ck) |

<a id="aud-03"></a>

## Wave Audio Clips (AUD-03)

| Capability | Example |
| --- | --- |
| AUD-03.01 | [copyIndependentWaveClip.ck](Wave-Audio-Clips/copyIndependentWaveClip.ck) |
| AUD-03.02 | [positionWaveClip.ck](Wave-Audio-Clips/positionWaveClip.ck) |
| AUD-03.03 | [measureWaveClipDuration.ck](Wave-Audio-Clips/measureWaveClipDuration.ck) |
| AUD-03.04 | [nameWaveClip.ck](Wave-Audio-Clips/nameWaveClip.ck) |

<a id="aud-04"></a>

## Wave Sample Access and Editing (AUD-04)

| Capability | Example |
| --- | --- |
| AUD-04.01 | [accessWaveSample.ck](Wave-Sample-Access-and-Editing/accessWaveSample.ck) |
| AUD-04.02 | [readWaveSampleRange.ck](Wave-Sample-Access-and-Editing/readWaveSampleRange.ck) |
| AUD-04.03 | [writeWaveSample.ck](Wave-Sample-Access-and-Editing/writeWaveSample.ck) |
| AUD-04.04 | [replaceWaveSamples.ck](Wave-Sample-Access-and-Editing/replaceWaveSamples.ck) |
| AUD-04.05 | [interpolateWaveSample.ck](Wave-Sample-Access-and-Editing/interpolateWaveSample.ck) |

<a id="aud-05"></a>

## Wave Audio Channel Conversion (AUD-05)

| Capability | Example |
| --- | --- |
| AUD-05.01 | [separateWaveChannel.ck](Wave-Audio-Channel-Conversion/separateWaveChannel.ck) |
| AUD-05.02 | [mergeWaveChannels.ck](Wave-Audio-Channel-Conversion/mergeWaveChannels.ck) |
| AUD-05.03 | [reverseWaveChannelOrder.ck](Wave-Audio-Channel-Conversion/reverseWaveChannelOrder.ck) |
| AUD-05.04 | [convertWaveMonoToStereo.ck](Wave-Audio-Channel-Conversion/convertWaveMonoToStereo.ck) |
| AUD-05.05 | [convertWaveStereoToMono.ck](Wave-Audio-Channel-Conversion/convertWaveStereoToMono.ck) |

<a id="aud-06"></a>

## Wave Time and Frequency Selection (AUD-06)

| Capability | Example |
| --- | --- |
| AUD-06.01 | [selectWaveTimeInterval.ck](Wave-Time-and-Frequency-Selection/selectWaveTimeInterval.ck) |
| AUD-06.02 | [selectWaveFrequencyBins.ck](Wave-Time-and-Frequency-Selection/selectWaveFrequencyBins.ck) |
| AUD-06.03 | [selectWaveTrackGroup.ck](Wave-Time-and-Frequency-Selection/selectWaveTrackGroup.ck) |
| AUD-06.04 | [selectWaveClipsByInterval.ck](Wave-Time-and-Frequency-Selection/selectWaveClipsByInterval.ck) |

<a id="aud-07"></a>

## Wave Sample Interval Editing (AUD-07)

| Capability | Example |
| --- | --- |
| AUD-07.01 | [cutWaveSamples.ck](Wave-Sample-Interval-Editing/cutWaveSamples.ck) |
| AUD-07.02 | [copyWaveSampleInterval.ck](Wave-Sample-Interval-Editing/copyWaveSampleInterval.ck) |
| AUD-07.03 | [insertWaveSamples.ck](Wave-Sample-Interval-Editing/insertWaveSamples.ck) |
| AUD-07.04 | [deleteWaveSamples.ck](Wave-Sample-Interval-Editing/deleteWaveSamples.ck) |
| AUD-07.05 | [duplicateWaveSamples.ck](Wave-Sample-Interval-Editing/duplicateWaveSamples.ck) |

<a id="aud-08"></a>

## Wave Clip Splitting and Joining (AUD-08)

| Capability | Example |
| --- | --- |
| AUD-08.01 | [splitWaveClip.ck](Wave-Clip-Splitting-and-Joining/splitWaveClip.ck) |
| AUD-08.02 | [joinWaveClips.ck](Wave-Clip-Splitting-and-Joining/joinWaveClips.ck) |
| AUD-08.03 | [extractIndependentWaveInterval.ck](Wave-Clip-Splitting-and-Joining/extractIndependentWaveInterval.ck) |
| AUD-08.04 | [appendWaveSamplesAsContinuation.ck](Wave-Clip-Splitting-and-Joining/appendWaveSamplesAsContinuation.ck) |

<a id="aud-09"></a>

## Wave Silence Editing (AUD-09)

| Capability | Example |
| --- | --- |
| AUD-09.01 | [insertWaveSilence.ck](Wave-Silence-Editing/insertWaveSilence.ck) |
| AUD-09.02 | [replaceWaveWithSilence.ck](Wave-Silence-Editing/replaceWaveWithSilence.ck) |
| AUD-09.03 | [removeWaveSilence.ck](Wave-Silence-Editing/removeWaveSilence.ck) |
| AUD-09.04 | [shortenWaveSilence.ck](Wave-Silence-Editing/shortenWaveSilence.ck) |

<a id="aud-10"></a>

## Wave Clip Alignment and Spacing (AUD-10)

| Capability | Example |
| --- | --- |
| AUD-10.01 | [moveWaveClipInTime.ck](Wave-Clip-Alignment-and-Spacing/moveWaveClipInTime.ck) |
| AUD-10.02 | [alignWaveClipsRelatively.ck](Wave-Clip-Alignment-and-Spacing/alignWaveClipsRelatively.ck) |
| AUD-10.03 | [distributeWaveClipsWithGap.ck](Wave-Clip-Alignment-and-Spacing/distributeWaveClipsWithGap.ck) |

<a id="aud-11"></a>

## Wave Audio Mixing (AUD-11)

| Capability | Example |
| --- | --- |
| AUD-11.01 | [sumWaveTracks.ck](Wave-Audio-Mixing/sumWaveTracks.ck) |
| AUD-11.02 | [mixWaveProjectToMono.ck](Wave-Audio-Mixing/mixWaveProjectToMono.ck) |
| AUD-11.03 | [mixWaveProjectToStereo.ck](Wave-Audio-Mixing/mixWaveProjectToStereo.ck) |
| AUD-11.04 | [renderWaveMixToBuffer.ck](Wave-Audio-Mixing/renderWaveMixToBuffer.ck) |

<a id="aud-12"></a>

## Wave Amplitude Envelopes (AUD-12)

| Capability | Example |
| --- | --- |
| AUD-12.01 | [applyWaveAmplitudeEnvelope.ck](Wave-Amplitude-Envelopes/applyWaveAmplitudeEnvelope.ck) |
| AUD-12.02 | [addWaveEnvelopeControlPoints.ck](Wave-Amplitude-Envelopes/addWaveEnvelopeControlPoints.ck) |
| AUD-12.03 | [interpolateWaveEnvelope.ck](Wave-Amplitude-Envelopes/interpolateWaveEnvelope.ck) |
| AUD-12.04 | [automateWaveGainFromCurve.ck](Wave-Amplitude-Envelopes/automateWaveGainFromCurve.ck) |

<a id="aud-13"></a>

## Periodic Waveform Generation (AUD-13)

| Capability | Example |
| --- | --- |
| AUD-13.01 | [generateWaveSine.ck](Periodic-Waveform-Generation/generateWaveSine.ck) |
| AUD-13.02 | [generateWaveTriangle.ck](Periodic-Waveform-Generation/generateWaveTriangle.ck) |
| AUD-13.03 | [generateWaveSquare.ck](Periodic-Waveform-Generation/generateWaveSquare.ck) |
| AUD-13.04 | [generateWaveSawtooth.ck](Periodic-Waveform-Generation/generateWaveSawtooth.ck) |

<a id="aud-14"></a>

## Audio Noise Generation (AUD-14)

| Capability | Example |
| --- | --- |
| AUD-14.01 | [generateWaveWhiteNoise.ck](Audio-Noise-Generation/generateWaveWhiteNoise.ck) |
| AUD-14.02 | [generateWavePinkNoise.ck](Audio-Noise-Generation/generateWavePinkNoise.ck) |
| AUD-14.03 | [generateWaveBrownNoise.ck](Audio-Noise-Generation/generateWaveBrownNoise.ck) |

<a id="aud-15"></a>

## Audio Sweep Generation (AUD-15)

| Capability | Example |
| --- | --- |
| AUD-15.01 | [sweepWaveFrequency.ck](Audio-Sweep-Generation/sweepWaveFrequency.ck) |
| AUD-15.02 | [sweepWaveAmplitude.ck](Audio-Sweep-Generation/sweepWaveAmplitude.ck) |
| AUD-15.03 | [generateLinearWaveSweep.ck](Audio-Sweep-Generation/generateLinearWaveSweep.ck) |
| AUD-15.04 | [generateLogWaveSweep.ck](Audio-Sweep-Generation/generateLogWaveSweep.ck) |

<a id="aud-16"></a>

## Silence Click Tracks and DTMF (AUD-16)

| Capability | Example |
| --- | --- |
| AUD-16.01 | [synthesizeWaveDtmf.ck](Silence-Click-Tracks-and-DTMF/synthesizeWaveDtmf.ck) |
| AUD-16.02 | [generateWaveSilence.ck](Silence-Click-Tracks-and-DTMF/generateWaveSilence.ck) |
| AUD-16.03 | [renderWaveRhythmPattern.ck](Silence-Click-Tracks-and-DTMF/renderWaveRhythmPattern.ck) |
| AUD-16.04 | [renderWaveClickTrack.ck](Silence-Click-Tracks-and-DTMF/renderWaveClickTrack.ck) |

<a id="aud-17"></a>

## Programmable Audio Synthesis (AUD-17)

| Capability | Example |
| --- | --- |
| AUD-17.01 | [synthesizeWavePluckedString.ck](Programmable-Audio-Synthesis/synthesizeWavePluckedString.ck) |
| AUD-17.02 | [synthesizeWaveDrum.ck](Programmable-Audio-Synthesis/synthesizeWaveDrum.ck) |
| AUD-17.03 | [sequenceWavePercussionSample.ck](Programmable-Audio-Synthesis/sequenceWavePercussionSample.ck) |
| AUD-17.04 | [implementCustomWaveGenerator.ck](Programmable-Audio-Synthesis/implementCustomWaveGenerator.ck) |

<a id="aud-18"></a>

## Wave Gain and Polarity (AUD-18)

| Capability | Example |
| --- | --- |
| AUD-18.01 | [applyLinearWaveGain.ck](Wave-Gain-and-Polarity/applyLinearWaveGain.ck) |
| AUD-18.02 | [applyWaveGainInDecibels.ck](Wave-Gain-and-Polarity/applyWaveGainInDecibels.ck) |
| AUD-18.03 | [invertWavePolarity.ck](Wave-Gain-and-Polarity/invertWavePolarity.ck) |

<a id="aud-19"></a>

## Wave Peak Normalization and DC Offset (AUD-19)

| Capability | Example |
| --- | --- |
| AUD-19.01 | [normalizeWavePeak.ck](Wave-Peak-Normalization-and-DC-Offset/normalizeWavePeak.ck) |
| AUD-19.02 | [removeWaveDcOffset.ck](Wave-Peak-Normalization-and-DC-Offset/removeWaveDcOffset.ck) |
| AUD-19.03 | [normalizeWaveChannelsIndependently.ck](Wave-Peak-Normalization-and-DC-Offset/normalizeWaveChannelsIndependently.ck) |

<a id="aud-20"></a>

## Wave Loudness Measurement and Normalization (AUD-20)

| Capability | Example |
| --- | --- |
| AUD-20.01 | [measureWaveIntegratedLoudness.ck](Wave-Loudness-Measurement-and-Normalization/measureWaveIntegratedLoudness.ck) |
| AUD-20.02 | [measureWaveRms.ck](Wave-Loudness-Measurement-and-Normalization/measureWaveRms.ck) |
| AUD-20.03 | [normalizeWavePerceivedLoudness.ck](Wave-Loudness-Measurement-and-Normalization/normalizeWavePerceivedLoudness.ck) |

<a id="aud-21"></a>

## Wave Dynamic Range Compression (AUD-21)

| Capability | Example |
| --- | --- |
| AUD-21.01 | [setWaveCompressorThreshold.ck](Wave-Dynamic-Range-Compression/setWaveCompressorThreshold.ck) |
| AUD-21.02 | [setWaveCompressorRatio.ck](Wave-Dynamic-Range-Compression/setWaveCompressorRatio.ck) |
| AUD-21.03 | [setWaveCompressorAttack.ck](Wave-Dynamic-Range-Compression/setWaveCompressorAttack.ck) |
| AUD-21.04 | [setWaveCompressorRelease.ck](Wave-Dynamic-Range-Compression/setWaveCompressorRelease.ck) |
| AUD-21.05 | [softenWaveCompressorKnee.ck](Wave-Dynamic-Range-Compression/softenWaveCompressorKnee.ck) |
| AUD-21.06 | [addWaveCompressorMakeupGain.ck](Wave-Dynamic-Range-Compression/addWaveCompressorMakeupGain.ck) |

<a id="aud-22"></a>

## Wave Peak Limiting (AUD-22)

| Capability | Example |
| --- | --- |
| AUD-22.01 | [limitWavePeaks.ck](Wave-Peak-Limiting/limitWavePeaks.ck) |
| AUD-22.02 | [setWaveLimiterCeiling.ck](Wave-Peak-Limiting/setWaveLimiterCeiling.ck) |
| AUD-22.03 | [setWaveLimiterRelease.ck](Wave-Peak-Limiting/setWaveLimiterRelease.ck) |

<a id="aud-23"></a>

## Wave Gating and Sidechain Ducking (AUD-23)

| Capability | Example |
| --- | --- |
| AUD-23.01 | [gateWaveNoise.ck](Wave-Gating-and-Sidechain-Ducking/gateWaveNoise.ck) |
| AUD-23.02 | [duckWaveUnderSidechain.ck](Wave-Gating-and-Sidechain-Ducking/duckWaveUnderSidechain.ck) |
| AUD-23.03 | [chooseWaveDuckingControl.ck](Wave-Gating-and-Sidechain-Ducking/chooseWaveDuckingControl.ck) |

<a id="aud-24"></a>

## Wave Frequency Filters (AUD-24)

| Capability | Example |
| --- | --- |
| AUD-24.01 | [lowPassWave.ck](Wave-Frequency-Filters/lowPassWave.ck) |
| AUD-24.02 | [highPassWave.ck](Wave-Frequency-Filters/highPassWave.ck) |
| AUD-24.03 | [bandPassWave.ck](Wave-Frequency-Filters/bandPassWave.ck) |
| AUD-24.04 | [bandStopWave.ck](Wave-Frequency-Filters/bandStopWave.ck) |

<a id="aud-25"></a>

## Wave Filter Design (AUD-25)

| Capability | Example |
| --- | --- |
| AUD-25.01 | [filterWaveButterworth.ck](Wave-Filter-Design/filterWaveButterworth.ck) |
| AUD-25.02 | [filterWaveChebyshevOne.ck](Wave-Filter-Design/filterWaveChebyshevOne.ck) |
| AUD-25.03 | [filterWaveChebyshevTwo.ck](Wave-Filter-Design/filterWaveChebyshevTwo.ck) |
| AUD-25.04 | [chooseWaveFilterOrder.ck](Wave-Filter-Design/chooseWaveFilterOrder.ck) |

<a id="aud-26"></a>

## Wave Graphic Equalization (AUD-26)

| Capability | Example |
| --- | --- |
| AUD-26.01 | [chooseWaveEqBands.ck](Wave-Graphic-Equalization/chooseWaveEqBands.ck) |
| AUD-26.02 | [setWaveGraphicEqGain.ck](Wave-Graphic-Equalization/setWaveGraphicEqGain.ck) |
| AUD-26.03 | [interpolateWaveGraphicEqCurve.ck](Wave-Graphic-Equalization/interpolateWaveGraphicEqCurve.ck) |

<a id="aud-27"></a>

## Wave Parametric Equalization (AUD-27)

| Capability | Example |
| --- | --- |
| AUD-27.01 | [tuneWaveParametricCenter.ck](Wave-Parametric-Equalization/tuneWaveParametricCenter.ck) |
| AUD-27.02 | [cutWaveParametricGain.ck](Wave-Parametric-Equalization/cutWaveParametricGain.ck) |
| AUD-27.03 | [narrowWaveParametricQ.ck](Wave-Parametric-Equalization/narrowWaveParametricQ.ck) |
| AUD-27.04 | [applyWaveShelvingEq.ck](Wave-Parametric-Equalization/applyWaveShelvingEq.ck) |

<a id="aud-28"></a>

## Wave Frequency Response (AUD-28)

| Capability | Example |
| --- | --- |
| AUD-28.01 | [applyArbitraryWaveResponse.ck](Wave-Frequency-Response/applyArbitraryWaveResponse.ck) |
| AUD-28.02 | [importWaveFrequencyResponse.ck](Wave-Frequency-Response/importWaveFrequencyResponse.ck) |
| AUD-28.03 | [reuseWaveFrequencyResponse.ck](Wave-Frequency-Response/reuseWaveFrequencyResponse.ck) |

<a id="aud-29"></a>

## Wave Noise Profile Reduction (AUD-29)

| Capability | Example |
| --- | --- |
| AUD-29.01 | [learnWaveNoiseProfile.ck](Wave-Noise-Profile-Reduction/learnWaveNoiseProfile.ck) |
| AUD-29.02 | [reduceWaveProfiledNoise.ck](Wave-Noise-Profile-Reduction/reduceWaveProfiledNoise.ck) |
| AUD-29.03 | [setWaveNoiseSensitivity.ck](Wave-Noise-Profile-Reduction/setWaveNoiseSensitivity.ck) |
| AUD-29.04 | [smoothWaveNoiseReduction.ck](Wave-Noise-Profile-Reduction/smoothWaveNoiseReduction.ck) |

<a id="aud-30"></a>

## Wave Click and Crackle Repair (AUD-30)

| Capability | Example |
| --- | --- |
| AUD-30.01 | [removeWaveClick.ck](Wave-Click-and-Crackle-Repair/removeWaveClick.ck) |
| AUD-30.02 | [removeWaveCrackle.ck](Wave-Click-and-Crackle-Repair/removeWaveCrackle.ck) |
| AUD-30.03 | [repairWaveDiscontinuity.ck](Wave-Click-and-Crackle-Repair/repairWaveDiscontinuity.ck) |

<a id="aud-31"></a>

## Missing Wave Sample Reconstruction (AUD-31)

| Capability | Example |
| --- | --- |
| AUD-31.01 | [reconstructMissingWaveSamples.ck](Missing-Wave-Sample-Reconstruction/reconstructMissingWaveSamples.ck) |

<a id="aud-33"></a>

## Wave Hum and Harmonic Removal (AUD-33)

| Capability | Example |
| --- | --- |
| AUD-33.01 | [removeWaveMainsHum.ck](Wave-Hum-and-Harmonic-Removal/removeWaveMainsHum.ck) |
| AUD-33.02 | [notchWaveFrequency.ck](Wave-Hum-and-Harmonic-Removal/notchWaveFrequency.ck) |
| AUD-33.03 | [suppressUnwantedWaveHarmonics.ck](Wave-Hum-and-Harmonic-Removal/suppressUnwantedWaveHarmonics.ck) |

<a id="aud-34"></a>

## Wave De Essing (AUD-34)

| Capability | Example |
| --- | --- |
| AUD-34.01 | [attenuateWaveSibilance.ck](Wave-De-Essing/attenuateWaveSibilance.ck) |

<a id="aud-35"></a>

## Wave Pitch Shifting (AUD-35)

| Capability | Example |
| --- | --- |
| AUD-35.01 | [transposeWaveAtFixedDuration.ck](Wave-Pitch-Shifting/transposeWaveAtFixedDuration.ck) |

<a id="aud-36"></a>

## Wave Time Stretching (AUD-36)

| Capability | Example |
| --- | --- |
| AUD-36.01 | [stretchWaveAtFixedPitch.ck](Wave-Time-Stretching/stretchWaveAtFixedPitch.ck) |

<a id="aud-37"></a>

## Wave Speed and Pitch Changes (AUD-37)

| Capability | Example |
| --- | --- |
| AUD-37.01 | [changeWaveSpeedAndPitch.ck](Wave-Speed-and-Pitch-Changes/changeWaveSpeedAndPitch.ck) |

<a id="aud-38"></a>

## Wave Tempo and Pitch Ramps (AUD-38)

| Capability | Example |
| --- | --- |
| AUD-38.01 | [rampWaveTempo.ck](Wave-Tempo-and-Pitch-Ramps/rampWaveTempo.ck) |
| AUD-38.02 | [rampWavePitch.ck](Wave-Tempo-and-Pitch-Ramps/rampWavePitch.ck) |

<a id="aud-39"></a>

## Wave Resampling and Reversal (AUD-39)

| Capability | Example |
| --- | --- |
| AUD-39.01 | [reverseWaveFrames.ck](Wave-Resampling-and-Reversal/reverseWaveFrames.ck) |
| AUD-39.02 | [repeatWaveBuffer.ck](Wave-Resampling-and-Reversal/repeatWaveBuffer.ck) |
| AUD-39.03 | [resampleWaveBuffer.ck](Wave-Resampling-and-Reversal/resampleWaveBuffer.ck) |
| AUD-39.04 | [convertWaveSampleRate.ck](Wave-Resampling-and-Reversal/convertWaveSampleRate.ck) |

<a id="aud-40"></a>

## Wave Fades (AUD-40)

| Capability | Example |
| --- | --- |
| AUD-40.01 | [fadeWaveIn.ck](Wave-Fades/fadeWaveIn.ck) |
| AUD-40.02 | [fadeWaveOut.ck](Wave-Fades/fadeWaveOut.ck) |
| AUD-40.03 | [shapeWaveFadeCurve.ck](Wave-Fades/shapeWaveFadeCurve.ck) |

<a id="aud-41"></a>

## Wave Overlap and Crossfading (AUD-41)

| Capability | Example |
| --- | --- |
| AUD-41.01 | [overlapWaveClips.ck](Wave-Overlap-and-Crossfading/overlapWaveClips.ck) |
| AUD-41.02 | [overlapWaveTracks.ck](Wave-Overlap-and-Crossfading/overlapWaveTracks.ck) |
| AUD-41.03 | [useComplementaryWaveCrossfadeGains.ck](Wave-Overlap-and-Crossfading/useComplementaryWaveCrossfadeGains.ck) |

<a id="aud-42"></a>

## Wave Delay and Echo (AUD-42)

| Capability | Example |
| --- | --- |
| AUD-42.01 | [echoWaveImpulse.ck](Wave-Delay-and-Echo/echoWaveImpulse.ck) |
| AUD-42.02 | [applyMultipleWaveDelayTaps.ck](Wave-Delay-and-Echo/applyMultipleWaveDelayTaps.ck) |
| AUD-42.03 | [feedBackWaveDelay.ck](Wave-Delay-and-Echo/feedBackWaveDelay.ck) |
| AUD-42.04 | [repeatWaveImpulseRhythmically.ck](Wave-Delay-and-Echo/repeatWaveImpulseRhythmically.ck) |

<a id="aud-43"></a>

## Wave Reverberation (AUD-43)

| Capability | Example |
| --- | --- |
| AUD-43.01 | [renderWaveReverb.ck](Wave-Reverberation/renderWaveReverb.ck) |
| AUD-43.02 | [setWaveReverbPreDelay.ck](Wave-Reverberation/setWaveReverbPreDelay.ck) |
| AUD-43.03 | [setWaveReverbDecay.ck](Wave-Reverberation/setWaveReverbDecay.ck) |
| AUD-43.04 | [dampWaveReverb.ck](Wave-Reverberation/dampWaveReverb.ck) |
| AUD-43.05 | [mixDryAndWetWaveReverb.ck](Wave-Reverberation/mixDryAndWetWaveReverb.ck) |

<a id="aud-44"></a>

## Wave Distortion and Saturation (AUD-44)

| Capability | Example |
| --- | --- |
| AUD-44.01 | [clipWavePeaks.ck](Wave-Distortion-and-Saturation/clipWavePeaks.ck) |
| AUD-44.02 | [saturateWaveSoftly.ck](Wave-Distortion-and-Saturation/saturateWaveSoftly.ck) |
| AUD-44.03 | [shapeWaveWithCubicCurve.ck](Wave-Distortion-and-Saturation/shapeWaveWithCubicCurve.ck) |
| AUD-44.04 | [generateWaveHarmonics.ck](Wave-Distortion-and-Saturation/generateWaveHarmonics.ck) |

<a id="aud-45"></a>

## Wave Modulation and Vocoding (AUD-45)

| Capability | Example |
| --- | --- |
| AUD-45.01 | [applyWavePhaser.ck](Wave-Modulation-and-Vocoding/applyWavePhaser.ck) |
| AUD-45.02 | [applyWaveWah.ck](Wave-Modulation-and-Vocoding/applyWaveWah.ck) |
| AUD-45.03 | [renderWaveVocoder.ck](Wave-Modulation-and-Vocoding/renderWaveVocoder.ck) |
| AUD-45.04 | [applyWaveTremolo.ck](Wave-Modulation-and-Vocoding/applyWaveTremolo.ck) |

<a id="aud-46"></a>

## Wave Signal Statistics (AUD-46)

| Capability | Example |
| --- | --- |
| AUD-46.01 | [measureWaveMinimum.ck](Wave-Signal-Statistics/measureWaveMinimum.ck) |
| AUD-46.02 | [measureWaveMaximum.ck](Wave-Signal-Statistics/measureWaveMaximum.ck) |
| AUD-46.03 | [measureWaveAbsolutePeak.ck](Wave-Signal-Statistics/measureWaveAbsolutePeak.ck) |
| AUD-46.04 | [measureWaveMean.ck](Wave-Signal-Statistics/measureWaveMean.ck) |
| AUD-46.05 | [measureWaveIntervalRms.ck](Wave-Signal-Statistics/measureWaveIntervalRms.ck) |
| AUD-46.06 | [measureWaveDcOffset.ck](Wave-Signal-Statistics/measureWaveDcOffset.ck) |

<a id="aud-47"></a>

## Wave Spectrum and Correlation Analysis (AUD-47)

| Capability | Example |
| --- | --- |
| AUD-47.01 | [findWaveFrequencyWithFft.ck](Wave-Spectrum-and-Correlation-Analysis/findWaveFrequencyWithFft.ck) |
| AUD-47.02 | [measureWaveSpectrumAmplitude.ck](Wave-Spectrum-and-Correlation-Analysis/measureWaveSpectrumAmplitude.ck) |
| AUD-47.03 | [measureWaveSpectrumPower.ck](Wave-Spectrum-and-Correlation-Analysis/measureWaveSpectrumPower.ck) |
| AUD-47.04 | [measureWaveAutocorrelation.ck](Wave-Spectrum-and-Correlation-Analysis/measureWaveAutocorrelation.ck) |
| AUD-47.05 | [computeWaveRealCepstrum.ck](Wave-Spectrum-and-Correlation-Analysis/computeWaveRealCepstrum.ck) |

<a id="aud-48"></a>

## Wave Beat and Attack Detection (AUD-48)

| Capability | Example |
| --- | --- |
| AUD-48.01 | [detectWaveAttacks.ck](Wave-Beat-and-Attack-Detection/detectWaveAttacks.ck) |
| AUD-48.02 | [estimateWaveBeatGrid.ck](Wave-Beat-and-Attack-Detection/estimateWaveBeatGrid.ck) |
| AUD-48.03 | [listWaveRhythmEvents.ck](Wave-Beat-and-Attack-Detection/listWaveRhythmEvents.ck) |

<a id="aud-49"></a>

## Wave Activity and Silence Detection (AUD-49)

| Capability | Example |
| --- | --- |
| AUD-49.01 | [segmentWaveByActivity.ck](Wave-Activity-and-Silence-Detection/segmentWaveByActivity.ck) |
| AUD-49.02 | [findWaveSilentRegions.ck](Wave-Activity-and-Silence-Detection/findWaveSilentRegions.ck) |
| AUD-49.03 | [findWaveActiveRegions.ck](Wave-Activity-and-Silence-Detection/findWaveActiveRegions.ck) |

<a id="aud-50"></a>

## Wave Voice to Noise Analysis (AUD-50)

| Capability | Example |
| --- | --- |
| AUD-50.02 | [measureWaveVoiceToNoiseContrast.ck](Wave-Voice-to-Noise-Analysis/measureWaveVoiceToNoiseContrast.ck) |

<a id="aud-51"></a>

## Wave Analysis Data Export (AUD-51)

| Capability | Example |
| --- | --- |
| AUD-51.01 | [exportWaveSamplesTsv.ck](Wave-Analysis-Data-Export/exportWaveSamplesTsv.ck) |
| AUD-51.02 | [exportWaveMarkersTsv.ck](Wave-Analysis-Data-Export/exportWaveMarkersTsv.ck) |
| AUD-51.03 | [exportWaveIntervalsTsv.ck](Wave-Analysis-Data-Export/exportWaveIntervalsTsv.ck) |
| AUD-51.04 | [exportWaveNumericResultsTsv.ck](Wave-Analysis-Data-Export/exportWaveNumericResultsTsv.ck) |

<a id="aud-52"></a>

## Wave Spectral Visualization (AUD-52)

| Capability | Example |
| --- | --- |
| AUD-52.01 | [mapWaveTimeAndFrequency.ck](Wave-Spectral-Visualization/mapWaveTimeAndFrequency.ck) |
| AUD-52.02 | [compareWaveSpectralWindows.ck](Wave-Spectral-Visualization/compareWaveSpectralWindows.ck) |
| AUD-52.03 | [mapWaveSpectrumOnLinearAxis.ck](Wave-Spectral-Visualization/mapWaveSpectrumOnLinearAxis.ck) |
| AUD-52.04 | [mapWaveSpectrumOnLogAxis.ck](Wave-Spectral-Visualization/mapWaveSpectrumOnLogAxis.ck) |

<a id="aud-53"></a>

## Wave Time Frequency Selection (AUD-53)

| Capability | Example |
| --- | --- |
| AUD-53.01 | [editWaveTimeFrequencyRectangle.ck](Wave-Time-Frequency-Selection/editWaveTimeFrequencyRectangle.ck) |

<a id="aud-54"></a>

## Wave Spectral Region Editing (AUD-54)

| Capability | Example |
| --- | --- |
| AUD-54.01 | [deleteWaveSpectralRegion.ck](Wave-Spectral-Region-Editing/deleteWaveSpectralRegion.ck) |
| AUD-54.02 | [attenuateWaveSpectralRegion.ck](Wave-Spectral-Region-Editing/attenuateWaveSpectralRegion.ck) |
| AUD-54.03 | [amplifyWaveSpectralRegion.ck](Wave-Spectral-Region-Editing/amplifyWaveSpectralRegion.ck) |
| AUD-54.04 | [filterWaveSpectralRegions.ck](Wave-Spectral-Region-Editing/filterWaveSpectralRegions.ck) |

<a id="aud-55"></a>

## Wave Spectral Resynthesis (AUD-55)

| Capability | Example |
| --- | --- |
| AUD-55.01 | [resynthesizeAudio.ck](Wave-Spectral-Resynthesis/resynthesizeAudio.ck) |
| AUD-55.02 | [chooseWaveResynthesisWindow.ck](Wave-Spectral-Resynthesis/chooseWaveResynthesisWindow.ck) |
| AUD-55.03 | [changeSpectralOverlap.ck](Wave-Spectral-Resynthesis/changeSpectralOverlap.ck) |

<a id="aud-56"></a>

## Audio Capture Sources and Channels (AUD-56)

| Capability | Example |
| --- | --- |
| AUD-56.01 | [captureMono.ck](Audio-Capture-Sources-and-Channels/captureMono.ck) |
| AUD-56.02 | [captureStereo.ck](Audio-Capture-Sources-and-Channels/captureStereo.ck) |
| AUD-56.03 | [captureMultichannel.ck](Audio-Capture-Sources-and-Channels/captureMultichannel.ck) |
| AUD-56.04 | [selectCaptureSource.ck](Audio-Capture-Sources-and-Channels/selectCaptureSource.ck) |

<a id="aud-57"></a>

## Audio Capture Timing and Triggers (AUD-57)

| Capability | Example |
| --- | --- |
| AUD-57.01 | [scheduleAudioCapture.ck](Audio-Capture-Timing-and-Triggers/scheduleAudioCapture.ck) |
| AUD-57.02 | [triggerAudioCapture.ck](Audio-Capture-Timing-and-Triggers/triggerAudioCapture.ck) |
| AUD-57.03 | [setCaptureDuration.ck](Audio-Capture-Timing-and-Triggers/setCaptureDuration.ck) |

<a id="aud-58"></a>

## Wave Audio Playback (AUD-58)

| Capability | Example |
| --- | --- |
| AUD-58.01 | [playAudioInterval.ck](Wave-Audio-Playback/playAudioInterval.ck) |
| AUD-58.02 | [loopWavePlayback.ck](Wave-Audio-Playback/loopWavePlayback.ck) |
| AUD-58.03 | [setWavePlaybackSpeed.ck](Wave-Audio-Playback/setWavePlaybackSpeed.ck) |
| AUD-58.04 | [soloAudioChannel.ck](Wave-Audio-Playback/soloAudioChannel.ck) |

<a id="aud-59"></a>

## Audio Overdub and Latency (AUD-59)

| Capability | Example |
| --- | --- |
| AUD-59.01 | [measureAudioLatency.ck](Audio-Overdub-and-Latency/measureAudioLatency.ck) |
| AUD-59.02 | [overdubAudioBuffer.ck](Audio-Overdub-and-Latency/overdubAudioBuffer.ck) |
| AUD-59.03 | [alignAudioOverdub.ck](Audio-Overdub-and-Latency/alignAudioOverdub.ck) |

<a id="aud-60"></a>

## Uncompressed Audio File Exchange (AUD-60)

| Capability | Example |
| --- | --- |
| AUD-60.01 | [roundTripWav.ck](Uncompressed-Audio-File-Exchange/roundTripWav.ck) |
| AUD-60.02 | [roundTripAiff.ck](Uncompressed-Audio-File-Exchange/roundTripAiff.ck) |
| AUD-60.03 | [roundTripAu.ck](Uncompressed-Audio-File-Exchange/roundTripAu.ck) |

<a id="aud-61"></a>

## Compressed Audio File Exchange (AUD-61)

| Capability | Example |
| --- | --- |
| AUD-61.01 | [roundTripFlac.ck](Compressed-Audio-File-Exchange/roundTripFlac.ck) |
| AUD-61.02 | [roundTripMp3.ck](Compressed-Audio-File-Exchange/roundTripMp3.ck) |
| AUD-61.03 | [roundTripVorbis.ck](Compressed-Audio-File-Exchange/roundTripVorbis.ck) |
| AUD-61.04 | [roundTripOpus.ck](Compressed-Audio-File-Exchange/roundTripOpus.ck) |
| AUD-61.05 | [transcodeAdtsAac.ck](Compressed-Audio-File-Exchange/transcodeAdtsAac.ck) |
| AUD-61.06 | [transcodeM4a.ck](Compressed-Audio-File-Exchange/transcodeM4a.ck) |
| AUD-61.07 | [transcodeWma.ck](Compressed-Audio-File-Exchange/transcodeWma.ck) |

<a id="aud-62"></a>

## Audio File Metadata and Cue Markers (AUD-62)

| Capability | Example |
| --- | --- |
| AUD-62.01 | [tagWavTitle.ck](Audio-File-Metadata-and-Cue-Markers/tagWavTitle.ck) |
| AUD-62.02 | [tagWavArtist.ck](Audio-File-Metadata-and-Cue-Markers/tagWavArtist.ck) |
| AUD-62.03 | [tagWavAlbum.ck](Audio-File-Metadata-and-Cue-Markers/tagWavAlbum.ck) |
| AUD-62.04 | [tagWavDate.ck](Audio-File-Metadata-and-Cue-Markers/tagWavDate.ck) |
| AUD-62.05 | [tagWavGenre.ck](Audio-File-Metadata-and-Cue-Markers/tagWavGenre.ck) |
| AUD-62.06 | [tagWavComment.ck](Audio-File-Metadata-and-Cue-Markers/tagWavComment.ck) |
| AUD-62.07 | [writeWavCueFrames.ck](Audio-File-Metadata-and-Cue-Markers/writeWavCueFrames.ck) |

<a id="aud-63"></a>

## Wave PCM Export and Dithering (AUD-63)

| Capability | Example |
| --- | --- |
| AUD-63.01 | [export24BitPcm.ck](Wave-PCM-Export-and-Dithering/export24BitPcm.ck) |
| AUD-63.02 | [exportWaveAtSelectedSampleRate.ck](Wave-PCM-Export-and-Dithering/exportWaveAtSelectedSampleRate.ck) |
| AUD-63.03 | [ditherPcmExport.ck](Wave-PCM-Export-and-Dithering/ditherPcmExport.ck) |
| AUD-63.04 | [exportAudioRanges.ck](Wave-PCM-Export-and-Dithering/exportAudioRanges.ck) |
| AUD-63.05 | [exportAudioSelection.ck](Wave-PCM-Export-and-Dithering/exportAudioSelection.ck) |

<a id="aud-64"></a>

## Wave Audio Effect Chains (AUD-64)

| Capability | Example |
| --- | --- |
| AUD-64.01 | [reuseAudioEffect.ck](Wave-Audio-Effect-Chains/reuseAudioEffect.ck) |
| AUD-64.02 | [chainAudioEffects.ck](Wave-Audio-Effect-Chains/chainAudioEffects.ck) |
| AUD-64.03 | [bypassAudioEffect.ck](Wave-Audio-Effect-Chains/bypassAudioEffect.ck) |
| AUD-64.04 | [reorderAudioEffects.ck](Wave-Audio-Effect-Chains/reorderAudioEffects.ck) |

<a id="aud-67"></a>

## Wave Audio Backup and Recovery (AUD-67)

| Capability | Example |
| --- | --- |
| AUD-67.03 | [recoverWaveFromBackup.ck](Wave-Audio-Backup-and-Recovery/recoverWaveFromBackup.ck) |

<a id="bld-01"></a>

## Model Scenes (BLD-01)

| Capability | Example |
| --- | --- |
| BLD-01.01 | [createModelScene.ck](Model-Scenes/createModelScene.ck) |
| BLD-01.02 | [removeModelScene.ck](Model-Scenes/removeModelScene.ck) |
| BLD-01.03 | [createMultipleModelScenes.ck](Model-Scenes/createMultipleModelScenes.ck) |
| BLD-01.04 | [duplicateModelScene.ck](Model-Scenes/duplicateModelScene.ck) |
| BLD-01.05 | [setModelSceneEnvironment.ck](Model-Scenes/setModelSceneEnvironment.ck) |
| BLD-01.06 | [chooseModelSceneUnitScale.ck](Model-Scenes/chooseModelSceneUnitScale.ck) |

<a id="bld-02"></a>

## Model Mesh Objects and Instances (BLD-02)

| Capability | Example |
| --- | --- |
| BLD-02.01 | [createModelMeshObject.ck](Model-Mesh-Objects-and-Instances/createModelMeshObject.ck) |
| BLD-02.02 | [removeModelMeshObject.ck](Model-Mesh-Objects-and-Instances/removeModelMeshObject.ck) |
| BLD-02.03 | [cloneModelMeshIndependently.ck](Model-Mesh-Objects-and-Instances/cloneModelMeshIndependently.ck) |
| BLD-02.04 | [shareModelInstanceGeometry.ck](Model-Mesh-Objects-and-Instances/shareModelInstanceGeometry.ck) |
| BLD-02.05 | [convertChuGLGeometryToModel.ck](Model-Mesh-Objects-and-Instances/convertChuGLGeometryToModel.ck) |

<a id="bld-03"></a>

## Model Object Collections (BLD-03)

| Capability | Example |
| --- | --- |
| BLD-03.01 | [createModelObjectCollection.ck](Model-Object-Collections/createModelObjectCollection.ck) |
| BLD-03.02 | [addModelObjectToCollection.ck](Model-Object-Collections/addModelObjectToCollection.ck) |
| BLD-03.03 | [nestModelObjectCollections.ck](Model-Object-Collections/nestModelObjectCollections.ck) |
| BLD-03.04 | [instantiateModelCollection.ck](Model-Object-Collections/instantiateModelCollection.ck) |
| BLD-03.05 | [shareModelCollectionAcrossParents.ck](Model-Object-Collections/shareModelCollectionAcrossParents.ck) |

<a id="bld-04"></a>

## Model Object Transforms (BLD-04)

| Capability | Example |
| --- | --- |
| BLD-04.01 | [readModelLocalCoordinates.ck](Model-Object-Transforms/readModelLocalCoordinates.ck) |
| BLD-04.02 | [readModelWorldCoordinates.ck](Model-Object-Transforms/readModelWorldCoordinates.ck) |
| BLD-04.03 | [translateModelObject.ck](Model-Object-Transforms/translateModelObject.ck) |
| BLD-04.04 | [rotateModelObjectWithEulerAngles.ck](Model-Object-Transforms/rotateModelObjectWithEulerAngles.ck) |
| BLD-04.05 | [rotateModelObjectWithQuaternion.ck](Model-Object-Transforms/rotateModelObjectWithQuaternion.ck) |
| BLD-04.06 | [scaleModelObjectByAxis.ck](Model-Object-Transforms/scaleModelObjectByAxis.ck) |
| BLD-04.07 | [exportModelWorldTransformMatrix.ck](Model-Object-Transforms/exportModelWorldTransformMatrix.ck) |
| BLD-04.08 | [composeModelParentChildTransforms.ck](Model-Object-Transforms/composeModelParentChildTransforms.ck) |
| BLD-04.09 | [pivotModelObjectAroundAnchor.ck](Model-Object-Transforms/pivotModelObjectAroundAnchor.ck) |

<a id="bld-05"></a>

## Model Hierarchy and Parenting (BLD-05)

| Capability | Example |
| --- | --- |
| BLD-05.01 | [assignModelObjectParent.ck](Model-Hierarchy-and-Parenting/assignModelObjectParent.ck) |
| BLD-05.02 | [detachModelObjectParent.ck](Model-Hierarchy-and-Parenting/detachModelObjectParent.ck) |
| BLD-05.03 | [inheritModelParentTransform.ck](Model-Hierarchy-and-Parenting/inheritModelParentTransform.ck) |
| BLD-05.04 | [reparentModelWithoutMovingIt.ck](Model-Hierarchy-and-Parenting/reparentModelWithoutMovingIt.ck) |
| BLD-05.05 | [attachModelObjectToBone.ck](Model-Hierarchy-and-Parenting/attachModelObjectToBone.ck) |
| BLD-05.06 | [attachModelObjectToVertex.ck](Model-Hierarchy-and-Parenting/attachModelObjectToVertex.ck) |

<a id="bld-06"></a>

## Model View Layers and Visibility (BLD-06)

| Capability | Example |
| --- | --- |
| BLD-06.01 | [instantiateModelViewLayer.ck](Model-View-Layers-and-Visibility/instantiateModelViewLayer.ck) |
| BLD-06.02 | [excludeModelObjectFromView.ck](Model-View-Layers-and-Visibility/excludeModelObjectFromView.ck) |
| BLD-06.03 | [excludeModelCollectionFromView.ck](Model-View-Layers-and-Visibility/excludeModelCollectionFromView.ck) |
| BLD-06.04 | [isolateModelObjectProgrammatically.ck](Model-View-Layers-and-Visibility/isolateModelObjectProgrammatically.ck) |

<a id="bld-07"></a>

## Model Mesh Primitives (BLD-07)

| Capability | Example |
| --- | --- |
| BLD-07.01 | [createModelCubePrimitive.ck](Model-Mesh-Primitives/createModelCubePrimitive.ck) |
| BLD-07.02 | [createModelUvSpherePrimitive.ck](Model-Mesh-Primitives/createModelUvSpherePrimitive.ck) |
| BLD-07.03 | [createModelIcospherePrimitive.ck](Model-Mesh-Primitives/createModelIcospherePrimitive.ck) |
| BLD-07.04 | [createModelCylinderPrimitive.ck](Model-Mesh-Primitives/createModelCylinderPrimitive.ck) |
| BLD-07.05 | [createModelConePrimitive.ck](Model-Mesh-Primitives/createModelConePrimitive.ck) |
| BLD-07.06 | [createModelTorusPrimitive.ck](Model-Mesh-Primitives/createModelTorusPrimitive.ck) |
| BLD-07.07 | [createModelPlanePrimitive.ck](Model-Mesh-Primitives/createModelPlanePrimitive.ck) |
| BLD-07.08 | [createModelGridPrimitive.ck](Model-Mesh-Primitives/createModelGridPrimitive.ck) |

<a id="bld-08"></a>

## Model Mesh Topology (BLD-08)

| Capability | Example |
| --- | --- |
| BLD-08.01 | [inspectModelMeshVertices.ck](Model-Mesh-Topology/inspectModelMeshVertices.ck) |
| BLD-08.02 | [exportModelMeshEdges.ck](Model-Mesh-Topology/exportModelMeshEdges.ck) |
| BLD-08.03 | [readModelMeshFaceIndices.ck](Model-Mesh-Topology/readModelMeshFaceIndices.ck) |
| BLD-08.04 | [exportModelTriangleTopology.ck](Model-Mesh-Topology/exportModelTriangleTopology.ck) |
| BLD-08.05 | [createModelQuadFace.ck](Model-Mesh-Topology/createModelQuadFace.ck) |
| BLD-08.06 | [createModelNgonFace.ck](Model-Mesh-Topology/createModelNgonFace.ck) |

<a id="bld-09"></a>

## Model Face and Edge Editing (BLD-09)

| Capability | Example |
| --- | --- |
| BLD-09.01 | [extrudeModelMeshFace.ck](Model-Face-and-Edge-Editing/extrudeModelMeshFace.ck) |
| BLD-09.02 | [insetModelMeshFace.ck](Model-Face-and-Edge-Editing/insetModelMeshFace.ck) |
| BLD-09.03 | [duplicateModelSelectedFaces.ck](Model-Face-and-Edge-Editing/duplicateModelSelectedFaces.ck) |
| BLD-09.04 | [connectModelFaceVertices.ck](Model-Face-and-Edge-Editing/connectModelFaceVertices.ck) |
| BLD-09.05 | [bridgeModelBoundaryLoops.ck](Model-Face-and-Edge-Editing/bridgeModelBoundaryLoops.ck) |
| BLD-09.06 | [fillModelBoundaryFace.ck](Model-Face-and-Edge-Editing/fillModelBoundaryFace.ck) |

<a id="bld-10"></a>

## Model Triangulation and Subdivision (BLD-10)

| Capability | Example |
| --- | --- |
| BLD-10.01 | [subdivideModelMeshTriangles.ck](Model-Triangulation-and-Subdivision/subdivideModelMeshTriangles.ck) |
| BLD-10.02 | [smoothModelCatmullClarkSubdivision.ck](Model-Triangulation-and-Subdivision/smoothModelCatmullClarkSubdivision.ck) |
| BLD-10.03 | [triangulateModelConcavePolygon.ck](Model-Triangulation-and-Subdivision/triangulateModelConcavePolygon.ck) |
| BLD-10.04 | [quadrangulateModelFace.ck](Model-Triangulation-and-Subdivision/quadrangulateModelFace.ck) |

<a id="bld-11"></a>

## Model Mesh Cleanup and Retopology (BLD-11)

| Capability | Example |
| --- | --- |
| BLD-11.01 | [dissolveModelInteriorEdge.ck](Model-Mesh-Cleanup-and-Retopology/dissolveModelInteriorEdge.ck) |
| BLD-11.02 | [mergeModelVertexIntoTarget.ck](Model-Mesh-Cleanup-and-Retopology/mergeModelVertexIntoTarget.ck) |
| BLD-11.03 | [weldModelDuplicateVertices.ck](Model-Mesh-Cleanup-and-Retopology/weldModelDuplicateVertices.ck) |
| BLD-11.04 | [simplifyModelPlanarFaces.ck](Model-Mesh-Cleanup-and-Retopology/simplifyModelPlanarFaces.ck) |
| BLD-11.05 | [projectModelRetopologyGuide.ck](Model-Mesh-Cleanup-and-Retopology/projectModelRetopologyGuide.ck) |

<a id="bld-12"></a>

## Model Mesh Cutting and Sections (BLD-12)

| Capability | Example |
| --- | --- |
| BLD-12.01 | [bisectModelMeshWithPlane.ck](Model-Mesh-Cutting-and-Sections/bisectModelMeshWithPlane.ck) |
| BLD-12.02 | [intersectModelMeshWithCutter.ck](Model-Mesh-Cutting-and-Sections/intersectModelMeshWithCutter.ck) |
| BLD-12.03 | [sectionModelMeshAtPlane.ck](Model-Mesh-Cutting-and-Sections/sectionModelMeshAtPlane.ck) |
| BLD-12.04 | [cutModelMeshWithGeometry.ck](Model-Mesh-Cutting-and-Sections/cutModelMeshWithGeometry.ck) |

<a id="bld-13"></a>

## Model Edge Beveling (BLD-13)

| Capability | Example |
| --- | --- |
| BLD-13.01 | [bevelModelInteriorEdge.ck](Model-Edge-Beveling/bevelModelInteriorEdge.ck) |
| BLD-13.02 | [setModelEdgeBevelRadius.ck](Model-Edge-Beveling/setModelEdgeBevelRadius.ck) |
| BLD-13.03 | [setModelEdgeBevelSegments.ck](Model-Edge-Beveling/setModelEdgeBevelSegments.ck) |
| BLD-13.04 | [shapeModelEdgeBevelProfile.ck](Model-Edge-Beveling/shapeModelEdgeBevelProfile.ck) |

<a id="bld-14"></a>

## Model Solid Boolean Operations (BLD-14)

| Capability | Example |
| --- | --- |
| BLD-14.01 | [uniteModelSolids.ck](Model-Solid-Boolean-Operations/uniteModelSolids.ck) |
| BLD-14.02 | [intersectModelSolids.ck](Model-Solid-Boolean-Operations/intersectModelSolids.ck) |
| BLD-14.03 | [subtractModelSolids.ck](Model-Solid-Boolean-Operations/subtractModelSolids.ck) |
| BLD-14.04 | [combineMultipleModelSolids.ck](Model-Solid-Boolean-Operations/combineMultipleModelSolids.ck) |
| BLD-14.05 | [xorModelSolids.ck](Model-Solid-Boolean-Operations/xorModelSolids.ck) |

<a id="bld-15"></a>

## Model Curves and Profile Extrusion (BLD-15)

| Capability | Example |
| --- | --- |
| BLD-15.01 | [sampleModelBezierCurve.ck](Model-Curves-and-Profile-Extrusion/sampleModelBezierCurve.ck) |
| BLD-15.02 | [sampleModelNurbsCurve.ck](Model-Curves-and-Profile-Extrusion/sampleModelNurbsCurve.ck) |
| BLD-15.03 | [sampleModelPolylineByDistance.ck](Model-Curves-and-Profile-Extrusion/sampleModelPolylineByDistance.ck) |
| BLD-15.04 | [extrudeModelClosedCurve.ck](Model-Curves-and-Profile-Extrusion/extrudeModelClosedCurve.ck) |
| BLD-15.05 | [buildModelFromConcaveProfile.ck](Model-Curves-and-Profile-Extrusion/buildModelFromConcaveProfile.ck) |
| BLD-15.06 | [roundModelPolylineCorner.ck](Model-Curves-and-Profile-Extrusion/roundModelPolylineCorner.ck) |

<a id="bld-16"></a>

## Model Surface Generation (BLD-16)

| Capability | Example |
| --- | --- |
| BLD-16.01 | [sampleModelNurbsSurface.ck](Model-Surface-Generation/sampleModelNurbsSurface.ck) |
| BLD-16.02 | [loftModelProfileSections.ck](Model-Surface-Generation/loftModelProfileSections.ck) |
| BLD-16.03 | [revolveModelProfile.ck](Model-Surface-Generation/revolveModelProfile.ck) |
| BLD-16.04 | [sampleParametricModelSurface.ck](Model-Surface-Generation/sampleParametricModelSurface.ck) |

<a id="bld-17"></a>

## Model Implicit Surfaces (BLD-17)

| Capability | Example |
| --- | --- |
| BLD-17.01 | [extractModelImplicitSurface.ck](Model-Implicit-Surfaces/extractModelImplicitSurface.ck) |
| BLD-17.02 | [setModelIsosurfaceThreshold.ck](Model-Implicit-Surfaces/setModelIsosurfaceThreshold.ck) |
| BLD-17.03 | [fuseModelImplicitFields.ck](Model-Implicit-Surfaces/fuseModelImplicitFields.ck) |

<a id="bld-18"></a>

## Model Text and Glyph Geometry (BLD-18)

| Capability | Example |
| --- | --- |
| BLD-18.01 | [extrudeModelGlyphContours.ck](Model-Text-and-Glyph-Geometry/extrudeModelGlyphContours.ck) |
| BLD-18.02 | [bevelModelTextContours.ck](Model-Text-and-Glyph-Geometry/bevelModelTextContours.ck) |
| BLD-18.03 | [convertModelTextToCurves.ck](Model-Text-and-Glyph-Geometry/convertModelTextToCurves.ck) |
| BLD-18.04 | [triangulateModelTextContours.ck](Model-Text-and-Glyph-Geometry/triangulateModelTextContours.ck) |

<a id="bld-19"></a>

## Model Mesh Generation Modifiers (BLD-19)

| Capability | Example |
| --- | --- |
| BLD-19.01 | [arrayModelMeshWithStep.ck](Model-Mesh-Generation-Modifiers/arrayModelMeshWithStep.ck) |
| BLD-19.02 | [mirrorModelMeshAcrossPlane.ck](Model-Mesh-Generation-Modifiers/mirrorModelMeshAcrossPlane.ck) |
| BLD-19.03 | [screwModelProfile.ck](Model-Mesh-Generation-Modifiers/screwModelProfile.ck) |
| BLD-19.04 | [solidifyModelSurface.ck](Model-Mesh-Generation-Modifiers/solidifyModelSurface.ck) |
| BLD-19.05 | [skinModelBranchGraph.ck](Model-Mesh-Generation-Modifiers/skinModelBranchGraph.ck) |
| BLD-19.06 | [buildModelWireframeVolume.ck](Model-Mesh-Generation-Modifiers/buildModelWireframeVolume.ck) |
| BLD-19.07 | [revealModelFacesInStages.ck](Model-Mesh-Generation-Modifiers/revealModelFacesInStages.ck) |

<a id="bld-20"></a>

## Model Mesh Deformation Modifiers (BLD-20)

| Capability | Example |
| --- | --- |
| BLD-20.01 | [bendModelMeshAxially.ck](Model-Mesh-Deformation-Modifiers/bendModelMeshAxially.ck) |
| BLD-20.02 | [twistModelMeshAxially.ck](Model-Mesh-Deformation-Modifiers/twistModelMeshAxially.ck) |
| BLD-20.03 | [taperModelMeshAxially.ck](Model-Mesh-Deformation-Modifiers/taperModelMeshAxially.ck) |
| BLD-20.04 | [stretchModelMeshAxially.ck](Model-Mesh-Deformation-Modifiers/stretchModelMeshAxially.ck) |
| BLD-20.05 | [deformModelMeshWithLattice.ck](Model-Mesh-Deformation-Modifiers/deformModelMeshWithLattice.ck) |
| BLD-20.06 | [displaceModelVerticesWithOffsets.ck](Model-Mesh-Deformation-Modifiers/displaceModelVerticesWithOffsets.ck) |
| BLD-20.07 | [castModelMeshTowardSphere.ck](Model-Mesh-Deformation-Modifiers/castModelMeshTowardSphere.ck) |
| BLD-20.08 | [warpModelMeshWithLocalFalloff.ck](Model-Mesh-Deformation-Modifiers/warpModelMeshWithLocalFalloff.ck) |
| BLD-20.09 | [applySinusoidalWaveToModel.ck](Model-Mesh-Deformation-Modifiers/applySinusoidalWaveToModel.ck) |

<a id="bld-21"></a>

## Model Mesh Remeshing and Simplification (BLD-21)

| Capability | Example |
| --- | --- |
| BLD-21.01 | [remeshModelWithVoxelSampling.ck](Model-Mesh-Remeshing-and-Simplification/remeshModelWithVoxelSampling.ck) |
| BLD-21.02 | [decimateModelByVertexClusters.ck](Model-Mesh-Remeshing-and-Simplification/decimateModelByVertexClusters.ck) |
| BLD-21.03 | [weldModelSnapshotVertices.ck](Model-Mesh-Remeshing-and-Simplification/weldModelSnapshotVertices.ck) |
| BLD-21.04 | [splitModelMeshHardEdges.ck](Model-Mesh-Remeshing-and-Simplification/splitModelMeshHardEdges.ck) |
| BLD-21.05 | [switchModelSubdivisionResolution.ck](Model-Mesh-Remeshing-and-Simplification/switchModelSubdivisionResolution.ck) |

<a id="bld-22"></a>

## Model Mesh Attributes (BLD-22)

| Capability | Example |
| --- | --- |
| BLD-22.01 | [computeModelWeightedVertexNormals.ck](Model-Mesh-Attributes/computeModelWeightedVertexNormals.ck) |
| BLD-22.02 | [transferModelSurfaceAttributes.ck](Model-Mesh-Attributes/transferModelSurfaceAttributes.ck) |
| BLD-22.03 | [replaceModelSkinWeights.ck](Model-Mesh-Attributes/replaceModelSkinWeights.ck) |
| BLD-22.04 | [transformModelUvAttribute.ck](Model-Mesh-Attributes/transformModelUvAttribute.ck) |

<a id="bld-23"></a>

## Model Procedural Fields (BLD-23)

| Capability | Example |
| --- | --- |
| BLD-23.02 | [defineModelProceduralFunction.ck](Model-Procedural-Fields/defineModelProceduralFunction.ck) |
| BLD-23.03 | [deriveModelVertexAttributesFromField.ck](Model-Procedural-Fields/deriveModelVertexAttributesFromField.ck) |
| BLD-23.04 | [sampleModelProceduralScalarField.ck](Model-Procedural-Fields/sampleModelProceduralScalarField.ck) |
| BLD-23.05 | [groupModelVerticesProcedurally.ck](Model-Procedural-Fields/groupModelVerticesProcedurally.ck) |
| BLD-23.06 | [conditionModelFieldByPosition.ck](Model-Procedural-Fields/conditionModelFieldByPosition.ck) |

<a id="bld-24"></a>

## Model Geometric Distribution (BLD-24)

| Capability | Example |
| --- | --- |
| BLD-24.01 | [sampleRandomModelPlacements.ck](Model-Geometric-Distribution/sampleRandomModelPlacements.ck) |
| BLD-24.02 | [spaceModelPlacementsWithPoissonDisk.ck](Model-Geometric-Distribution/spaceModelPlacementsWithPoissonDisk.ck) |
| BLD-24.03 | [placeModelMeshesOnPoints.ck](Model-Geometric-Distribution/placeModelMeshesOnPoints.ck) |
| BLD-24.04 | [samplePlacementsOnModelSurface.ck](Model-Geometric-Distribution/samplePlacementsOnModelSurface.ck) |
| BLD-24.05 | [convertModelVerticesToPlacements.ck](Model-Geometric-Distribution/convertModelVerticesToPlacements.ck) |

<a id="bld-25"></a>

## Model Sculpting Brushes (BLD-25)

| Capability | Example |
| --- | --- |
| BLD-25.01 | [drawAndSubtractModelSculptStroke.ck](Model-Sculpting-Brushes/drawAndSubtractModelSculptStroke.ck) |
| BLD-25.02 | [smoothLocalModelMesh.ck](Model-Sculpting-Brushes/smoothLocalModelMesh.ck) |
| BLD-25.03 | [flattenLocalModelMesh.ck](Model-Sculpting-Brushes/flattenLocalModelMesh.ck) |
| BLD-25.04 | [creaseLocalModelMesh.ck](Model-Sculpting-Brushes/creaseLocalModelMesh.ck) |
| BLD-25.05 | [inflateLocalModelMesh.ck](Model-Sculpting-Brushes/inflateLocalModelMesh.ck) |
| BLD-25.06 | [grabLocalModelMesh.ck](Model-Sculpting-Brushes/grabLocalModelMesh.ck) |

<a id="bld-26"></a>

## Model Sculpting Topology and Symmetry (BLD-26)

| Capability | Example |
| --- | --- |
| BLD-26.01 | [refineModelSculptTopologyLocally.ck](Model-Sculpting-Topology-and-Symmetry/refineModelSculptTopologyLocally.ck) |
| BLD-26.02 | [voxelRemeshModelSculpture.ck](Model-Sculpting-Topology-and-Symmetry/voxelRemeshModelSculpture.ck) |
| BLD-26.03 | [sculptModelAtHigherResolution.ck](Model-Sculpting-Topology-and-Symmetry/sculptModelAtHigherResolution.ck) |
| BLD-26.04 | [mirrorModelSculptStroke.ck](Model-Sculpting-Topology-and-Symmetry/mirrorModelSculptStroke.ck) |

<a id="bld-27"></a>

## Model Sculpting Masks (BLD-27)

| Capability | Example |
| --- | --- |
| BLD-27.01 | [defineModelVertexSculptMask.ck](Model-Sculpting-Masks/defineModelVertexSculptMask.ck) |
| BLD-27.02 | [protectModelVerticesDuringSculpting.ck](Model-Sculpting-Masks/protectModelVerticesDuringSculpting.ck) |
| BLD-27.03 | [maskModelVerticesFromFaceGroup.ck](Model-Sculpting-Masks/maskModelVerticesFromFaceGroup.ck) |
| BLD-27.04 | [invertModelSculptProtection.ck](Model-Sculpting-Masks/invertModelSculptProtection.ck) |
| BLD-27.05 | [featherModelSculptMask.ck](Model-Sculpting-Masks/featherModelSculptMask.ck) |

<a id="bld-28"></a>

## Model Texture and Vertex Painting (BLD-28)

| Capability | Example |
| --- | --- |
| BLD-28.01 | [paintModelTexturePixel.ck](Model-Texture-and-Vertex-Painting/paintModelTexturePixel.ck) |
| BLD-28.02 | [assignModelMeshVertexColors.ck](Model-Texture-and-Vertex-Painting/assignModelMeshVertexColors.ck) |
| BLD-28.03 | [projectModelSurfaceHitToTexture.ck](Model-Texture-and-Vertex-Painting/projectModelSurfaceHitToTexture.ck) |
| BLD-28.04 | [cloneModelTexturePaint.ck](Model-Texture-and-Vertex-Painting/cloneModelTexturePaint.ck) |
| BLD-28.05 | [sampleModelTextureTexel.ck](Model-Texture-and-Vertex-Painting/sampleModelTextureTexel.ck) |

<a id="bld-29"></a>

## Model Bone Weight Painting (BLD-29)

| Capability | Example |
| --- | --- |
| BLD-29.01 | [paintModelBoneWeights.ck](Model-Bone-Weight-Painting/paintModelBoneWeights.ck) |
| BLD-29.02 | [normalizeModelBoneInfluences.ck](Model-Bone-Weight-Painting/normalizeModelBoneInfluences.ck) |
| BLD-29.03 | [interpolateModelBoneWeights.ck](Model-Bone-Weight-Painting/interpolateModelBoneWeights.ck) |
| BLD-29.04 | [transferModelBoneWeightsByVertexMap.ck](Model-Bone-Weight-Painting/transferModelBoneWeightsByVertexMap.ck) |
| BLD-29.05 | [featherModelWeightsAcrossEdges.ck](Model-Bone-Weight-Painting/featherModelWeightsAcrossEdges.ck) |

<a id="bld-30"></a>

## Model Physically Based Materials (BLD-30)

| Capability | Example |
| --- | --- |
| BLD-30.01 | [setModelMaterialBaseColor.ck](Model-Physically-Based-Materials/setModelMaterialBaseColor.ck) |
| BLD-30.02 | [setModelMaterialMetallicity.ck](Model-Physically-Based-Materials/setModelMaterialMetallicity.ck) |
| BLD-30.03 | [setModelMaterialRoughness.ck](Model-Physically-Based-Materials/setModelMaterialRoughness.ck) |
| BLD-30.04 | [setModelDielectricIor.ck](Model-Physically-Based-Materials/setModelDielectricIor.ck) |
| BLD-30.05 | [buildModelScreenSpaceTransmission.ck](Model-Physically-Based-Materials/buildModelScreenSpaceTransmission.ck) |
| BLD-30.06 | [setModelMaterialEmission.ck](Model-Physically-Based-Materials/setModelMaterialEmission.ck) |

<a id="bld-33"></a>

## Model Procedural Textures (BLD-33)

| Capability | Example |
| --- | --- |
| BLD-33.01 | [sampleModelGradientNoise.ck](Model-Procedural-Textures/sampleModelGradientNoise.ck) |
| BLD-33.02 | [sampleModelVoronoiTexture.ck](Model-Procedural-Textures/sampleModelVoronoiTexture.ck) |
| BLD-33.03 | [sampleModelWaveTexture.ck](Model-Procedural-Textures/sampleModelWaveTexture.ck) |
| BLD-33.04 | [sampleModelBrickTexture.ck](Model-Procedural-Textures/sampleModelBrickTexture.ck) |
| BLD-33.05 | [sampleModelCheckerTexture.ck](Model-Procedural-Textures/sampleModelCheckerTexture.ck) |
| BLD-33.06 | [sampleModelGradientTexture.ck](Model-Procedural-Textures/sampleModelGradientTexture.ck) |
| BLD-33.07 | [sampleModelWhiteNoiseCells.ck](Model-Procedural-Textures/sampleModelWhiteNoiseCells.ck) |
| BLD-33.08 | [sampleModelMagicTexturePhase.ck](Model-Procedural-Textures/sampleModelMagicTexturePhase.ck) |
| BLD-33.09 | [sampleModelGaborTextureFrequency.ck](Model-Procedural-Textures/sampleModelGaborTextureFrequency.ck) |

<a id="bld-34"></a>

## Model UV Mapping (BLD-34)

| Capability | Example |
| --- | --- |
| BLD-34.01 | [writeAndReadModelTextureCoordinates.ck](Model-UV-Mapping/writeAndReadModelTextureCoordinates.ck) |
| BLD-34.02 | [compareModelUvProjections.ck](Model-UV-Mapping/compareModelUvProjections.ck) |
| BLD-34.03 | [projectModelUvFromLocalCoordinates.ck](Model-UV-Mapping/projectModelUvFromLocalCoordinates.ck) |
| BLD-34.04 | [projectModelUvFromWorldFrame.ck](Model-UV-Mapping/projectModelUvFromWorldFrame.ck) |
| BLD-34.05 | [rotateModelTextureCoordinates.ck](Model-UV-Mapping/rotateModelTextureCoordinates.ck) |

<a id="bld-35"></a>

## Model Texture Maps and Displacement (BLD-35)

| Capability | Example |
| --- | --- |
| BLD-35.01 | [deriveModelBumpNormalTexture.ck](Model-Texture-Maps-and-Displacement/deriveModelBumpNormalTexture.ck) |
| BLD-35.02 | [bindModelPbrNormalMap.ck](Model-Texture-Maps-and-Displacement/bindModelPbrNormalMap.ck) |
| BLD-35.03 | [displaceModelMeshByUvHeightMap.ck](Model-Texture-Maps-and-Displacement/displaceModelMeshByUvHeightMap.ck) |
| BLD-35.04 | [bindModelPbrOcclusionMap.ck](Model-Texture-Maps-and-Displacement/bindModelPbrOcclusionMap.ck) |

<a id="bld-37"></a>

## Model Scene Lighting (BLD-37)

| Capability | Example |
| --- | --- |
| BLD-37.01 | [addModelPointLightToScene.ck](Model-Scene-Lighting/addModelPointLightToScene.ck) |
| BLD-37.02 | [directModelSunLight.ck](Model-Scene-Lighting/directModelSunLight.ck) |
| BLD-37.03 | [configureModelSpotLight.ck](Model-Scene-Lighting/configureModelSpotLight.ck) |
| BLD-37.04 | [approximateModelAreaLight.ck](Model-Scene-Lighting/approximateModelAreaLight.ck) |
| BLD-37.05 | [setModelSceneAmbientLight.ck](Model-Scene-Lighting/setModelSceneAmbientLight.ck) |

<a id="bld-38"></a>

## Model Cameras and Projection (BLD-38)

| Capability | Example |
| --- | --- |
| BLD-38.01 | [configureModelPerspectiveCamera.ck](Model-Cameras-and-Projection/configureModelPerspectiveCamera.ck) |
| BLD-38.02 | [configureModelOrthographicCamera.ck](Model-Cameras-and-Projection/configureModelOrthographicCamera.ck) |
| BLD-38.03 | [composeModelCubeCameraPanorama.ck](Model-Cameras-and-Projection/composeModelCubeCameraPanorama.ck) |
| BLD-38.04 | [blurModelViewByDepthOfField.ck](Model-Cameras-and-Projection/blurModelViewByDepthOfField.ck) |
| BLD-38.05 | [compareModelCameraFocalLengths.ck](Model-Cameras-and-Projection/compareModelCameraFocalLengths.ck) |
| BLD-38.06 | [setModelCameraClipPlanes.ck](Model-Cameras-and-Projection/setModelCameraClipPlanes.ck) |

<a id="bld-41"></a>

## Model Render Passes (BLD-41)

| Capability | Example |
| --- | --- |
| BLD-41.01 | [readModelLinearViewDepth.ck](Model-Render-Passes/readModelLinearViewDepth.ck) |
| BLD-41.02 | [readModelWorldNormalPass.ck](Model-Render-Passes/readModelWorldNormalPass.ck) |
| BLD-41.03 | [readModelRigidMotionVectors.ck](Model-Render-Passes/readModelRigidMotionVectors.ck) |
| BLD-41.04 | [readModelObjectIdPass.ck](Model-Render-Passes/readModelObjectIdPass.ck) |
| BLD-41.05 | [readModelEmissiveLightComponent.ck](Model-Render-Passes/readModelEmissiveLightComponent.ck) |
| BLD-41.06 | [exportModelObjectCryptomatte.ck](Model-Render-Passes/exportModelObjectCryptomatte.ck) |
| BLD-41.07 | [readModelAovWithMaterialOverride.ck](Model-Render-Passes/readModelAovWithMaterialOverride.ck) |

<a id="bld-42"></a>

## Model Texture and Lighting Baking (BLD-42)

| Capability | Example |
| --- | --- |
| BLD-42.01 | [bakeModelUvLightmap.ck](Model-Texture-and-Lighting-Baking/bakeModelUvLightmap.ck) |
| BLD-42.02 | [bakeModelWorldNormalAtlas.ck](Model-Texture-and-Lighting-Baking/bakeModelWorldNormalAtlas.ck) |
| BLD-42.03 | [bakeModelTextureAtlas.ck](Model-Texture-and-Lighting-Baking/bakeModelTextureAtlas.ck) |
| BLD-42.05 | [renderModelQuantizedDiffuseLight.ck](Model-Texture-and-Lighting-Baking/renderModelQuantizedDiffuseLight.ck) |

<a id="bld-43"></a>

## Model Transform Keyframes (BLD-43)

| Capability | Example |
| --- | --- |
| BLD-43.01 | [insertModelTranslationKeyframe.ck](Model-Transform-Keyframes/insertModelTranslationKeyframe.ck) |
| BLD-43.02 | [removeModelTranslationKeyframe.ck](Model-Transform-Keyframes/removeModelTranslationKeyframe.ck) |
| BLD-43.03 | [duplicateModelTranslationKeyframe.ck](Model-Transform-Keyframes/duplicateModelTranslationKeyframe.ck) |
| BLD-43.04 | [interpolateModelTranslationKeys.ck](Model-Transform-Keyframes/interpolateModelTranslationKeys.ck) |

<a id="bld-44"></a>

## Model Animation Curves (BLD-44)

| Capability | Example |
| --- | --- |
| BLD-44.01 | [editModelCurveBezierTangents.ck](Model-Animation-Curves/editModelCurveBezierTangents.ck) |
| BLD-44.02 | [compareModelCurveInterpolationModes.ck](Model-Animation-Curves/compareModelCurveInterpolationModes.ck) |
| BLD-44.03 | [extrapolateModelChannelWithSlope.ck](Model-Animation-Curves/extrapolateModelChannelWithSlope.ck) |
| BLD-44.04 | [cycleModelAnimationCurve.ck](Model-Animation-Curves/cycleModelAnimationCurve.ck) |
| BLD-44.05 | [sampleModelAnimationNoise.ck](Model-Animation-Curves/sampleModelAnimationNoise.ck) |
| BLD-44.06 | [modifyModelAnimationCurve.ck](Model-Animation-Curves/modifyModelAnimationCurve.ck) |

<a id="bld-45"></a>

## Model Animation Drivers (BLD-45)

| Capability | Example |
| --- | --- |
| BLD-45.01 | [driveModelTranslationFromCurve.ck](Model-Animation-Drivers/driveModelTranslationFromCurve.ck) |
| BLD-45.02 | [evaluateModelDriverExpression.ck](Model-Animation-Drivers/evaluateModelDriverExpression.ck) |
| BLD-45.03 | [controlModelTransformWithVariables.ck](Model-Animation-Drivers/controlModelTransformWithVariables.ck) |
| BLD-45.04 | [driveModelWithProceduralControl.ck](Model-Animation-Drivers/driveModelWithProceduralControl.ck) |

<a id="bld-46"></a>

## Model Skeletal Animation Clips (BLD-46)

| Capability | Example |
| --- | --- |
| BLD-46.01 | [createModelBoneAnimationClip.ck](Model-Skeletal-Animation-Clips/createModelBoneAnimationClip.ck) |
| BLD-46.02 | [storeModelAnimationInLibrary.ck](Model-Skeletal-Animation-Clips/storeModelAnimationInLibrary.ck) |
| BLD-46.03 | [reuseModelAnimationClipIndependently.ck](Model-Skeletal-Animation-Clips/reuseModelAnimationClipIndependently.ck) |
| BLD-46.04 | [importModelBvhMotion.ck](Model-Skeletal-Animation-Clips/importModelBvhMotion.ck) |
| BLD-46.05 | [exportModelBvhMotion.ck](Model-Skeletal-Animation-Clips/exportModelBvhMotion.ck) |

<a id="bld-47"></a>

## Model Animation Clip Composition (BLD-47)

| Capability | Example |
| --- | --- |
| BLD-47.01 | [overlapModelAnimationClips.ck](Model-Animation-Clip-Composition/overlapModelAnimationClips.ck) |
| BLD-47.02 | [blendModelSkeletalClips.ck](Model-Animation-Clip-Composition/blendModelSkeletalClips.ck) |
| BLD-47.03 | [loopModelSkeletalClip.ck](Model-Animation-Clip-Composition/loopModelSkeletalClip.ck) |
| BLD-47.04 | [concatenateModelAnimationClips.ck](Model-Animation-Clip-Composition/concatenateModelAnimationClips.ck) |

<a id="bld-48"></a>

## Model Skeletons and Rigging (BLD-48)

| Capability | Example |
| --- | --- |
| BLD-48.01 | [createGeneratedModelBones.ck](Model-Skeletons-and-Rigging/createGeneratedModelBones.ck) |
| BLD-48.02 | [parentModelSkeletonBones.ck](Model-Skeletons-and-Rigging/parentModelSkeletonBones.ck) |
| BLD-48.03 | [poseGeneratedModelSkeleton.ck](Model-Skeletons-and-Rigging/poseGeneratedModelSkeleton.ck) |
| BLD-48.04 | [associateModelMeshVerticesWithBones.ck](Model-Skeletons-and-Rigging/associateModelMeshVerticesWithBones.ck) |

<a id="bld-49"></a>

## Model Forward and Inverse Kinematics (BLD-49)

| Capability | Example |
| --- | --- |
| BLD-49.01 | [evaluateModelForwardKinematics.ck](Model-Forward-and-Inverse-Kinematics/evaluateModelForwardKinematics.ck) |
| BLD-49.02 | [solveModelSpatialInverseKinematics.ck](Model-Forward-and-Inverse-Kinematics/solveModelSpatialInverseKinematics.ck) |
| BLD-49.03 | [solveModelPlanarTwoLinkChain.ck](Model-Forward-and-Inverse-Kinematics/solveModelPlanarTwoLinkChain.ck) |
| BLD-49.04 | [limitModelIkJointAngles.ck](Model-Forward-and-Inverse-Kinematics/limitModelIkJointAngles.ck) |

<a id="bld-50"></a>

## Model Object Constraints (BLD-50)

| Capability | Example |
| --- | --- |
| BLD-50.01 | [constrainModelLocalPosition.ck](Model-Object-Constraints/constrainModelLocalPosition.ck) |
| BLD-50.02 | [constrainModelLocalRotation.ck](Model-Object-Constraints/constrainModelLocalRotation.ck) |
| BLD-50.03 | [constrainModelLocalScale.ck](Model-Object-Constraints/constrainModelLocalScale.ck) |
| BLD-50.04 | [orientModelObjectTowardTarget.ck](Model-Object-Constraints/orientModelObjectTowardTarget.ck) |
| BLD-50.05 | [constrainModelDistanceToTarget.ck](Model-Object-Constraints/constrainModelDistanceToTarget.ck) |
| BLD-50.06 | [makeModelObjectFollowTarget.ck](Model-Object-Constraints/makeModelObjectFollowTarget.ck) |
| BLD-50.07 | [constrainModelPositionToCurve.ck](Model-Object-Constraints/constrainModelPositionToCurve.ck) |

<a id="bld-51"></a>

## Model Shape Keys and Morphing (BLD-51)

| Capability | Example |
| --- | --- |
| BLD-51.01 | [morphModelMeshTowardShape.ck](Model-Shape-Keys-and-Morphing/morphModelMeshTowardShape.ck) |
| BLD-51.02 | [blendModelRelativeShapeKeys.ck](Model-Shape-Keys-and-Morphing/blendModelRelativeShapeKeys.ck) |
| BLD-51.03 | [interpolateModelAbsoluteShapeKeys.ck](Model-Shape-Keys-and-Morphing/interpolateModelAbsoluteShapeKeys.ck) |
| BLD-51.04 | [shapeModelFacialExpression.ck](Model-Shape-Keys-and-Morphing/shapeModelFacialExpression.ck) |
| BLD-51.05 | [correctModelShapeBeforeSkinning.ck](Model-Shape-Keys-and-Morphing/correctModelShapeBeforeSkinning.ck) |

<a id="gim-01"></a>

## Raster Canvas and Image Geometry (GIM-01)

| Capability | Example |
| --- | --- |
| GIM-01.01 | [createRasterCanvas.ck](Raster-Canvas-and-Image-Geometry/createRasterCanvas.ck) |
| GIM-01.02 | [duplicateRasterCanvas.ck](Raster-Canvas-and-Image-Geometry/duplicateRasterCanvas.ck) |
| GIM-01.03 | [clearRasterCanvas.ck](Raster-Canvas-and-Image-Geometry/clearRasterCanvas.ck) |
| GIM-01.04 | [readRasterCanvasDimensions.ck](Raster-Canvas-and-Image-Geometry/readRasterCanvasDimensions.ck) |
| GIM-01.05 | [resizeRasterCanvas.ck](Raster-Canvas-and-Image-Geometry/resizeRasterCanvas.ck) |
| GIM-01.06 | [resampleRasterPixels.ck](Raster-Canvas-and-Image-Geometry/resampleRasterPixels.ck) |
| GIM-01.07 | [cropRasterRectangle.ck](Raster-Canvas-and-Image-Geometry/cropRasterRectangle.ck) |
| GIM-01.08 | [trimRasterTransparentBorder.ck](Raster-Canvas-and-Image-Geometry/trimRasterTransparentBorder.ck) |
| GIM-01.11 | [makeRasterThumbnail.ck](Raster-Canvas-and-Image-Geometry/makeRasterThumbnail.ck) |
| GIM-01.12 | [fitRasterCanvasToLayers.ck](Raster-Canvas-and-Image-Geometry/fitRasterCanvasToLayers.ck) |

<a id="gim-02"></a>

## Raster Layers and Layer Groups (GIM-02)

| Capability | Example |
| --- | --- |
| GIM-02.01 | [addRasterLayer.ck](Raster-Layers-and-Layer-Groups/addRasterLayer.ck) |
| GIM-02.02 | [removeRasterLayer.ck](Raster-Layers-and-Layer-Groups/removeRasterLayer.ck) |
| GIM-02.03 | [duplicateRasterLayer.ck](Raster-Layers-and-Layer-Groups/duplicateRasterLayer.ck) |
| GIM-02.04 | [renameRasterLayer.ck](Raster-Layers-and-Layer-Groups/renameRasterLayer.ck) |
| GIM-02.05 | [reorderRasterLayers.ck](Raster-Layers-and-Layer-Groups/reorderRasterLayers.ck) |
| GIM-02.06 | [hideRasterLayer.ck](Raster-Layers-and-Layer-Groups/hideRasterLayer.ck) |
| GIM-02.07 | [lockRasterLayer.ck](Raster-Layers-and-Layer-Groups/lockRasterLayer.ck) |
| GIM-02.08 | [positionRasterLayer.ck](Raster-Layers-and-Layer-Groups/positionRasterLayer.ck) |
| GIM-02.09 | [groupRasterLayers.ck](Raster-Layers-and-Layer-Groups/groupRasterLayers.ck) |
| GIM-02.10 | [nestRasterLayerGroups.ck](Raster-Layers-and-Layer-Groups/nestRasterLayerGroups.ck) |
| GIM-02.11 | [mergeRasterLayerGroup.ck](Raster-Layers-and-Layer-Groups/mergeRasterLayerGroup.ck) |
| GIM-02.12 | [mergeVisibleRasterLayers.ck](Raster-Layers-and-Layer-Groups/mergeVisibleRasterLayers.ck) |
| GIM-02.13 | [flattenRasterLayerStack.ck](Raster-Layers-and-Layer-Groups/flattenRasterLayerStack.ck) |

<a id="gim-03"></a>

## Raster Layer Compositing and Blend Modes (GIM-03)

| Capability | Example |
| --- | --- |
| GIM-03.01 | [compositeRasterSourceOver.ck](Raster-Layer-Compositing-and-Blend-Modes/compositeRasterSourceOver.ck) |
| GIM-03.02 | [setRasterLayerOpacity.ck](Raster-Layer-Compositing-and-Blend-Modes/setRasterLayerOpacity.ck) |
| GIM-03.03 | [dissolveRasterPixelsWithSeed.ck](Raster-Layer-Compositing-and-Blend-Modes/dissolveRasterPixelsWithSeed.ck) |
| GIM-03.04 | [blendRasterMultiply.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterMultiply.ck) |
| GIM-03.05 | [blendRasterScreen.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterScreen.ck) |
| GIM-03.06 | [blendRasterOverlay.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterOverlay.ck) |
| GIM-03.07 | [blendRasterSoftLight.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterSoftLight.ck) |
| GIM-03.08 | [blendRasterHardLight.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterHardLight.ck) |
| GIM-03.09 | [blendRasterDifference.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterDifference.ck) |
| GIM-03.10 | [blendRasterAddition.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterAddition.ck) |
| GIM-03.11 | [blendRasterSubtraction.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterSubtraction.ck) |
| GIM-03.12 | [blendRasterLighten.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterLighten.ck) |
| GIM-03.13 | [blendRasterDarken.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterDarken.ck) |
| GIM-03.14 | [blendRasterHue.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterHue.ck) |
| GIM-03.15 | [blendRasterSaturation.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterSaturation.ck) |
| GIM-03.16 | [blendRasterLuminosity.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterLuminosity.ck) |
| GIM-03.17 | [blendRasterColor.ck](Raster-Layer-Compositing-and-Blend-Modes/blendRasterColor.ck) |

<a id="gim-04"></a>

## Raster Color and Alpha Channels (GIM-04)

| Capability | Example |
| --- | --- |
| GIM-04.01 | [readRasterChannelAtPixel.ck](Raster-Color-and-Alpha-Channels/readRasterChannelAtPixel.ck) |
| GIM-04.02 | [writeRasterChannel.ck](Raster-Color-and-Alpha-Channels/writeRasterChannel.ck) |
| GIM-04.03 | [extractRasterChannel.ck](Raster-Color-and-Alpha-Channels/extractRasterChannel.ck) |
| GIM-04.04 | [combineRasterChannels.ck](Raster-Color-and-Alpha-Channels/combineRasterChannels.ck) |
| GIM-04.05 | [createAuxiliaryRasterChannel.ck](Raster-Color-and-Alpha-Channels/createAuxiliaryRasterChannel.ck) |
| GIM-04.06 | [duplicateRasterChannel.ck](Raster-Color-and-Alpha-Channels/duplicateRasterChannel.ck) |
| GIM-04.07 | [removeAuxiliaryRasterChannel.ck](Raster-Color-and-Alpha-Channels/removeAuxiliaryRasterChannel.ck) |
| GIM-04.08 | [initializeRasterAlphaChannel.ck](Raster-Color-and-Alpha-Channels/initializeRasterAlphaChannel.ck) |
| GIM-04.09 | [flattenRasterAlphaOverBackground.ck](Raster-Color-and-Alpha-Channels/flattenRasterAlphaOverBackground.ck) |
| GIM-04.10 | [convertRasterColorToAlpha.ck](Raster-Color-and-Alpha-Channels/convertRasterColorToAlpha.ck) |
| GIM-04.11 | [invertRasterChannel.ck](Raster-Color-and-Alpha-Channels/invertRasterChannel.ck) |

<a id="gim-05"></a>

## Raster Layer Masks (GIM-05)

| Capability | Example |
| --- | --- |
| GIM-05.01 | [createRasterLayerMask.ck](Raster-Layer-Masks/createRasterLayerMask.ck) |
| GIM-05.02 | [applyRasterLayerMask.ck](Raster-Layer-Masks/applyRasterLayerMask.ck) |
| GIM-05.03 | [invertRasterLayerMask.ck](Raster-Layer-Masks/invertRasterLayerMask.ck) |
| GIM-05.04 | [copyRasterLayerMask.ck](Raster-Layer-Masks/copyRasterLayerMask.ck) |
| GIM-05.05 | [deleteRasterLayerMask.ck](Raster-Layer-Masks/deleteRasterLayerMask.ck) |
| GIM-05.06 | [enableRasterLayerMask.ck](Raster-Layer-Masks/enableRasterLayerMask.ck) |
| GIM-05.07 | [disableRasterLayerMask.ck](Raster-Layer-Masks/disableRasterLayerMask.ck) |
| GIM-05.08 | [copyRasterAlphaToMask.ck](Raster-Layer-Masks/copyRasterAlphaToMask.ck) |
| GIM-05.09 | [copyRasterSelectionToLayerMask.ck](Raster-Layer-Masks/copyRasterSelectionToLayerMask.ck) |

<a id="gim-06"></a>

## Raster Selections (GIM-06)

| Capability | Example |
| --- | --- |
| GIM-06.01 | [selectRasterRectangle.ck](Raster-Selections/selectRasterRectangle.ck) |
| GIM-06.02 | [selectRasterEllipse.ck](Raster-Selections/selectRasterEllipse.ck) |
| GIM-06.03 | [selectRasterPolygon.ck](Raster-Selections/selectRasterPolygon.ck) |
| GIM-06.04 | [selectRasterPixelsByColor.ck](Raster-Selections/selectRasterPixelsByColor.ck) |
| GIM-06.05 | [selectContiguousRasterPixels.ck](Raster-Selections/selectContiguousRasterPixels.ck) |
| GIM-06.06 | [selectWholeRasterCanvas.ck](Raster-Selections/selectWholeRasterCanvas.ck) |
| GIM-06.07 | [clearRasterSelection.ck](Raster-Selections/clearRasterSelection.ck) |
| GIM-06.08 | [invertRasterSelection.ck](Raster-Selections/invertRasterSelection.ck) |
| GIM-06.09 | [unionRasterSelections.ck](Raster-Selections/unionRasterSelections.ck) |
| GIM-06.10 | [intersectRasterSelections.ck](Raster-Selections/intersectRasterSelections.ck) |
| GIM-06.11 | [subtractRasterSelections.ck](Raster-Selections/subtractRasterSelections.ck) |
| GIM-06.12 | [expandRasterSelection.ck](Raster-Selections/expandRasterSelection.ck) |
| GIM-06.13 | [contractRasterSelection.ck](Raster-Selections/contractRasterSelection.ck) |
| GIM-06.14 | [featherRasterSelectionEdge.ck](Raster-Selections/featherRasterSelectionEdge.ck) |
| GIM-06.15 | [outlineRasterSelection.ck](Raster-Selections/outlineRasterSelection.ck) |
| GIM-06.16 | [saveRasterSelectionSnapshot.ck](Raster-Selections/saveRasterSelectionSnapshot.ck) |
| GIM-06.17 | [restoreRasterSelectionSnapshot.ck](Raster-Selections/restoreRasterSelectionSnapshot.ck) |
| GIM-06.18 | [xorRasterSelections.ck](Raster-Selections/xorRasterSelections.ck) |

<a id="gim-07"></a>

## Raster Work Paths (GIM-07)

| Capability | Example |
| --- | --- |
| GIM-07.01 | [createRasterWorkPath.ck](Raster-Work-Paths/createRasterWorkPath.ck) |
| GIM-07.02 | [duplicateRasterWorkPath.ck](Raster-Work-Paths/duplicateRasterWorkPath.ck) |
| GIM-07.03 | [deleteRasterWorkPath.ck](Raster-Work-Paths/deleteRasterWorkPath.ck) |
| GIM-07.04 | [joinRasterWorkPaths.ck](Raster-Work-Paths/joinRasterWorkPaths.ck) |
| GIM-07.05 | [splitRasterPathLineSegment.ck](Raster-Work-Paths/splitRasterPathLineSegment.ck) |
| GIM-07.06 | [createRasterBezierPath.ck](Raster-Work-Paths/createRasterBezierPath.ck) |
| GIM-07.07 | [editRasterPathControlPoint.ck](Raster-Work-Paths/editRasterPathControlPoint.ck) |
| GIM-07.08 | [closeRasterWorkPath.ck](Raster-Work-Paths/closeRasterWorkPath.ck) |
| GIM-07.09 | [reverseRasterWorkPath.ck](Raster-Work-Paths/reverseRasterWorkPath.ck) |
| GIM-07.10 | [transformRasterWorkPath.ck](Raster-Work-Paths/transformRasterWorkPath.ck) |
| GIM-07.11 | [convertRasterSelectionToPath.ck](Raster-Work-Paths/convertRasterSelectionToPath.ck) |
| GIM-07.12 | [convertVectorPathToRasterSelection.ck](Raster-Work-Paths/convertVectorPathToRasterSelection.ck) |
| GIM-07.13 | [strokeRasterWorkPath.ck](Raster-Work-Paths/strokeRasterWorkPath.ck) |
| GIM-07.14 | [fillRasterWorkPath.ck](Raster-Work-Paths/fillRasterWorkPath.ck) |
| GIM-07.15 | [importSvgRasterWorkPath.ck](Raster-Work-Paths/importSvgRasterWorkPath.ck) |
| GIM-07.16 | [exportSvgRasterWorkPath.ck](Raster-Work-Paths/exportSvgRasterWorkPath.ck) |

<a id="gim-08"></a>

## Raster Geometric Transforms (GIM-08)

| Capability | Example |
| --- | --- |
| GIM-08.01 | [translateRasterPixels.ck](Raster-Geometric-Transforms/translateRasterPixels.ck) |
| GIM-08.02 | [rotateRasterByArbitraryAngle.ck](Raster-Geometric-Transforms/rotateRasterByArbitraryAngle.ck) |
| GIM-08.03 | [rotateRasterByQuarterTurn.ck](Raster-Geometric-Transforms/rotateRasterByQuarterTurn.ck) |
| GIM-08.04 | [rotateRasterByHalfTurn.ck](Raster-Geometric-Transforms/rotateRasterByHalfTurn.ck) |
| GIM-08.05 | [reflectRasterHorizontally.ck](Raster-Geometric-Transforms/reflectRasterHorizontally.ck) |
| GIM-08.06 | [reflectRasterVertically.ck](Raster-Geometric-Transforms/reflectRasterVertically.ck) |
| GIM-08.07 | [scaleRasterUniformly.ck](Raster-Geometric-Transforms/scaleRasterUniformly.ck) |
| GIM-08.08 | [scaleRasterAxesIndependently.ck](Raster-Geometric-Transforms/scaleRasterAxesIndependently.ck) |
| GIM-08.09 | [shearRasterPixels.ck](Raster-Geometric-Transforms/shearRasterPixels.ck) |
| GIM-08.10 | [applyRasterAffineTransform.ck](Raster-Geometric-Transforms/applyRasterAffineTransform.ck) |
| GIM-08.11 | [warpRasterPerspective.ck](Raster-Geometric-Transforms/warpRasterPerspective.ck) |
| GIM-08.12 | [project3dPointsOntoRaster.ck](Raster-Geometric-Transforms/project3dPointsOntoRaster.ck) |
| GIM-08.13 | [interpolateRasterWarpSamples.ck](Raster-Geometric-Transforms/interpolateRasterWarpSamples.ck) |
| GIM-08.14 | [chooseRasterWarpBorders.ck](Raster-Geometric-Transforms/chooseRasterWarpBorders.ck) |
| GIM-08.15 | [invertRasterWarpTransform.ck](Raster-Geometric-Transforms/invertRasterWarpTransform.ck) |

<a id="gim-09"></a>

## Raster Local Deformation (GIM-09)

| Capability | Example |
| --- | --- |
| GIM-09.01 | [moveRasterDeformationLocally.ck](Raster-Local-Deformation/moveRasterDeformationLocally.ck) |
| GIM-09.02 | [expandRasterDeformationLocally.ck](Raster-Local-Deformation/expandRasterDeformationLocally.ck) |
| GIM-09.03 | [contractRasterDeformationLocally.ck](Raster-Local-Deformation/contractRasterDeformationLocally.ck) |
| GIM-09.04 | [twistRasterDeformationClockwise.ck](Raster-Local-Deformation/twistRasterDeformationClockwise.ck) |
| GIM-09.05 | [twistRasterDeformationCounterclockwise.ck](Raster-Local-Deformation/twistRasterDeformationCounterclockwise.ck) |
| GIM-09.06 | [smoothRasterDeformation.ck](Raster-Local-Deformation/smoothRasterDeformation.ck) |
| GIM-09.07 | [eraseRasterDeformationLocally.ck](Raster-Local-Deformation/eraseRasterDeformationLocally.ck) |
| GIM-09.08 | [sampleRasterDeformationGrid.ck](Raster-Local-Deformation/sampleRasterDeformationGrid.ck) |
| GIM-09.09 | [editRasterDeformationControlPoint.ck](Raster-Local-Deformation/editRasterDeformationControlPoint.ck) |
| GIM-09.10 | [warpRasterWithDisplacementMap.ck](Raster-Local-Deformation/warpRasterWithDisplacementMap.ck) |

<a id="gim-10"></a>

## Raster Painting Tools (GIM-10)

| Capability | Example |
| --- | --- |
| GIM-10.01 | [drawRasterPencilStroke.ck](Raster-Painting-Tools/drawRasterPencilStroke.ck) |
| GIM-10.02 | [paintRasterBrushStroke.ck](Raster-Painting-Tools/paintRasterBrushStroke.ck) |
| GIM-10.03 | [buildRasterAirbrushCoverage.ck](Raster-Painting-Tools/buildRasterAirbrushCoverage.ck) |
| GIM-10.04 | [paintRasterInkStroke.ck](Raster-Painting-Tools/paintRasterInkStroke.ck) |
| GIM-10.05 | [eraseRasterBrushStroke.ck](Raster-Painting-Tools/eraseRasterBrushStroke.ck) |
| GIM-10.06 | [smudgeRasterColors.ck](Raster-Painting-Tools/smudgeRasterColors.ck) |
| GIM-10.07 | [drawRasterLine.ck](Raster-Painting-Tools/drawRasterLine.ck) |
| GIM-10.08 | [drawRasterFilledRectangle.ck](Raster-Painting-Tools/drawRasterFilledRectangle.ck) |
| GIM-10.09 | [drawRasterFilledCircle.ck](Raster-Painting-Tools/drawRasterFilledCircle.ck) |
| GIM-10.10 | [drawRasterFilledEllipse.ck](Raster-Painting-Tools/drawRasterFilledEllipse.ck) |
| GIM-10.11 | [drawRasterFilledPolygon.ck](Raster-Painting-Tools/drawRasterFilledPolygon.ck) |
| GIM-10.12 | [outlineRasterRectangleWithBrush.ck](Raster-Painting-Tools/outlineRasterRectangleWithBrush.ck) |
| GIM-10.13 | [paintBrushAlongVectorPath.ck](Raster-Painting-Tools/paintBrushAlongVectorPath.ck) |
| GIM-10.14 | [paintRasterCoordinateSequence.ck](Raster-Painting-Tools/paintRasterCoordinateSequence.ck) |
| GIM-10.15 | [paintRasterCustomBrushTip.ck](Raster-Painting-Tools/paintRasterCustomBrushTip.ck) |

<a id="gim-11"></a>

## Raster Brush Dynamics (GIM-11)

| Capability | Example |
| --- | --- |
| GIM-11.01 | [varyRasterBrushSize.ck](Raster-Brush-Dynamics/varyRasterBrushSize.ck) |
| GIM-11.02 | [varyRasterBrushOpacity.ck](Raster-Brush-Dynamics/varyRasterBrushOpacity.ck) |
| GIM-11.03 | [varyRasterBrushHardness.ck](Raster-Brush-Dynamics/varyRasterBrushHardness.ck) |
| GIM-11.04 | [varyRasterBrushForce.ck](Raster-Brush-Dynamics/varyRasterBrushForce.ck) |
| GIM-11.05 | [rotateRasterBrushTip.ck](Raster-Brush-Dynamics/rotateRasterBrushTip.ck) |
| GIM-11.06 | [varyRasterBrushAspectRatio.ck](Raster-Brush-Dynamics/varyRasterBrushAspectRatio.ck) |
| GIM-11.07 | [spaceRasterBrushStamps.ck](Raster-Brush-Dynamics/spaceRasterBrushStamps.ck) |
| GIM-11.08 | [scatterRasterBrushStamps.ck](Raster-Brush-Dynamics/scatterRasterBrushStamps.ck) |
| GIM-11.09 | [varyRasterBrushFlow.ck](Raster-Brush-Dynamics/varyRasterBrushFlow.ck) |
| GIM-11.10 | [varyRasterBrushColor.ck](Raster-Brush-Dynamics/varyRasterBrushColor.ck) |
| GIM-11.11 | [driveRasterBrushFromSpeed.ck](Raster-Brush-Dynamics/driveRasterBrushFromSpeed.ck) |
| GIM-11.12 | [simulateRasterBrushPressure.ck](Raster-Brush-Dynamics/simulateRasterBrushPressure.ck) |
| GIM-11.13 | [orientRasterBrushWithStrokeDirection.ck](Raster-Brush-Dynamics/orientRasterBrushWithStrokeDirection.ck) |
| GIM-11.14 | [progressRasterBrushOpacity.ck](Raster-Brush-Dynamics/progressRasterBrushOpacity.ck) |
| GIM-11.15 | [repeatRasterBrushRandomness.ck](Raster-Brush-Dynamics/repeatRasterBrushRandomness.ck) |

<a id="gim-12"></a>

## Raster Fills Patterns and Gradients (GIM-12)

| Capability | Example |
| --- | --- |
| GIM-12.01 | [fillRasterSelectionUniformly.ck](Raster-Fills-Patterns-and-Gradients/fillRasterSelectionUniformly.ck) |
| GIM-12.02 | [fillRasterContiguousRegion.ck](Raster-Fills-Patterns-and-Gradients/fillRasterContiguousRegion.ck) |
| GIM-12.03 | [fillRasterMatchingColor.ck](Raster-Fills-Patterns-and-Gradients/fillRasterMatchingColor.ck) |
| GIM-12.04 | [fillRasterSelectionWithPattern.ck](Raster-Fills-Patterns-and-Gradients/fillRasterSelectionWithPattern.ck) |
| GIM-12.05 | [repeatRasterPattern.ck](Raster-Fills-Patterns-and-Gradients/repeatRasterPattern.ck) |
| GIM-12.06 | [createRasterCheckerPattern.ck](Raster-Fills-Patterns-and-Gradients/createRasterCheckerPattern.ck) |
| GIM-12.07 | [paintRasterLinearGradient.ck](Raster-Fills-Patterns-and-Gradients/paintRasterLinearGradient.ck) |
| GIM-12.08 | [paintRasterBilinearGradient.ck](Raster-Fills-Patterns-and-Gradients/paintRasterBilinearGradient.ck) |
| GIM-12.09 | [paintRasterRadialGradient.ck](Raster-Fills-Patterns-and-Gradients/paintRasterRadialGradient.ck) |
| GIM-12.10 | [paintRasterSquareGradient.ck](Raster-Fills-Patterns-and-Gradients/paintRasterSquareGradient.ck) |
| GIM-12.11 | [paintRasterSymmetricConicalGradient.ck](Raster-Fills-Patterns-and-Gradients/paintRasterSymmetricConicalGradient.ck) |
| GIM-12.12 | [paintRasterAsymmetricConicalGradient.ck](Raster-Fills-Patterns-and-Gradients/paintRasterAsymmetricConicalGradient.ck) |
| GIM-12.13 | [paintRasterSpiralGradient.ck](Raster-Fills-Patterns-and-Gradients/paintRasterSpiralGradient.ck) |
| GIM-12.14 | [conformRasterGradientToSelection.ck](Raster-Fills-Patterns-and-Gradients/conformRasterGradientToSelection.ck) |
| GIM-12.15 | [repeatRasterGradientRamp.ck](Raster-Fills-Patterns-and-Gradients/repeatRasterGradientRamp.ck) |
| GIM-12.16 | [reverseRasterGradientRamp.ck](Raster-Fills-Patterns-and-Gradients/reverseRasterGradientRamp.ck) |
| GIM-12.17 | [paintRasterMultiStopGradient.ck](Raster-Fills-Patterns-and-Gradients/paintRasterMultiStopGradient.ck) |
| GIM-12.18 | [compareRasterGradientColorInterpolation.ck](Raster-Fills-Patterns-and-Gradients/compareRasterGradientColorInterpolation.ck) |
| GIM-12.19 | [transformRasterFillPattern.ck](Raster-Fills-Patterns-and-Gradients/transformRasterFillPattern.ck) |

<a id="gim-13"></a>

## Raster Local Retouching (GIM-13)

| Capability | Example |
| --- | --- |
| GIM-13.01 | [cloneRasterImageRegion.ck](Raster-Local-Retouching/cloneRasterImageRegion.ck) |
| GIM-13.02 | [cloneRasterPatternWithWrapping.ck](Raster-Local-Retouching/cloneRasterPatternWithWrapping.ck) |
| GIM-13.03 | [cloneRasterWithPerspective.ck](Raster-Local-Retouching/cloneRasterWithPerspective.ck) |
| GIM-13.04 | [healRasterSelectionFromDonor.ck](Raster-Local-Retouching/healRasterSelectionFromDonor.ck) |
| GIM-13.05 | [reduceRasterRedEyeLocally.ck](Raster-Local-Retouching/reduceRasterRedEyeLocally.ck) |
| GIM-13.06 | [lightenRasterSelectionLocally.ck](Raster-Local-Retouching/lightenRasterSelectionLocally.ck) |
| GIM-13.07 | [darkenRasterSelectionLocally.ck](Raster-Local-Retouching/darkenRasterSelectionLocally.ck) |
| GIM-13.08 | [blurRasterSelectionLocally.ck](Raster-Local-Retouching/blurRasterSelectionLocally.ck) |
| GIM-13.09 | [sharpenRasterSelectionLocally.ck](Raster-Local-Retouching/sharpenRasterSelectionLocally.ck) |
| GIM-13.10 | [removeRasterSpeckLocally.ck](Raster-Local-Retouching/removeRasterSpeckLocally.ck) |
| GIM-13.11 | [repairRasterDustAndScratches.ck](Raster-Local-Retouching/repairRasterDustAndScratches.ck) |
| GIM-13.12 | [repairLocalRasterImperfection.ck](Raster-Local-Retouching/repairLocalRasterImperfection.ck) |

<a id="gim-14"></a>

## Raster Color Models and Pixel Precision (GIM-14)

| Capability | Example |
| --- | --- |
| GIM-14.01 | [readRasterRgbComponents.ck](Raster-Color-Models-and-Pixel-Precision/readRasterRgbComponents.ck) |
| GIM-14.02 | [convertRasterRgbToGray.ck](Raster-Color-Models-and-Pixel-Precision/convertRasterRgbToGray.ck) |
| GIM-14.03 | [encodeRasterColorIndices.ck](Raster-Color-Models-and-Pixel-Precision/encodeRasterColorIndices.ck) |
| GIM-14.04 | [convertRasterRgbToHsv.ck](Raster-Color-Models-and-Pixel-Precision/convertRasterRgbToHsv.ck) |
| GIM-14.05 | [convertRasterRgbToHsl.ck](Raster-Color-Models-and-Pixel-Precision/convertRasterRgbToHsl.ck) |
| GIM-14.06 | [convertRasterRgbToLab.ck](Raster-Color-Models-and-Pixel-Precision/convertRasterRgbToLab.ck) |
| GIM-14.07 | [convertRasterLabToLch.ck](Raster-Color-Models-and-Pixel-Precision/convertRasterLabToLch.ck) |
| GIM-14.08 | [measureRasterPixelPrecision.ck](Raster-Color-Models-and-Pixel-Precision/measureRasterPixelPrecision.ck) |
| GIM-14.09 | [linearizeRasterSrgb.ck](Raster-Color-Models-and-Pixel-Precision/linearizeRasterSrgb.ck) |
| GIM-14.15 | [defineRasterIndexedPalette.ck](Raster-Color-Models-and-Pixel-Precision/defineRasterIndexedPalette.ck) |
| GIM-14.16 | [reorderRasterIndexedPalette.ck](Raster-Color-Models-and-Pixel-Precision/reorderRasterIndexedPalette.ck) |
| GIM-14.17 | [ditherRasterIndexedColors.ck](Raster-Color-Models-and-Pixel-Precision/ditherRasterIndexedColors.ck) |

<a id="gim-15"></a>

## Raster Color and Tonal Adjustments (GIM-15)

| Capability | Example |
| --- | --- |
| GIM-15.01 | [adjustRasterBrightness.ck](Raster-Color-and-Tonal-Adjustments/adjustRasterBrightness.ck) |
| GIM-15.02 | [adjustRasterContrast.ck](Raster-Color-and-Tonal-Adjustments/adjustRasterContrast.ck) |
| GIM-15.03 | [adjustRasterExposure.ck](Raster-Color-and-Tonal-Adjustments/adjustRasterExposure.ck) |
| GIM-15.04 | [adjustRasterGamma.ck](Raster-Color-and-Tonal-Adjustments/adjustRasterGamma.ck) |
| GIM-15.05 | [adjustRasterInputLevels.ck](Raster-Color-and-Tonal-Adjustments/adjustRasterInputLevels.ck) |
| GIM-15.06 | [applyRasterTonalCurve.ck](Raster-Color-and-Tonal-Adjustments/applyRasterTonalCurve.ck) |
| GIM-15.07 | [balanceRasterColorChannels.ck](Raster-Color-and-Tonal-Adjustments/balanceRasterColorChannels.ck) |
| GIM-15.08 | [warmRasterColorTemperature.ck](Raster-Color-and-Tonal-Adjustments/warmRasterColorTemperature.ck) |
| GIM-15.09 | [shiftRasterHue.ck](Raster-Color-and-Tonal-Adjustments/shiftRasterHue.ck) |
| GIM-15.10 | [scaleRasterSaturation.ck](Raster-Color-and-Tonal-Adjustments/scaleRasterSaturation.ck) |
| GIM-15.11 | [adjustRasterLchChroma.ck](Raster-Color-and-Tonal-Adjustments/adjustRasterLchChroma.ck) |
| GIM-15.12 | [colorizeRasterUniformHue.ck](Raster-Color-and-Tonal-Adjustments/colorizeRasterUniformHue.ck) |
| GIM-15.13 | [desaturateRasterToGrayscale.ck](Raster-Color-and-Tonal-Adjustments/desaturateRasterToGrayscale.ck) |
| GIM-15.14 | [invertRasterRgbColors.ck](Raster-Color-and-Tonal-Adjustments/invertRasterRgbColors.ck) |
| GIM-15.15 | [invertRasterHsvValue.ck](Raster-Color-and-Tonal-Adjustments/invertRasterHsvValue.ck) |
| GIM-15.16 | [posterizeRasterColorLevels.ck](Raster-Color-and-Tonal-Adjustments/posterizeRasterColorLevels.ck) |
| GIM-15.17 | [thresholdRasterBrightness.ck](Raster-Color-and-Tonal-Adjustments/thresholdRasterBrightness.ck) |
| GIM-15.18 | [balanceRasterWhiteAutomatically.ck](Raster-Color-and-Tonal-Adjustments/balanceRasterWhiteAutomatically.ck) |
| GIM-15.19 | [equalizeRasterLumaHistogram.ck](Raster-Color-and-Tonal-Adjustments/equalizeRasterLumaHistogram.ck) |
| GIM-15.20 | [expandRasterLumaContrast.ck](Raster-Color-and-Tonal-Adjustments/expandRasterLumaContrast.ck) |
| GIM-15.21 | [mixRasterColorChannels.ck](Raster-Color-and-Tonal-Adjustments/mixRasterColorChannels.ck) |
| GIM-15.22 | [replaceRasterColorWithinTolerance.ck](Raster-Color-and-Tonal-Adjustments/replaceRasterColorWithinTolerance.ck) |
| GIM-15.23 | [rotateRasterHslColors.ck](Raster-Color-and-Tonal-Adjustments/rotateRasterHslColors.ck) |
| GIM-15.24 | [recoverRasterShadowsAndHighlights.ck](Raster-Color-and-Tonal-Adjustments/recoverRasterShadowsAndHighlights.ck) |

<a id="gim-16"></a>

## Raster Histograms and Image Analysis (GIM-16)

| Capability | Example |
| --- | --- |
| GIM-16.01 | [measureGlobalRasterHistogram.ck](Raster-Histograms-and-Image-Analysis/measureGlobalRasterHistogram.ck) |
| GIM-16.02 | [measureRasterChannelHistogram.ck](Raster-Histograms-and-Image-Analysis/measureRasterChannelHistogram.ck) |
| GIM-16.03 | [measureRegionalRasterHistogram.ck](Raster-Histograms-and-Image-Analysis/measureRegionalRasterHistogram.ck) |
| GIM-16.04 | [measureMeanRasterChannel.ck](Raster-Histograms-and-Image-Analysis/measureMeanRasterChannel.ck) |
| GIM-16.05 | [measureRasterStandardDeviation.ck](Raster-Histograms-and-Image-Analysis/measureRasterStandardDeviation.ck) |
| GIM-16.06 | [measureMedianRasterChannel.ck](Raster-Histograms-and-Image-Analysis/measureMedianRasterChannel.ck) |
| GIM-16.07 | [measureRasterChannelPercentile.ck](Raster-Histograms-and-Image-Analysis/measureRasterChannelPercentile.ck) |
| GIM-16.08 | [countRasterValuesInRange.ck](Raster-Histograms-and-Image-Analysis/countRasterValuesInRange.ck) |
| GIM-16.09 | [measureRasterPercentInRange.ck](Raster-Histograms-and-Image-Analysis/measureRasterPercentInRange.ck) |
| GIM-16.10 | [sampleRasterPixelColor.ck](Raster-Histograms-and-Image-Analysis/sampleRasterPixelColor.ck) |
| GIM-16.11 | [sampleAverageRasterColor.ck](Raster-Histograms-and-Image-Analysis/sampleAverageRasterColor.ck) |
| GIM-16.12 | [compareAlignedRasterImages.ck](Raster-Histograms-and-Image-Analysis/compareAlignedRasterImages.ck) |

<a id="gim-17"></a>

## Raster Blur and Smoothing Filters (GIM-17)

| Capability | Example |
| --- | --- |
| GIM-17.01 | [blurRasterWithGaussian.ck](Raster-Blur-and-Smoothing-Filters/blurRasterWithGaussian.ck) |
| GIM-17.02 | [blurRasterSelectively.ck](Raster-Blur-and-Smoothing-Filters/blurRasterSelectively.ck) |
| GIM-17.03 | [filterRasterWithMedian.ck](Raster-Blur-and-Smoothing-Filters/filterRasterWithMedian.ck) |
| GIM-17.04 | [blurRasterWithLinearMotion.ck](Raster-Blur-and-Smoothing-Filters/blurRasterWithLinearMotion.ck) |
| GIM-17.05 | [blurRasterWithCircularMotion.ck](Raster-Blur-and-Smoothing-Filters/blurRasterWithCircularMotion.ck) |
| GIM-17.06 | [blurRasterWithRadialMotion.ck](Raster-Blur-and-Smoothing-Filters/blurRasterWithRadialMotion.ck) |
| GIM-17.07 | [blurRasterWithDiskAperture.ck](Raster-Blur-and-Smoothing-Filters/blurRasterWithDiskAperture.ck) |
| GIM-17.08 | [focusRasterRegionWithBlurMap.ck](Raster-Blur-and-Smoothing-Filters/focusRasterRegionWithBlurMap.ck) |
| GIM-17.09 | [varyRasterBlurRadius.ck](Raster-Blur-and-Smoothing-Filters/varyRasterBlurRadius.ck) |
| GIM-17.10 | [denoiseRasterWithWaveletStages.ck](Raster-Blur-and-Smoothing-Filters/denoiseRasterWithWaveletStages.ck) |
| GIM-17.11 | [smoothRasterWithMeanCurvature.ck](Raster-Blur-and-Smoothing-Filters/smoothRasterWithMeanCurvature.ck) |
| GIM-17.12 | [filterRasterWithBilateralWeights.ck](Raster-Blur-and-Smoothing-Filters/filterRasterWithBilateralWeights.ck) |
| GIM-17.13 | [pixelateRasterBlocks.ck](Raster-Blur-and-Smoothing-Filters/pixelateRasterBlocks.ck) |

<a id="gim-18"></a>

## Raster Sharpening and Restoration (GIM-18)

| Capability | Example |
| --- | --- |
| GIM-18.01 | [sharpenRasterWithUnsharpMask.ck](Raster-Sharpening-and-Restoration/sharpenRasterWithUnsharpMask.ck) |
| GIM-18.02 | [highPassRasterDetail.ck](Raster-Sharpening-and-Restoration/highPassRasterDetail.ck) |
| GIM-18.03 | [removeRasterImpulseNoise.ck](Raster-Sharpening-and-Restoration/removeRasterImpulseNoise.ck) |
| GIM-18.04 | [denoiseRasterWithDct.ck](Raster-Sharpening-and-Restoration/denoiseRasterWithDct.ck) |
| GIM-18.05 | [denoiseRasterWithoutSmearingEdges.ck](Raster-Sharpening-and-Restoration/denoiseRasterWithoutSmearingEdges.ck) |
| GIM-18.06 | [smoothRasterEdgeAliases.ck](Raster-Sharpening-and-Restoration/smoothRasterEdgeAliases.ck) |
| GIM-18.07 | [deinterlaceRasterRows.ck](Raster-Sharpening-and-Restoration/deinterlaceRasterRows.ck) |
| GIM-18.08 | [enhanceRasterColorSaturation.ck](Raster-Sharpening-and-Restoration/enhanceRasterColorSaturation.ck) |
| GIM-18.09 | [filterSymmetricRasterNeighbors.ck](Raster-Sharpening-and-Restoration/filterSymmetricRasterNeighbors.ck) |

<a id="gim-19"></a>

## Raster Geometric Distortion Filters (GIM-19)

| Capability | Example |
| --- | --- |
| GIM-19.01 | [distortRasterBarrel.ck](Raster-Geometric-Distortion-Filters/distortRasterBarrel.ck) |
| GIM-19.02 | [distortRasterPincushion.ck](Raster-Geometric-Distortion-Filters/distortRasterPincushion.ck) |
| GIM-19.03 | [correctRasterLensDistortion.ck](Raster-Geometric-Distortion-Filters/correctRasterLensDistortion.ck) |
| GIM-19.04 | [refractRasterThroughSphere.ck](Raster-Geometric-Distortion-Filters/refractRasterThroughSphere.ck) |
| GIM-19.05 | [distortRasterSpherically.ck](Raster-Geometric-Distortion-Filters/distortRasterSpherically.ck) |
| GIM-19.06 | [warpRasterWithWaves.ck](Raster-Geometric-Distortion-Filters/warpRasterWithWaves.ck) |
| GIM-19.07 | [rippleRasterRadially.ck](Raster-Geometric-Distortion-Filters/rippleRasterRadially.ck) |
| GIM-19.08 | [twistRasterLocally.ck](Raster-Geometric-Distortion-Filters/twistRasterLocally.ck) |
| GIM-19.09 | [pinchRasterLocally.ck](Raster-Geometric-Distortion-Filters/pinchRasterLocally.ck) |
| GIM-19.10 | [bendRasterWithDisplacementCurve.ck](Raster-Geometric-Distortion-Filters/bendRasterWithDisplacementCurve.ck) |
| GIM-19.11 | [shiftRasterRowsSinusoidally.ck](Raster-Geometric-Distortion-Filters/shiftRasterRowsSinusoidally.ck) |
| GIM-19.12 | [distortRasterIntoMosaicTiles.ck](Raster-Geometric-Distortion-Filters/distortRasterIntoMosaicTiles.ck) |
| GIM-19.13 | [warpRasterPanorama.ck](Raster-Geometric-Distortion-Filters/warpRasterPanorama.ck) |
| GIM-19.14 | [projectRasterAsLittlePlanet.ck](Raster-Geometric-Distortion-Filters/projectRasterAsLittlePlanet.ck) |
| GIM-19.15 | [streakRasterEdgesWithWind.ck](Raster-Geometric-Distortion-Filters/streakRasterEdgesWithWind.ck) |

<a id="gim-20"></a>

## Raster Light and Shadow Effects (GIM-20)

| Capability | Example |
| --- | --- |
| GIM-20.01 | [castRasterOuterShadow.ck](Raster-Light-and-Shadow-Effects/castRasterOuterShadow.ck) |
| GIM-20.02 | [castRasterInnerShadow.ck](Raster-Light-and-Shadow-Effects/castRasterInnerShadow.ck) |
| GIM-20.03 | [castRasterLongShadow.ck](Raster-Light-and-Shadow-Effects/castRasterLongShadow.ck) |
| GIM-20.04 | [lightRasterFromDirection.ck](Raster-Light-and-Shadow-Effects/lightRasterFromDirection.ck) |
| GIM-20.05 | [lightRasterWithPointSource.ck](Raster-Light-and-Shadow-Effects/lightRasterWithPointSource.ck) |
| GIM-20.06 | [shadeRasterWithAmbientLight.ck](Raster-Light-and-Shadow-Effects/shadeRasterWithAmbientLight.ck) |
| GIM-20.07 | [embossRasterLuminance.ck](Raster-Light-and-Shadow-Effects/embossRasterLuminance.ck) |
| GIM-20.08 | [addRasterLensReflection.ck](Raster-Light-and-Shadow-Effects/addRasterLensReflection.ck) |
| GIM-20.09 | [renderRasterSupernovaGlow.ck](Raster-Light-and-Shadow-Effects/renderRasterSupernovaGlow.ck) |
| GIM-20.10 | [softenRasterWithGlow.ck](Raster-Light-and-Shadow-Effects/softenRasterWithGlow.ck) |
| GIM-20.11 | [bloomRasterHighlights.ck](Raster-Light-and-Shadow-Effects/bloomRasterHighlights.ck) |
| GIM-20.12 | [glowInsideRasterSilhouette.ck](Raster-Light-and-Shadow-Effects/glowInsideRasterSilhouette.ck) |
| GIM-20.13 | [darkenRasterCornersWithVignette.ck](Raster-Light-and-Shadow-Effects/darkenRasterCornersWithVignette.ck) |
| GIM-20.14 | [bevelRasterAlphaEdge.ck](Raster-Light-and-Shadow-Effects/bevelRasterAlphaEdge.ck) |

<a id="gim-21"></a>

## Raster Noise and Pixel Perturbation (GIM-21)

| Capability | Example |
| --- | --- |
| GIM-21.01 | [perturbRasterRgbChannels.ck](Raster-Noise-and-Pixel-Perturbation/perturbRasterRgbChannels.ck) |
| GIM-21.02 | [perturbRasterHsvChannels.ck](Raster-Noise-and-Pixel-Perturbation/perturbRasterHsvChannels.ck) |
| GIM-21.03 | [perturbRasterCielchChannels.ck](Raster-Noise-and-Pixel-Perturbation/perturbRasterCielchChannels.ck) |
| GIM-21.04 | [hurlRasterColors.ck](Raster-Noise-and-Pixel-Perturbation/hurlRasterColors.ck) |
| GIM-21.05 | [pickRasterNeighborColors.ck](Raster-Noise-and-Pixel-Perturbation/pickRasterNeighborColors.ck) |
| GIM-21.06 | [slurRasterColorsUpward.ck](Raster-Noise-and-Pixel-Perturbation/slurRasterColorsUpward.ck) |
| GIM-21.07 | [spreadRasterNeighborColors.ck](Raster-Noise-and-Pixel-Perturbation/spreadRasterNeighborColors.ck) |
| GIM-21.08 | [reproduceRasterNoiseWithSeed.ck](Raster-Noise-and-Pixel-Perturbation/reproduceRasterNoiseWithSeed.ck) |

<a id="gim-22"></a>

## Raster Edge Detection (GIM-22)

| Capability | Example |
| --- | --- |
| GIM-22.01 | [detectRasterEdgesByDifferenceOfGaussians.ck](Raster-Edge-Detection/detectRasterEdgesByDifferenceOfGaussians.ck) |
| GIM-22.02 | [detectRasterSobelEdges.ck](Raster-Edge-Detection/detectRasterSobelEdges.ck) |
| GIM-22.03 | [detectRasterLaplacianEdges.ck](Raster-Edge-Detection/detectRasterLaplacianEdges.ck) |
| GIM-22.04 | [detectRasterPrewittEdges.ck](Raster-Edge-Detection/detectRasterPrewittEdges.ck) |
| GIM-22.05 | [detectRasterRobertsEdges.ck](Raster-Edge-Detection/detectRasterRobertsEdges.ck) |
| GIM-22.06 | [detectRasterKirschEdges.ck](Raster-Edge-Detection/detectRasterKirschEdges.ck) |
| GIM-22.07 | [detectRasterFiniteDifferenceGradient.ck](Raster-Edge-Detection/detectRasterFiniteDifferenceGradient.ck) |
| GIM-22.08 | [colorRasterEdgesWithNeon.ck](Raster-Edge-Detection/colorRasterEdgesWithNeon.ck) |

<a id="gim-23"></a>

## Raster Convolution Morphology and Pixel Arithmetic (GIM-23)

| Capability | Example |
| --- | --- |
| GIM-23.01 | [convolveRasterWithCustomKernel.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/convolveRasterWithCustomKernel.ck) |
| GIM-23.02 | [dilateRasterRedChannel.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/dilateRasterRedChannel.ck) |
| GIM-23.03 | [erodeRasterRedChannel.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/erodeRasterRedChannel.ck) |
| GIM-23.04 | [measureRasterMorphologicalDistance.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/measureRasterMorphologicalDistance.ck) |
| GIM-23.05 | [deriveRasterNormalMap.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/deriveRasterNormalMap.ck) |
| GIM-23.06 | [findRasterAbsoluteDifference.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/findRasterAbsoluteDifference.ck) |
| GIM-23.07 | [addRasterPixelValues.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/addRasterPixelValues.ck) |
| GIM-23.08 | [subtractRasterPixelValues.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/subtractRasterPixelValues.ck) |
| GIM-23.09 | [multiplyRasterPixelValues.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/multiplyRasterPixelValues.ck) |
| GIM-23.10 | [divideRasterPixelValues.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/divideRasterPixelValues.ck) |
| GIM-23.11 | [propagateRasterNeighborValues.ck](Raster-Convolution-Morphology-and-Pixel-Arithmetic/propagateRasterNeighborValues.ck) |

<a id="gim-24"></a>

## Raster Artistic Effects and Segmentation (GIM-24)

| Capability | Example |
| --- | --- |
| GIM-24.01 | [textureRasterLikeCanvas.ck](Raster-Artistic-Effects-and-Segmentation/textureRasterLikeCanvas.ck) |
| GIM-24.02 | [stylizeRasterAsCartoon.ck](Raster-Artistic-Effects-and-Segmentation/stylizeRasterAsCartoon.ck) |
| GIM-24.03 | [composeRasterCubistTiles.ck](Raster-Artistic-Effects-and-Segmentation/composeRasterCubistTiles.ck) |
| GIM-24.04 | [distortRasterThroughGlassTiles.ck](Raster-Artistic-Effects-and-Segmentation/distortRasterThroughGlassTiles.ck) |
| GIM-24.05 | [stylizeRasterAsOilPaint.ck](Raster-Artistic-Effects-and-Segmentation/stylizeRasterAsOilPaint.ck) |
| GIM-24.06 | [stylizeRasterAsPhotocopy.ck](Raster-Artistic-Effects-and-Segmentation/stylizeRasterAsPhotocopy.ck) |
| GIM-24.07 | [clusterRasterColorsWithSlicStyle.ck](Raster-Artistic-Effects-and-Segmentation/clusterRasterColorsWithSlicStyle.ck) |
| GIM-24.08 | [segmentRasterWithWaterpixelsStyle.ck](Raster-Artistic-Effects-and-Segmentation/segmentRasterWithWaterpixelsStyle.ck) |
| GIM-24.09 | [textureRasterLikeTextile.ck](Raster-Artistic-Effects-and-Segmentation/textureRasterLikeTextile.ck) |
| GIM-24.10 | [stylizeRasterWithImpressionistStrokes.ck](Raster-Artistic-Effects-and-Segmentation/stylizeRasterWithImpressionistStrokes.ck) |
| GIM-24.11 | [integrateRasterColorsAlongIsophotes.ck](Raster-Artistic-Effects-and-Segmentation/integrateRasterColorsAlongIsophotes.ck) |
| GIM-24.12 | [weaveRasterTexture.ck](Raster-Artistic-Effects-and-Segmentation/weaveRasterTexture.ck) |

<a id="gim-25"></a>

## Raster Decorative Effects (GIM-25)

| Capability | Example |
| --- | --- |
| GIM-25.01 | [paintRasterSolidBorder.ck](Raster-Decorative-Effects/paintRasterSolidBorder.ck) |
| GIM-25.02 | [featherRasterDecorativeBorder.ck](Raster-Decorative-Effects/featherRasterDecorativeBorder.ck) |
| GIM-25.03 | [roundRasterDecorativeCorners.ck](Raster-Decorative-Effects/roundRasterDecorativeCorners.ck) |
| GIM-25.04 | [ageRasterPhotograph.ck](Raster-Decorative-Effects/ageRasterPhotograph.ck) |
| GIM-25.05 | [frameRasterLikeFilmSlide.ck](Raster-Decorative-Effects/frameRasterLikeFilmSlide.ck) |
| GIM-25.06 | [addRasterProceduralFog.ck](Raster-Decorative-Effects/addRasterProceduralFog.ck) |
| GIM-25.07 | [stainRasterWithProceduralColor.ck](Raster-Decorative-Effects/stainRasterWithProceduralColor.ck) |
| GIM-25.08 | [carveRasterStencilRelief.ck](Raster-Decorative-Effects/carveRasterStencilRelief.ck) |
| GIM-25.09 | [renderRasterChromeStencil.ck](Raster-Decorative-Effects/renderRasterChromeStencil.ck) |
| GIM-25.10 | [embossRasterDecorativeRelief.ck](Raster-Decorative-Effects/embossRasterDecorativeRelief.ck) |

<a id="gim-26"></a>

## Raster Texture Mapping and Projections (GIM-26)

| Capability | Example |
| --- | --- |
| GIM-26.01 | [remapRasterAbsoluteCoordinates.ck](Raster-Texture-Mapping-and-Projections/remapRasterAbsoluteCoordinates.ck) |
| GIM-26.02 | [remapRasterRelativeCoordinates.ck](Raster-Texture-Mapping-and-Projections/remapRasterRelativeCoordinates.ck) |
| GIM-26.03 | [remapRasterThroughFractalIteration.ck](Raster-Texture-Mapping-and-Projections/remapRasterThroughFractalIteration.ck) |
| GIM-26.04 | [remapRasterLikeKaleidoscope.ck](Raster-Texture-Mapping-and-Projections/remapRasterLikeKaleidoscope.ck) |
| GIM-26.05 | [compositeRecursiveRasterTransforms.ck](Raster-Texture-Mapping-and-Projections/compositeRecursiveRasterTransforms.ck) |
| GIM-26.06 | [compositeRasterPaperTiles.ck](Raster-Texture-Mapping-and-Projections/compositeRasterPaperTiles.ck) |
| GIM-26.07 | [samplePeriodicRasterTexture.ck](Raster-Texture-Mapping-and-Projections/samplePeriodicRasterTexture.ck) |
| GIM-26.08 | [blendRasterTextureSeam.ck](Raster-Texture-Mapping-and-Projections/blendRasterTextureSeam.ck) |
| GIM-26.09 | [repeatRasterMiniatures.ck](Raster-Texture-Mapping-and-Projections/repeatRasterMiniatures.ck) |
| GIM-26.10 | [projectRasterTextureOntoPlane.ck](Raster-Texture-Mapping-and-Projections/projectRasterTextureOntoPlane.ck) |
| GIM-26.11 | [projectRasterTextureOntoSphere.ck](Raster-Texture-Mapping-and-Projections/projectRasterTextureOntoSphere.ck) |
| GIM-26.12 | [projectRasterTextureOntoCylinder.ck](Raster-Texture-Mapping-and-Projections/projectRasterTextureOntoCylinder.ck) |
| GIM-26.13 | [projectRasterTextureOntoCubeFace.ck](Raster-Texture-Mapping-and-Projections/projectRasterTextureOntoCubeFace.ck) |
| GIM-26.14 | [remapRasterToPolarCoordinates.ck](Raster-Texture-Mapping-and-Projections/remapRasterToPolarCoordinates.ck) |

<a id="gim-27"></a>

## Raster Procedural Patterns and Noise (GIM-27)

| Capability | Example |
| --- | --- |
| GIM-27.01 | [paintRasterPerlinNoise.ck](Raster-Procedural-Patterns-and-Noise/paintRasterPerlinNoise.ck) |
| GIM-27.02 | [paintRasterSimplexNoise.ck](Raster-Procedural-Patterns-and-Noise/paintRasterSimplexNoise.ck) |
| GIM-27.03 | [paintRasterCellularNoise.ck](Raster-Procedural-Patterns-and-Noise/paintRasterCellularNoise.ck) |
| GIM-27.04 | [paintRasterSolidNoise.ck](Raster-Procedural-Patterns-and-Noise/paintRasterSolidNoise.ck) |
| GIM-27.05 | [paintRasterPlasmaNoise.ck](Raster-Procedural-Patterns-and-Noise/paintRasterPlasmaNoise.ck) |
| GIM-27.06 | [generateRasterCheckerboard.ck](Raster-Procedural-Patterns-and-Noise/generateRasterCheckerboard.ck) |
| GIM-27.07 | [generateRasterGrid.ck](Raster-Procedural-Patterns-and-Noise/generateRasterGrid.ck) |
| GIM-27.08 | [generateRasterMazeTiles.ck](Raster-Procedural-Patterns-and-Noise/generateRasterMazeTiles.ck) |
| GIM-27.09 | [generateRasterMandelbrot.ck](Raster-Procedural-Patterns-and-Noise/generateRasterMandelbrot.ck) |
| GIM-27.10 | [generateRasterJulia.ck](Raster-Procedural-Patterns-and-Noise/generateRasterJulia.ck) |
| GIM-27.11 | [generateRasterDiffractionRings.ck](Raster-Procedural-Patterns-and-Noise/generateRasterDiffractionRings.ck) |
| GIM-27.12 | [generateRasterSineBars.ck](Raster-Procedural-Patterns-and-Noise/generateRasterSineBars.ck) |
| GIM-27.13 | [generateRasterSpiral.ck](Raster-Procedural-Patterns-and-Noise/generateRasterSpiral.ck) |
| GIM-27.14 | [generateContinuousRasterNoiseTexture.ck](Raster-Procedural-Patterns-and-Noise/generateContinuousRasterNoiseTexture.ck) |

<a id="gim-28"></a>

## Raster Text and Typography (GIM-28)

| Capability | Example |
| --- | --- |
| GIM-28.01 | [createRasterTextLayer.ck](Raster-Text-and-Typography/createRasterTextLayer.ck) |
| GIM-28.02 | [editRasterTextBeforeRendering.ck](Raster-Text-and-Typography/editRasterTextBeforeRendering.ck) |
| GIM-28.03 | [chooseFontForRasterText.ck](Raster-Text-and-Typography/chooseFontForRasterText.ck) |
| GIM-28.04 | [setRasterTextFontSize.ck](Raster-Text-and-Typography/setRasterTextFontSize.ck) |
| GIM-28.05 | [setRasterTextColor.ck](Raster-Text-and-Typography/setRasterTextColor.ck) |
| GIM-28.06 | [rasterizeMixedTextStyles.ck](Raster-Text-and-Typography/rasterizeMixedTextStyles.ck) |
| GIM-28.07 | [alignRasterTextParagraph.ck](Raster-Text-and-Typography/alignRasterTextParagraph.ck) |
| GIM-28.08 | [spaceRasterTextLines.ck](Raster-Text-and-Typography/spaceRasterTextLines.ck) |
| GIM-28.09 | [trackRasterTextCharacters.ck](Raster-Text-and-Typography/trackRasterTextCharacters.ck) |
| GIM-28.10 | [indentRasterTextParagraph.ck](Raster-Text-and-Typography/indentRasterTextParagraph.ck) |
| GIM-28.11 | [setRasterTextDirection.ck](Raster-Text-and-Typography/setRasterTextDirection.ck) |
| GIM-28.12 | [placeRasterGlyphsAlongCurve.ck](Raster-Text-and-Typography/placeRasterGlyphsAlongCurve.ck) |
| GIM-28.13 | [convertRasterTextSourceToPaths.ck](Raster-Text-and-Typography/convertRasterTextSourceToPaths.ck) |
| GIM-28.14 | [rasterizeTextToImageBuffer.ck](Raster-Text-and-Typography/rasterizeTextToImageBuffer.ck) |

<a id="gim-29"></a>

## Raster Frame Sequences and Animation (GIM-29)

| Capability | Example |
| --- | --- |
| GIM-29.01 | [createRasterSequenceFrames.ck](Raster-Frame-Sequences-and-Animation/createRasterSequenceFrames.ck) |
| GIM-29.02 | [duplicateRasterSequenceFrame.ck](Raster-Frame-Sequences-and-Animation/duplicateRasterSequenceFrame.ck) |
| GIM-29.03 | [reorderRasterSequenceFrames.ck](Raster-Frame-Sequences-and-Animation/reorderRasterSequenceFrames.ck) |
| GIM-29.04 | [removeRasterSequenceFrame.ck](Raster-Frame-Sequences-and-Animation/removeRasterSequenceFrame.ck) |
| GIM-29.05 | [timeRasterSequenceFrames.ck](Raster-Frame-Sequences-and-Animation/timeRasterSequenceFrames.ck) |
| GIM-29.06 | [compositeIncrementalRasterFrames.ck](Raster-Frame-Sequences-and-Animation/compositeIncrementalRasterFrames.ck) |
| GIM-29.07 | [replaceRasterSequenceFrame.ck](Raster-Frame-Sequences-and-Animation/replaceRasterSequenceFrame.ck) |
| GIM-29.08 | [repeatRasterSequencePlayback.ck](Raster-Frame-Sequences-and-Animation/repeatRasterSequencePlayback.ck) |
| GIM-29.09 | [mergeRepeatedRasterSequenceFrames.ck](Raster-Frame-Sequences-and-Animation/mergeRepeatedRasterSequenceFrames.ck) |
| GIM-29.10 | [coalesceRasterGifFrames.ck](Raster-Frame-Sequences-and-Animation/coalesceRasterGifFrames.ck) |

<a id="gim-30"></a>

## Raster File Import and Export (GIM-30)

| Capability | Example |
| --- | --- |
| GIM-30.01 | [importRasterImage.ck](Raster-File-Import-and-Export/importRasterImage.ck) |
| GIM-30.02 | [exportRasterImage.ck](Raster-File-Import-and-Export/exportRasterImage.ck) |
| GIM-30.03 | [convertRasterFile.ck](Raster-File-Import-and-Export/convertRasterFile.ck) |
| GIM-30.04 | [importRasterLayers.ck](Raster-File-Import-and-Export/importRasterLayers.ck) |
| GIM-30.05 | [importMultipageTiff.ck](Raster-File-Import-and-Export/importMultipageTiff.ck) |
| GIM-30.06 | [exportMultipageTiff.ck](Raster-File-Import-and-Export/exportMultipageTiff.ck) |
| GIM-30.07 | [importAnimatedRaster.ck](Raster-File-Import-and-Export/importAnimatedRaster.ck) |
| GIM-30.08 | [exportAnimatedRaster.ck](Raster-File-Import-and-Export/exportAnimatedRaster.ck) |
| GIM-30.09 | [compressRasterTiff.ck](Raster-File-Import-and-Export/compressRasterTiff.ck) |
| GIM-30.10 | [setJpegQuality.ck](Raster-File-Import-and-Export/setJpegQuality.ck) |
| GIM-30.11 | [preserveRasterTransparency.ck](Raster-File-Import-and-Export/preserveRasterTransparency.ck) |
| GIM-30.12 | [exportSelectedLayers.ck](Raster-File-Import-and-Export/exportSelectedLayers.ck) |
| GIM-30.13 | [detectRasterFormat.ck](Raster-File-Import-and-Export/detectRasterFormat.ck) |
| GIM-30.14 | [validateRasterFile.ck](Raster-File-Import-and-Export/validateRasterFile.ck) |

<a id="gim-31"></a>

## Raster File Metadata and Profiles (GIM-31)

| Capability | Example |
| --- | --- |
| GIM-31.01 | [readRasterExif.ck](Raster-File-Metadata-and-Profiles/readRasterExif.ck) |
| GIM-31.02 | [writeRasterExif.ck](Raster-File-Metadata-and-Profiles/writeRasterExif.ck) |
| GIM-31.03 | [readRasterIptc.ck](Raster-File-Metadata-and-Profiles/readRasterIptc.ck) |
| GIM-31.04 | [writeRasterIptc.ck](Raster-File-Metadata-and-Profiles/writeRasterIptc.ck) |
| GIM-31.05 | [readRasterXmp.ck](Raster-File-Metadata-and-Profiles/readRasterXmp.ck) |
| GIM-31.06 | [writeRasterXmp.ck](Raster-File-Metadata-and-Profiles/writeRasterXmp.ck) |
| GIM-31.07 | [removeRasterProfile.ck](Raster-File-Metadata-and-Profiles/removeRasterProfile.ck) |
| GIM-31.08 | [preserveRasterProfiles.ck](Raster-File-Metadata-and-Profiles/preserveRasterProfiles.ck) |
| GIM-31.09 | [writeCustomRasterMetadata.ck](Raster-File-Metadata-and-Profiles/writeCustomRasterMetadata.ck) |
| GIM-31.10 | [applyRasterOrientation.ck](Raster-File-Metadata-and-Profiles/applyRasterOrientation.ck) |
| GIM-31.11 | [setRasterDpi.ck](Raster-File-Metadata-and-Profiles/setRasterDpi.ck) |
| GIM-31.12 | [setRasterResolutionUnits.ck](Raster-File-Metadata-and-Profiles/setRasterResolutionUnits.ck) |

<a id="gim-32"></a>

## Raster Effect Chains (GIM-32)

| Capability | Example |
| --- | --- |
| GIM-32.01 | [createRasterEffect.ck](Raster-Effect-Chains/createRasterEffect.ck) |
| GIM-32.02 | [assignEffectToLayer.ck](Raster-Effect-Chains/assignEffectToLayer.ck) |
| GIM-32.03 | [editEffectParameters.ck](Raster-Effect-Chains/editEffectParameters.ck) |
| GIM-32.04 | [enableRasterEffect.ck](Raster-Effect-Chains/enableRasterEffect.ck) |
| GIM-32.05 | [disableRasterEffect.ck](Raster-Effect-Chains/disableRasterEffect.ck) |
| GIM-32.06 | [reorderRasterEffects.ck](Raster-Effect-Chains/reorderRasterEffects.ck) |
| GIM-32.07 | [removeRasterEffect.ck](Raster-Effect-Chains/removeRasterEffect.ck) |
| GIM-32.08 | [chainRasterEffects.ck](Raster-Effect-Chains/chainRasterEffects.ck) |
| GIM-32.09 | [bakeRasterEffects.ck](Raster-Effect-Chains/bakeRasterEffects.ck) |
| GIM-32.10 | [setRasterEffectOpacity.ck](Raster-Effect-Chains/setRasterEffectOpacity.ck) |
| GIM-32.11 | [blendRasterEffect.ck](Raster-Effect-Chains/blendRasterEffect.ck) |
| GIM-32.12 | [maskRasterEffect.ck](Raster-Effect-Chains/maskRasterEffect.ck) |

<a id="gim-34"></a>

## Raster Reusable Resources (GIM-34)

| Capability | Example |
| --- | --- |
| GIM-34.01 | [buildReusableRasterBrushResource.ck](Raster-Reusable-Resources/buildReusableRasterBrushResource.ck) |
| GIM-34.02 | [reuseRasterGradientResource.ck](Raster-Reusable-Resources/reuseRasterGradientResource.ck) |
| GIM-34.03 | [reuseRasterPatternResource.ck](Raster-Reusable-Resources/reuseRasterPatternResource.ck) |
| GIM-34.05 | [enumerateFontsForRasterText.ck](Raster-Reusable-Resources/enumerateFontsForRasterText.ck) |
| GIM-34.07 | [duplicateRasterBrushResource.ck](Raster-Reusable-Resources/duplicateRasterBrushResource.ck) |
| GIM-34.08 | [removeRasterPatternFromCollection.ck](Raster-Reusable-Resources/removeRasterPatternFromCollection.ck) |
| GIM-34.09 | [importRasterPatternResource.ck](Raster-Reusable-Resources/importRasterPatternResource.ck) |

<a id="gim-35"></a>

## Raster Batch Processing and Automation (GIM-35)

| Capability | Example |
| --- | --- |
| GIM-35.01 | [processRasterHeadlessly.ck](Raster-Batch-Processing-and-Automation/processRasterHeadlessly.ck) |
| GIM-35.02 | [resizeRasterImagesInBatch.ck](Raster-Batch-Processing-and-Automation/resizeRasterImagesInBatch.ck) |
| GIM-35.03 | [sequenceRasterProcessingOperations.ck](Raster-Batch-Processing-and-Automation/sequenceRasterProcessingOperations.ck) |
| GIM-35.04 | [processRasterImageCollection.ck](Raster-Batch-Processing-and-Automation/processRasterImageCollection.ck) |
| GIM-35.05 | [parameterizeRasterEdit.ck](Raster-Batch-Processing-and-Automation/parameterizeRasterEdit.ck) |
| GIM-35.06 | [validateRasterEditInput.ck](Raster-Batch-Processing-and-Automation/validateRasterEditInput.ck) |
| GIM-35.07 | [handleRasterOperationFailure.ck](Raster-Batch-Processing-and-Automation/handleRasterOperationFailure.ck) |
| GIM-35.08 | [repeatRasterChannelAdjustment.ck](Raster-Batch-Processing-and-Automation/repeatRasterChannelAdjustment.ck) |

<a id="gim-36"></a>

## Raster Guides Grids and Alignment (GIM-36)

| Capability | Example |
| --- | --- |
| GIM-36.01 | [addRasterHorizontalGuide.ck](Raster-Guides-Grids-and-Alignment/addRasterHorizontalGuide.ck) |
| GIM-36.02 | [addRasterVerticalGuide.ck](Raster-Guides-Grids-and-Alignment/addRasterVerticalGuide.ck) |
| GIM-36.03 | [resolveRasterPercentageGuide.ck](Raster-Guides-Grids-and-Alignment/resolveRasterPercentageGuide.ck) |
| GIM-36.04 | [inspectRasterGuides.ck](Raster-Guides-Grids-and-Alignment/inspectRasterGuides.ck) |
| GIM-36.05 | [removeRasterGuide.ck](Raster-Guides-Grids-and-Alignment/removeRasterGuide.ck) |
| GIM-36.06 | [snapRasterCoordinatesToGrid.ck](Raster-Guides-Grids-and-Alignment/snapRasterCoordinatesToGrid.ck) |
| GIM-36.07 | [offsetRasterGridOrigin.ck](Raster-Guides-Grids-and-Alignment/offsetRasterGridOrigin.ck) |
| GIM-36.08 | [spaceRasterGridAxesIndependently.ck](Raster-Guides-Grids-and-Alignment/spaceRasterGridAxesIndependently.ck) |
| GIM-36.09 | [alignRasterObjectToRightEdge.ck](Raster-Guides-Grids-and-Alignment/alignRasterObjectToRightEdge.ck) |
| GIM-36.10 | [alignRasterObjectCenter.ck](Raster-Guides-Grids-and-Alignment/alignRasterObjectCenter.ck) |
| GIM-36.11 | [distributeRasterObjectsEvenly.ck](Raster-Guides-Grids-and-Alignment/distributeRasterObjectsEvenly.ck) |
| GIM-36.12 | [distributeRasterObjectsByParameter.ck](Raster-Guides-Grids-and-Alignment/distributeRasterObjectsByParameter.ck) |
| GIM-36.13 | [alignRasterLayersUsingBounds.ck](Raster-Guides-Grids-and-Alignment/alignRasterLayersUsingBounds.ck) |

<a id="glx-01"></a>

## Vector Document Management (GLX-01)

| Capability | Example |
| --- | --- |
| GLX-01.01 | [createVectorDocument.ck](Vector-Document-Management/createVectorDocument.ck) |
| GLX-01.02 | [duplicateVectorDocument.ck](Vector-Document-Management/duplicateVectorDocument.ck) |
| GLX-01.03 | [setInitialVectorDimensions.ck](Vector-Document-Management/setInitialVectorDimensions.ck) |
| GLX-01.04 | [resizeVectorCanvas.ck](Vector-Document-Management/resizeVectorCanvas.ck) |
| GLX-01.05 | [resizeVectorContent.ck](Vector-Document-Management/resizeVectorContent.ck) |
| GLX-01.06 | [setVectorFrameRate.ck](Vector-Document-Management/setVectorFrameRate.ck) |
| GLX-01.07 | [setVectorDuration.ck](Vector-Document-Management/setVectorDuration.ck) |
| GLX-01.08 | [readVectorMetadata.ck](Vector-Document-Management/readVectorMetadata.ck) |
| GLX-01.09 | [writeVectorMetadata.ck](Vector-Document-Management/writeVectorMetadata.ck) |

<a id="glx-02"></a>

## Vector Shape Primitives (GLX-02)

| Capability | Example |
| --- | --- |
| GLX-02.01 | [drawVectorRectangle.ck](Vector-Shape-Primitives/drawVectorRectangle.ck) |
| GLX-02.02 | [drawVectorRoundedRectangle.ck](Vector-Shape-Primitives/drawVectorRoundedRectangle.ck) |
| GLX-02.03 | [drawVectorCircle.ck](Vector-Shape-Primitives/drawVectorCircle.ck) |
| GLX-02.04 | [drawVectorEllipse.ck](Vector-Shape-Primitives/drawVectorEllipse.ck) |
| GLX-02.05 | [drawVectorRegularPolygon.ck](Vector-Shape-Primitives/drawVectorRegularPolygon.ck) |
| GLX-02.06 | [drawVectorStar.ck](Vector-Shape-Primitives/drawVectorStar.ck) |
| GLX-02.07 | [setVectorStarRadii.ck](Vector-Shape-Primitives/setVectorStarRadii.ck) |
| GLX-02.08 | [setVectorPolygonVertexCount.ck](Vector-Shape-Primitives/setVectorPolygonVertexCount.ck) |

<a id="glx-03"></a>

## Vector Path Geometry (GLX-03)

| Capability | Example |
| --- | --- |
| GLX-03.01 | [drawOpenVectorPath.ck](Vector-Path-Geometry/drawOpenVectorPath.ck) |
| GLX-03.02 | [drawClosedVectorPath.ck](Vector-Path-Geometry/drawClosedVectorPath.ck) |
| GLX-03.03 | [addVectorLineSegment.ck](Vector-Path-Geometry/addVectorLineSegment.ck) |
| GLX-03.04 | [addVectorBezierSegment.ck](Vector-Path-Geometry/addVectorBezierSegment.ck) |
| GLX-03.05 | [moveVectorPathNode.ck](Vector-Path-Geometry/moveVectorPathNode.ck) |
| GLX-03.06 | [setVectorPathTangent.ck](Vector-Path-Geometry/setVectorPathTangent.ck) |
| GLX-03.07 | [setVectorCornerNode.ck](Vector-Path-Geometry/setVectorCornerNode.ck) |
| GLX-03.08 | [setVectorSmoothNode.ck](Vector-Path-Geometry/setVectorSmoothNode.ck) |
| GLX-03.09 | [setVectorSymmetricNode.ck](Vector-Path-Geometry/setVectorSymmetricNode.ck) |
| GLX-03.10 | [removeVectorPathTangent.ck](Vector-Path-Geometry/removeVectorPathTangent.ck) |

<a id="glx-04"></a>

## Vector Path Editing (GLX-04)

| Capability | Example |
| --- | --- |
| GLX-04.01 | [insertVectorPathNode.ck](Vector-Path-Editing/insertVectorPathNode.ck) |
| GLX-04.02 | [removeVectorPathNode.ck](Vector-Path-Editing/removeVectorPathNode.ck) |
| GLX-04.03 | [splitVectorBezierSegment.ck](Vector-Path-Editing/splitVectorBezierSegment.ck) |
| GLX-04.04 | [reverseVectorPathDirection.ck](Vector-Path-Editing/reverseVectorPathDirection.ck) |
| GLX-04.05 | [convertVectorPrimitiveToPath.ck](Vector-Path-Editing/convertVectorPrimitiveToPath.ck) |

<a id="glx-05"></a>

## Vector Object Groups (GLX-05)

| Capability | Example |
| --- | --- |
| GLX-05.01 | [createVectorGroup.ck](Vector-Object-Groups/createVectorGroup.ck) |
| GLX-05.02 | [deleteVectorGroup.ck](Vector-Object-Groups/deleteVectorGroup.ck) |
| GLX-05.03 | [groupSelectedVectorShapes.ck](Vector-Object-Groups/groupSelectedVectorShapes.ck) |
| GLX-05.04 | [ungroupVectorShapes.ck](Vector-Object-Groups/ungroupVectorShapes.ck) |
| GLX-05.05 | [nestVectorGroups.ck](Vector-Object-Groups/nestVectorGroups.ck) |
| GLX-05.06 | [duplicateVectorGroup.ck](Vector-Object-Groups/duplicateVectorGroup.ck) |
| GLX-05.07 | [transferVectorObjectToGroup.ck](Vector-Object-Groups/transferVectorObjectToGroup.ck) |
| GLX-05.08 | [reorderVectorGroupObjects.ck](Vector-Object-Groups/reorderVectorGroupObjects.ck) |
| GLX-05.09 | [renameVectorGroup.ck](Vector-Object-Groups/renameVectorGroup.ck) |

<a id="glx-06"></a>

## Vector Layers and Hierarchy (GLX-06)

| Capability | Example |
| --- | --- |
| GLX-06.01 | [createVectorLayer.ck](Vector-Layers-and-Hierarchy/createVectorLayer.ck) |
| GLX-06.02 | [deleteVectorLayer.ck](Vector-Layers-and-Hierarchy/deleteVectorLayer.ck) |
| GLX-06.03 | [nestVectorLayers.ck](Vector-Layers-and-Hierarchy/nestVectorLayers.ck) |
| GLX-06.04 | [reorderVectorLayers.ck](Vector-Layers-and-Hierarchy/reorderVectorLayers.ck) |
| GLX-06.05 | [hideVectorLayer.ck](Vector-Layers-and-Hierarchy/hideVectorLayer.ck) |
| GLX-06.06 | [lockVectorLayer.ck](Vector-Layers-and-Hierarchy/lockVectorLayer.ck) |
| GLX-06.07 | [timeVectorLayerVisibility.ck](Vector-Layers-and-Hierarchy/timeVectorLayerVisibility.ck) |
| GLX-06.08 | [convertVectorGroupToLayer.ck](Vector-Layers-and-Hierarchy/convertVectorGroupToLayer.ck) |
| GLX-06.09 | [convertVectorLayerToGroup.ck](Vector-Layers-and-Hierarchy/convertVectorLayerToGroup.ck) |
| GLX-06.10 | [reparentVectorLayer.ck](Vector-Layers-and-Hierarchy/reparentVectorLayer.ck) |

<a id="glx-07"></a>

## Vector Geometric Transforms (GLX-07)

| Capability | Example |
| --- | --- |
| GLX-07.01 | [translateVectorShape.ck](Vector-Geometric-Transforms/translateVectorShape.ck) |
| GLX-07.02 | [rotateVectorShape.ck](Vector-Geometric-Transforms/rotateVectorShape.ck) |
| GLX-07.03 | [scaleVectorAxes.ck](Vector-Geometric-Transforms/scaleVectorAxes.ck) |
| GLX-07.04 | [reflectVectorShape.ck](Vector-Geometric-Transforms/reflectVectorShape.ck) |
| GLX-07.05 | [anchorVectorRotation.ck](Vector-Geometric-Transforms/anchorVectorRotation.ck) |
| GLX-07.06 | [inheritVectorGroupTransform.ck](Vector-Geometric-Transforms/inheritVectorGroupTransform.ck) |
| GLX-07.07 | [composeVectorTransforms.ck](Vector-Geometric-Transforms/composeVectorTransforms.ck) |

<a id="glx-08"></a>

## Vector Fill Styles (GLX-08)

| Capability | Example |
| --- | --- |
| GLX-08.01 | [setVectorSolidFill.ck](Vector-Fill-Styles/setVectorSolidFill.ck) |
| GLX-08.02 | [setVectorFillOpacity.ck](Vector-Fill-Styles/setVectorFillOpacity.ck) |
| GLX-08.03 | [toggleVectorFill.ck](Vector-Fill-Styles/toggleVectorFill.ck) |
| GLX-08.04 | [fillVectorWithNonzeroRule.ck](Vector-Fill-Styles/fillVectorWithNonzeroRule.ck) |
| GLX-08.05 | [fillVectorWithEvenOddRule.ck](Vector-Fill-Styles/fillVectorWithEvenOddRule.ck) |
| GLX-08.06 | [animateVectorFillColor.ck](Vector-Fill-Styles/animateVectorFillColor.ck) |
| GLX-08.07 | [animateVectorFillOpacity.ck](Vector-Fill-Styles/animateVectorFillOpacity.ck) |

<a id="glx-09"></a>

## Vector Stroke Styles (GLX-09)

| Capability | Example |
| --- | --- |
| GLX-09.01 | [setVectorStrokeColor.ck](Vector-Stroke-Styles/setVectorStrokeColor.ck) |
| GLX-09.02 | [setVectorStrokeOpacity.ck](Vector-Stroke-Styles/setVectorStrokeOpacity.ck) |
| GLX-09.03 | [setVectorStrokeWidth.ck](Vector-Stroke-Styles/setVectorStrokeWidth.ck) |
| GLX-09.04 | [toggleVectorStroke.ck](Vector-Stroke-Styles/toggleVectorStroke.ck) |
| GLX-09.05 | [setVectorStrokeCaps.ck](Vector-Stroke-Styles/setVectorStrokeCaps.ck) |
| GLX-09.06 | [setVectorStrokeJoins.ck](Vector-Stroke-Styles/setVectorStrokeJoins.ck) |
| GLX-09.07 | [setVectorMiterLimit.ck](Vector-Stroke-Styles/setVectorMiterLimit.ck) |
| GLX-09.08 | [animateVectorStrokeWidth.ck](Vector-Stroke-Styles/animateVectorStrokeWidth.ck) |
| GLX-09.09 | [animateVectorStrokePaint.ck](Vector-Stroke-Styles/animateVectorStrokePaint.ck) |

<a id="glx-10"></a>

## Vector Gradients (GLX-10)

| Capability | Example |
| --- | --- |
| GLX-10.01 | [fillVectorWithLinearGradient.ck](Vector-Gradients/fillVectorWithLinearGradient.ck) |
| GLX-10.02 | [fillVectorWithRadialGradient.ck](Vector-Gradients/fillVectorWithRadialGradient.ck) |
| GLX-10.03 | [moveVectorGradientEndpoints.ck](Vector-Gradients/moveVectorGradientEndpoints.ck) |
| GLX-10.04 | [moveVectorRadialGradientFocus.ck](Vector-Gradients/moveVectorRadialGradientFocus.ck) |
| GLX-10.05 | [insertVectorGradientStop.ck](Vector-Gradients/insertVectorGradientStop.ck) |
| GLX-10.06 | [removeVectorGradientStop.ck](Vector-Gradients/removeVectorGradientStop.ck) |
| GLX-10.07 | [moveVectorGradientStop.ck](Vector-Gradients/moveVectorGradientStop.ck) |
| GLX-10.08 | [recolorVectorGradientStop.ck](Vector-Gradients/recolorVectorGradientStop.ck) |
| GLX-10.09 | [sampleVectorGradientColorInterpolation.ck](Vector-Gradients/sampleVectorGradientColorInterpolation.ck) |
| GLX-10.10 | [assignVectorFillAndStrokeGradients.ck](Vector-Gradients/assignVectorFillAndStrokeGradients.ck) |
| GLX-10.11 | [animateVectorGradientParameter.ck](Vector-Gradients/animateVectorGradientParameter.ck) |

<a id="glx-11"></a>

## Vector Clipping and Masks (GLX-11)

| Capability | Example |
| --- | --- |
| GLX-11.01 | [clipVectorWithPathMask.ck](Vector-Clipping-and-Masks/clipVectorWithPathMask.ck) |
| GLX-11.02 | [maskVectorWithAlpha.ck](Vector-Clipping-and-Masks/maskVectorWithAlpha.ck) |
| GLX-11.03 | [maskVectorWithLuminance.ck](Vector-Clipping-and-Masks/maskVectorWithLuminance.ck) |
| GLX-11.04 | [invertVectorPathMask.ck](Vector-Clipping-and-Masks/invertVectorPathMask.ck) |
| GLX-11.05 | [animateVectorMaskGeometry.ck](Vector-Clipping-and-Masks/animateVectorMaskGeometry.ck) |
| GLX-11.06 | [animateVectorMaskOpacity.ck](Vector-Clipping-and-Masks/animateVectorMaskOpacity.ck) |

<a id="glx-12"></a>

## Vector Path Modifiers (GLX-12)

| Capability | Example |
| --- | --- |
| GLX-12.01 | [setVectorTrimStart.ck](Vector-Path-Modifiers/setVectorTrimStart.ck) |
| GLX-12.02 | [setVectorTrimEnd.ck](Vector-Path-Modifiers/setVectorTrimEnd.ck) |
| GLX-12.03 | [offsetVectorTrimWindow.ck](Vector-Path-Modifiers/offsetVectorTrimWindow.ck) |
| GLX-12.04 | [inflateVectorPath.ck](Vector-Path-Modifiers/inflateVectorPath.ck) |
| GLX-12.05 | [offsetVectorContour.ck](Vector-Path-Modifiers/offsetVectorContour.ck) |
| GLX-12.06 | [zigzagVectorPath.ck](Vector-Path-Modifiers/zigzagVectorPath.ck) |
| GLX-12.07 | [chainVectorPathModifiers.ck](Vector-Path-Modifiers/chainVectorPathModifiers.ck) |
| GLX-12.08 | [animateVectorTrimEnd.ck](Vector-Path-Modifiers/animateVectorTrimEnd.ck) |

<a id="glx-13"></a>

## Vector Repeaters (GLX-13)

| Capability | Example |
| --- | --- |
| GLX-13.01 | [setVectorRepeaterCount.ck](Vector-Repeaters/setVectorRepeaterCount.ck) |
| GLX-13.02 | [translateVectorCopies.ck](Vector-Repeaters/translateVectorCopies.ck) |
| GLX-13.03 | [rotateVectorCopies.ck](Vector-Repeaters/rotateVectorCopies.ck) |
| GLX-13.04 | [scaleVectorCopies.ck](Vector-Repeaters/scaleVectorCopies.ck) |
| GLX-13.05 | [anchorVectorRepeater.ck](Vector-Repeaters/anchorVectorRepeater.ck) |
| GLX-13.06 | [animateVectorRepeaterTranslation.ck](Vector-Repeaters/animateVectorRepeaterTranslation.ck) |

<a id="glx-14"></a>

## Vector Animation Keyframes (GLX-14)

| Capability | Example |
| --- | --- |
| GLX-14.01 | [insertVectorKeyframe.ck](Vector-Animation-Keyframes/insertVectorKeyframe.ck) |
| GLX-14.02 | [deleteVectorKeyframe.ck](Vector-Animation-Keyframes/deleteVectorKeyframe.ck) |
| GLX-14.03 | [duplicateVectorKeyframe.ck](Vector-Animation-Keyframes/duplicateVectorKeyframe.ck) |
| GLX-14.04 | [moveVectorKeyframeInTime.ck](Vector-Animation-Keyframes/moveVectorKeyframeInTime.ck) |
| GLX-14.05 | [editVectorKeyframeValue.ck](Vector-Animation-Keyframes/editVectorKeyframeValue.ck) |
| GLX-14.06 | [animateVectorScalarProperty.ck](Vector-Animation-Keyframes/animateVectorScalarProperty.ck) |
| GLX-14.07 | [animateVectorPositionAxes.ck](Vector-Animation-Keyframes/animateVectorPositionAxes.ck) |
| GLX-14.08 | [animateVectorRgbChannels.ck](Vector-Animation-Keyframes/animateVectorRgbChannels.ck) |
| GLX-14.09 | [animateVectorPathGeometry.ck](Vector-Animation-Keyframes/animateVectorPathGeometry.ck) |
| GLX-14.10 | [sampleVectorAtChosenTime.ck](Vector-Animation-Keyframes/sampleVectorAtChosenTime.ck) |

<a id="glx-15"></a>

## Vector Keyframe Interpolation and Easing (GLX-15)

| Capability | Example |
| --- | --- |
| GLX-15.01 | [sampleVectorLinearInterpolation.ck](Vector-Keyframe-Interpolation-and-Easing/sampleVectorLinearInterpolation.ck) |
| GLX-15.02 | [holdVectorKeyframeValue.ck](Vector-Keyframe-Interpolation-and-Easing/holdVectorKeyframeValue.ck) |
| GLX-15.03 | [easeInVectorKeyframes.ck](Vector-Keyframe-Interpolation-and-Easing/easeInVectorKeyframes.ck) |
| GLX-15.04 | [easeOutVectorKeyframes.ck](Vector-Keyframe-Interpolation-and-Easing/easeOutVectorKeyframes.ck) |
| GLX-15.05 | [smoothVectorKeyframes.ck](Vector-Keyframe-Interpolation-and-Easing/smoothVectorKeyframes.ck) |
| GLX-15.06 | [setVectorBezierEasing.ck](Vector-Keyframe-Interpolation-and-Easing/setVectorBezierEasing.ck) |
| GLX-15.07 | [setVectorIncomingTransition.ck](Vector-Keyframe-Interpolation-and-Easing/setVectorIncomingTransition.ck) |
| GLX-15.08 | [setVectorOutgoingTransition.ck](Vector-Keyframe-Interpolation-and-Easing/setVectorOutgoingTransition.ck) |

<a id="glx-16"></a>

## Vector Shape Morphing (GLX-16)

| Capability | Example |
| --- | --- |
| GLX-16.01 | [morphCompatibleVectorPaths.ck](Vector-Shape-Morphing/morphCompatibleVectorPaths.ck) |
| GLX-16.02 | [interpolateVectorPathNodes.ck](Vector-Shape-Morphing/interpolateVectorPathNodes.ck) |
| GLX-16.03 | [interpolateVectorPathTangents.ck](Vector-Shape-Morphing/interpolateVectorPathTangents.ck) |
| GLX-16.04 | [checkVectorMorphTopology.ck](Vector-Shape-Morphing/checkVectorMorphTopology.ck) |

<a id="glx-17"></a>

## Vector Motion Trajectories (GLX-17)

| Capability | Example |
| --- | --- |
| GLX-17.01 | [assignVectorMotionTrajectory.ck](Vector-Motion-Trajectories/assignVectorMotionTrajectory.ck) |
| GLX-17.02 | [driveVectorMotionProgress.ck](Vector-Motion-Trajectories/driveVectorMotionProgress.ck) |
| GLX-17.03 | [sampleVectorPositionOnTrajectory.ck](Vector-Motion-Trajectories/sampleVectorPositionOnTrajectory.ck) |

<a id="glx-18"></a>

## Vector Compositions and Instances (GLX-18)

| Capability | Example |
| --- | --- |
| GLX-18.01 | [createVectorComposition.ck](Vector-Compositions-and-Instances/createVectorComposition.ck) |
| GLX-18.02 | [precomposeVectorLayers.ck](Vector-Compositions-and-Instances/precomposeVectorLayers.ck) |
| GLX-18.03 | [nestVectorCompositions.ck](Vector-Compositions-and-Instances/nestVectorCompositions.ck) |
| GLX-18.04 | [instantiateVectorComposition.ck](Vector-Compositions-and-Instances/instantiateVectorComposition.ck) |
| GLX-18.05 | [duplicateVectorCompositionInstance.ck](Vector-Compositions-and-Instances/duplicateVectorCompositionInstance.ck) |
| GLX-18.06 | [propagateVectorCompositionEdit.ck](Vector-Compositions-and-Instances/propagateVectorCompositionEdit.ck) |
| GLX-18.07 | [transformVectorInstancesIndependently.ck](Vector-Compositions-and-Instances/transformVectorInstancesIndependently.ck) |

<a id="glx-19"></a>

## Vector Animation Timing (GLX-19)

| Capability | Example |
| --- | --- |
| GLX-19.01 | [offsetVectorInstanceTime.ck](Vector-Animation-Timing/offsetVectorInstanceTime.ck) |
| GLX-19.02 | [speedUpVectorCompositionInstance.ck](Vector-Animation-Timing/speedUpVectorCompositionInstance.ck) |
| GLX-19.03 | [limitVectorInstanceDuration.ck](Vector-Animation-Timing/limitVectorInstanceDuration.ck) |
| GLX-19.04 | [setVectorLayerStartTime.ck](Vector-Animation-Timing/setVectorLayerStartTime.ck) |
| GLX-19.05 | [setVectorLayerEndTime.ck](Vector-Animation-Timing/setVectorLayerEndTime.ck) |
| GLX-19.06 | [staggerVectorCompositionInstances.ck](Vector-Animation-Timing/staggerVectorCompositionInstances.ck) |

<a id="glx-20"></a>

## Vector Text and Typography (GLX-20)

| Capability | Example |
| --- | --- |
| GLX-20.01 | [createVectorTextObject.ck](Vector-Text-and-Typography/createVectorTextObject.ck) |
| GLX-20.02 | [editVectorTextContent.ck](Vector-Text-and-Typography/editVectorTextContent.ck) |
| GLX-20.03 | [chooseVectorTextFont.ck](Vector-Text-and-Typography/chooseVectorTextFont.ck) |
| GLX-20.04 | [sizeVectorText.ck](Vector-Text-and-Typography/sizeVectorText.ck) |
| GLX-20.05 | [styleVectorText.ck](Vector-Text-and-Typography/styleVectorText.ck) |
| GLX-20.06 | [transformVectorText.ck](Vector-Text-and-Typography/transformVectorText.ck) |
| GLX-20.07 | [convertVectorTextToPath.ck](Vector-Text-and-Typography/convertVectorTextToPath.ck) |

<a id="glx-21"></a>

## Vector Embedded Raster Images (GLX-21)

| Capability | Example |
| --- | --- |
| GLX-21.01 | [importPngIntoVectorCanvas.ck](Vector-Embedded-Raster-Images/importPngIntoVectorCanvas.ck) |
| GLX-21.02 | [linkVectorPngSource.ck](Vector-Embedded-Raster-Images/linkVectorPngSource.ck) |
| GLX-21.03 | [embedPixelsInVectorDocument.ck](Vector-Embedded-Raster-Images/embedPixelsInVectorDocument.ck) |
| GLX-21.04 | [replaceVectorEmbeddedImage.ck](Vector-Embedded-Raster-Images/replaceVectorEmbeddedImage.ck) |
| GLX-21.05 | [transformVectorRasterObject.ck](Vector-Embedded-Raster-Images/transformVectorRasterObject.ck) |

<a id="glx-22"></a>

## Raster to Vector Tracing (GLX-22)

| Capability | Example |
| --- | --- |
| GLX-22.01 | [traceVectorClosestPaletteColor.ck](Raster-to-Vector-Tracing/traceVectorClosestPaletteColor.ck) |
| GLX-22.02 | [traceVectorExactColors.ck](Raster-to-Vector-Tracing/traceVectorExactColors.ck) |
| GLX-22.03 | [traceVectorTransparency.ck](Raster-to-Vector-Tracing/traceVectorTransparency.ck) |
| GLX-22.04 | [vectorizeIndividualPixels.ck](Raster-to-Vector-Tracing/vectorizeIndividualPixels.ck) |
| GLX-22.05 | [detectVectorTracePalette.ck](Raster-to-Vector-Tracing/detectVectorTracePalette.ck) |
| GLX-22.06 | [countVectorTraceColors.ck](Raster-to-Vector-Tracing/countVectorTraceColors.ck) |
| GLX-22.07 | [editVectorTracePalette.ck](Raster-to-Vector-Tracing/editVectorTracePalette.ck) |
| GLX-22.08 | [sortVectorTraceColors.ck](Raster-to-Vector-Tracing/sortVectorTraceColors.ck) |
| GLX-22.09 | [setVectorTraceColorTolerance.ck](Raster-to-Vector-Tracing/setVectorTraceColorTolerance.ck) |
| GLX-22.10 | [expandVectorTraceContour.ck](Raster-to-Vector-Tracing/expandVectorTraceContour.ck) |
| GLX-22.11 | [colorVectorAlphaTrace.ck](Raster-to-Vector-Tracing/colorVectorAlphaTrace.ck) |
| GLX-22.12 | [invertVectorTraceAlpha.ck](Raster-to-Vector-Tracing/invertVectorTraceAlpha.ck) |
| GLX-22.13 | [thresholdVectorTraceAlpha.ck](Raster-to-Vector-Tracing/thresholdVectorTraceAlpha.ck) |
| GLX-22.14 | [smoothVectorTraceCorners.ck](Raster-to-Vector-Tracing/smoothVectorTraceCorners.ck) |
| GLX-22.15 | [filterSmallVectorTraceAreas.ck](Raster-to-Vector-Tracing/filterSmallVectorTraceAreas.ck) |

<a id="glx-23"></a>

## Vector Shared Resources and Palettes (GLX-23)

| Capability | Example |
| --- | --- |
| GLX-23.01 | [registerVectorSharedColor.ck](Vector-Shared-Resources-and-Palettes/registerVectorSharedColor.ck) |
| GLX-23.02 | [linkVectorObjectsToColor.ck](Vector-Shared-Resources-and-Palettes/linkVectorObjectsToColor.ck) |
| GLX-23.03 | [unlinkVectorObjectColor.ck](Vector-Shared-Resources-and-Palettes/unlinkVectorObjectColor.ck) |
| GLX-23.04 | [updateVectorSharedColor.ck](Vector-Shared-Resources-and-Palettes/updateVectorSharedColor.ck) |
| GLX-23.05 | [collectVectorDocumentPalette.ck](Vector-Shared-Resources-and-Palettes/collectVectorDocumentPalette.ck) |
| GLX-23.06 | [importVectorColorPalette.ck](Vector-Shared-Resources-and-Palettes/importVectorColorPalette.ck) |
| GLX-23.07 | [exportVectorColorPalette.ck](Vector-Shared-Resources-and-Palettes/exportVectorColorPalette.ck) |
| GLX-23.08 | [shareVectorGradient.ck](Vector-Shared-Resources-and-Palettes/shareVectorGradient.ck) |
| GLX-23.09 | [replaceVectorSharedFont.ck](Vector-Shared-Resources-and-Palettes/replaceVectorSharedFont.ck) |
| GLX-23.10 | [shareVectorImageResource.ck](Vector-Shared-Resources-and-Palettes/shareVectorImageResource.ck) |
| GLX-23.11 | [shareVectorCompositionResource.ck](Vector-Shared-Resources-and-Palettes/shareVectorCompositionResource.ck) |
| GLX-23.12 | [importLocalVectorEmoji.ck](Vector-Shared-Resources-and-Palettes/importLocalVectorEmoji.ck) |

<a id="glx-24"></a>

## Vector Alignment and Distribution (GLX-24)

| Capability | Example |
| --- | --- |
| GLX-24.01 | [alignVectorObjectsToCanvas.ck](Vector-Alignment-and-Distribution/alignVectorObjectsToCanvas.ck) |
| GLX-24.02 | [alignVectorObjectsToSelectionBounds.ck](Vector-Alignment-and-Distribution/alignVectorObjectsToSelectionBounds.ck) |
| GLX-24.03 | [alignVectorHorizontalEdges.ck](Vector-Alignment-and-Distribution/alignVectorHorizontalEdges.ck) |
| GLX-24.04 | [alignVectorVerticalEdges.ck](Vector-Alignment-and-Distribution/alignVectorVerticalEdges.ck) |
| GLX-24.05 | [distributeVectorObjectsHorizontally.ck](Vector-Alignment-and-Distribution/distributeVectorObjectsHorizontally.ck) |
| GLX-24.06 | [distributeVectorObjectsVertically.ck](Vector-Alignment-and-Distribution/distributeVectorObjectsVertically.ck) |
| GLX-24.07 | [shiftVectorSelectionTogether.ck](Vector-Alignment-and-Distribution/shiftVectorSelectionTogether.ck) |

<a id="glx-25"></a>

## Vector Rendering (GLX-25)

| Capability | Example |
| --- | --- |
| GLX-25.01 | [renderVectorStillFrame.ck](Vector-Rendering/renderVectorStillFrame.ck) |
| GLX-25.02 | [renderVectorAtChosenTime.ck](Vector-Rendering/renderVectorAtChosenTime.ck) |
| GLX-25.03 | [renderVectorAnimationFrames.ck](Vector-Rendering/renderVectorAnimationFrames.ck) |
| GLX-25.04 | [renderVectorAtOutputResolution.ck](Vector-Rendering/renderVectorAtOutputResolution.ck) |
| GLX-25.05 | [renderSelectedVectorObjects.ck](Vector-Rendering/renderSelectedVectorObjects.ck) |

<a id="glx-26"></a>

## Vector Animation and File Export (GLX-26)

| Capability | Example |
| --- | --- |
| GLX-26.01 | [exportEditableVector.ck](Vector-Animation-and-File-Export/exportEditableVector.ck) |
| GLX-26.02 | [exportSmilAnimation.ck](Vector-Animation-and-File-Export/exportSmilAnimation.ck) |
| GLX-26.03 | [exportLottieAnimation.ck](Vector-Animation-and-File-Export/exportLottieAnimation.ck) |
| GLX-26.04 | [exportTgsAnimation.ck](Vector-Animation-and-File-Export/exportTgsAnimation.ck) |
| GLX-26.06 | [exportAndroidVector.ck](Vector-Animation-and-File-Export/exportAndroidVector.ck) |
| GLX-26.07 | [exportAndroidAnimation.ck](Vector-Animation-and-File-Export/exportAndroidAnimation.ck) |
| GLX-26.10 | [exportVectorGif.ck](Vector-Animation-and-File-Export/exportVectorGif.ck) |
| GLX-26.11 | [exportVectorWebp.ck](Vector-Animation-and-File-Export/exportVectorWebp.ck) |
| GLX-26.12 | [renderVectorFrame.ck](Vector-Animation-and-File-Export/renderVectorFrame.ck) |
| GLX-26.13 | [renderVectorSequence.ck](Vector-Animation-and-File-Export/renderVectorSequence.ck) |
| GLX-26.14 | [renderVectorSpritesheet.ck](Vector-Animation-and-File-Export/renderVectorSpritesheet.ck) |
| GLX-26.15 | [exportVectorMovie.ck](Vector-Animation-and-File-Export/exportVectorMovie.ck) |

<a id="glx-27"></a>

## Vector Format Compatibility (GLX-27)

| Capability | Example |
| --- | --- |
| GLX-27.01 | [checkVectorExportCompatibility.ck](Vector-Format-Compatibility/checkVectorExportCompatibility.ck) |
| GLX-27.02 | [checkVectorFormatRestrictions.ck](Vector-Format-Compatibility/checkVectorFormatRestrictions.ck) |
| GLX-27.03 | [reportVectorExportDiagnostic.ck](Vector-Format-Compatibility/reportVectorExportDiagnostic.ck) |

<a id="glx-29"></a>

## Vector Procedural and Batch Processing (GLX-29)

| Capability | Example |
| --- | --- |
| GLX-29.01 | [generateVectorShapesProgrammatically.ck](Vector-Procedural-and-Batch-Processing/generateVectorShapesProgrammatically.ck) |
| GLX-29.02 | [processVectorDocumentsInBatch.ck](Vector-Procedural-and-Batch-Processing/processVectorDocumentsInBatch.ck) |
| GLX-29.03 | [useVectorPixelsInRasterPipeline.ck](Vector-Procedural-and-Batch-Processing/useVectorPixelsInRasterPipeline.ck) |

<a id="kdn-01"></a>

## Video Project Management (KDN-01)

| Capability | Example |
| --- | --- |
| KDN-01.01 | [createVideoProject.ck](Video-Project-Management/createVideoProject.ck) |
| KDN-01.04 | [duplicateVideoProject.ck](Video-Project-Management/duplicateVideoProject.ck) |

<a id="kdn-02"></a>

## Video Profile Configuration (KDN-02)

| Capability | Example |
| --- | --- |
| KDN-02.01 | [setVideoProfileResolution.ck](Video-Profile-Configuration/setVideoProfileResolution.ck) |
| KDN-02.02 | [setVideoPixelAspectRatio.ck](Video-Profile-Configuration/setVideoPixelAspectRatio.ck) |
| KDN-02.03 | [useRationalVideoFrameRate.ck](Video-Profile-Configuration/useRationalVideoFrameRate.ck) |
| KDN-02.04 | [inspectVideoFieldOrder.ck](Video-Profile-Configuration/inspectVideoFieldOrder.ck) |

<a id="kdn-03"></a>

## Video Timeline Media Assets (KDN-03)

| Capability | Example |
| --- | --- |
| KDN-03.01 | [importVideoTimelineClip.ck](Video-Timeline-Media-Assets/importVideoTimelineClip.ck) |
| KDN-03.02 | [addVideoTimelineAudioAsset.ck](Video-Timeline-Media-Assets/addVideoTimelineAudioAsset.ck) |
| KDN-03.03 | [addVideoTimelineStill.ck](Video-Timeline-Media-Assets/addVideoTimelineStill.ck) |
| KDN-03.04 | [sampleVectorAnimationForVideo.ck](Video-Timeline-Media-Assets/sampleVectorAnimationForVideo.ck) |
| KDN-03.05 | [addVideoTimelineImageSequence.ck](Video-Timeline-Media-Assets/addVideoTimelineImageSequence.ck) |
| KDN-03.06 | [generateVideoTimelineGraphic.ck](Video-Timeline-Media-Assets/generateVideoTimelineGraphic.ck) |

<a id="kdn-04"></a>

## Video Source Organization and Metadata (KDN-04)

| Capability | Example |
| --- | --- |
| KDN-04.01 | [organizeVideoTimelineSources.ck](Video-Source-Organization-and-Metadata/organizeVideoTimelineSources.ck) |
| KDN-04.02 | [useStableVideoSourceIds.ck](Video-Source-Organization-and-Metadata/useStableVideoSourceIds.ck) |
| KDN-04.05 | [readVideoContainerTag.ck](Video-Source-Organization-and-Metadata/readVideoContainerTag.ck) |

<a id="kdn-05"></a>

## Video Source Reuse and Compounds (KDN-05)

| Capability | Example |
| --- | --- |
| KDN-05.01 | [reuseVideoTimelineSource.ck](Video-Source-Reuse-and-Compounds/reuseVideoTimelineSource.ck) |
| KDN-05.02 | [saveVideoIntervalAsCompound.ck](Video-Source-Reuse-and-Compounds/saveVideoIntervalAsCompound.ck) |

<a id="kdn-06"></a>

## Video Proxy Workflows (KDN-06)

| Capability | Example |
| --- | --- |
| KDN-06.01 | [generateVideoTimelineProxy.ck](Video-Proxy-Workflows/generateVideoTimelineProxy.ck) |
| KDN-06.02 | [useVideoTimelineProxy.ck](Video-Proxy-Workflows/useVideoTimelineProxy.ck) |

<a id="kdn-07"></a>

## Video Timeline Assembly and Duration (KDN-07)

| Capability | Example |
| --- | --- |
| KDN-07.01 | [assembleVideoTimeline.ck](Video-Timeline-Assembly-and-Duration/assembleVideoTimeline.ck) |
| KDN-07.02 | [measureVideoTimelineDuration.ck](Video-Timeline-Assembly-and-Duration/measureVideoTimelineDuration.ck) |
| KDN-07.03 | [placeVideoTimelineInterval.ck](Video-Timeline-Assembly-and-Duration/placeVideoTimelineInterval.ck) |
| KDN-07.04 | [convertVideoFramesToTime.ck](Video-Timeline-Assembly-and-Duration/convertVideoFramesToTime.ck) |

<a id="kdn-08"></a>

## Video Timeline Visual Tracks (KDN-08)

| Capability | Example |
| --- | --- |
| KDN-08.01 | [addVideoTimelineTrack.ck](Video-Timeline-Visual-Tracks/addVideoTimelineTrack.ck) |
| KDN-08.02 | [reorderVideoTimelineTracks.ck](Video-Timeline-Visual-Tracks/reorderVideoTimelineTracks.ck) |
| KDN-08.03 | [hideVideoTimelineTrack.ck](Video-Timeline-Visual-Tracks/hideVideoTimelineTrack.ck) |
| KDN-08.04 | [compositeVideoTimelineTracks.ck](Video-Timeline-Visual-Tracks/compositeVideoTimelineTracks.ck) |

<a id="kdn-09"></a>

## Video Timeline Audio Tracks (KDN-09)

| Capability | Example |
| --- | --- |
| KDN-09.01 | [createVideoTimelineAudioTrack.ck](Video-Timeline-Audio-Tracks/createVideoTimelineAudioTrack.ck) |
| KDN-09.02 | [reorderVideoTimelineAudioTracks.ck](Video-Timeline-Audio-Tracks/reorderVideoTimelineAudioTracks.ck) |
| KDN-09.03 | [muteVideoTimelineAudioTrack.ck](Video-Timeline-Audio-Tracks/muteVideoTimelineAudioTrack.ck) |
| KDN-09.04 | [soloVideoTimelineAudioTrack.ck](Video-Timeline-Audio-Tracks/soloVideoTimelineAudioTrack.ck) |
| KDN-09.05 | [mixVideoTimelineAudioTracks.ck](Video-Timeline-Audio-Tracks/mixVideoTimelineAudioTracks.ck) |

<a id="kdn-10"></a>

## Video Timeline Region Placement (KDN-10)

| Capability | Example |
| --- | --- |
| KDN-10.01 | [positionVideoTimelineRegion.ck](Video-Timeline-Region-Placement/positionVideoTimelineRegion.ck) |
| KDN-10.02 | [measureVideoTimelineRegion.ck](Video-Timeline-Region-Placement/measureVideoTimelineRegion.ck) |
| KDN-10.03 | [offsetVideoTimelineRegionSource.ck](Video-Timeline-Region-Placement/offsetVideoTimelineRegionSource.ck) |
| KDN-10.04 | [setVideoTimelineRegionOpacity.ck](Video-Timeline-Region-Placement/setVideoTimelineRegionOpacity.ck) |

<a id="kdn-11"></a>

## Independent Video Timelines (KDN-11)

| Capability | Example |
| --- | --- |
| KDN-11.01 | [keepVideoTimelinesIndependent.ck](Independent-Video-Timelines/keepVideoTimelinesIndependent.ck) |

<a id="kdn-12"></a>

## Nested Video Timelines (KDN-12)

| Capability | Example |
| --- | --- |
| KDN-12.01 | [nestVideoTimeline.ck](Nested-Video-Timelines/nestVideoTimeline.ck) |

<a id="kdn-13"></a>

## Linked Video and Audio Editing (KDN-13)

| Capability | Example |
| --- | --- |
| KDN-13.01 | [moveLinkedVideoAndAudio.ck](Linked-Video-and-Audio-Editing/moveLinkedVideoAndAudio.ck) |

<a id="kdn-14"></a>

## Video Timeline Markers (KDN-14)

| Capability | Example |
| --- | --- |
| KDN-14.01 | [markVideoTimelinePoint.ck](Video-Timeline-Markers/markVideoTimelinePoint.ck) |
| KDN-14.02 | [markVideoTimelineRange.ck](Video-Timeline-Markers/markVideoTimelineRange.ck) |
| KDN-14.03 | [categorizeVideoTimelineMarker.ck](Video-Timeline-Markers/categorizeVideoTimelineMarker.ck) |

<a id="kdn-15"></a>

## Video Timeline Region Editing (KDN-15)

| Capability | Example |
| --- | --- |
| KDN-15.01 | [cutVideoTimelineRegion.ck](Video-Timeline-Region-Editing/cutVideoTimelineRegion.ck) |
| KDN-15.02 | [copyVideoTimelineRegion.ck](Video-Timeline-Region-Editing/copyVideoTimelineRegion.ck) |
| KDN-15.03 | [pasteVideoTimelineRegion.ck](Video-Timeline-Region-Editing/pasteVideoTimelineRegion.ck) |
| KDN-15.04 | [removeVideoTimelineRegion.ck](Video-Timeline-Region-Editing/removeVideoTimelineRegion.ck) |
| KDN-15.05 | [duplicateVideoTimelineRegion.ck](Video-Timeline-Region-Editing/duplicateVideoTimelineRegion.ck) |

<a id="kdn-16"></a>

## Video Trim Points (KDN-16)

| Capability | Example |
| --- | --- |
| KDN-16.01 | [changeVideoSourceInPoint.ck](Video-Trim-Points/changeVideoSourceInPoint.ck) |
| KDN-16.02 | [changeVideoSourceOutPoint.ck](Video-Trim-Points/changeVideoSourceOutPoint.ck) |

<a id="kdn-17"></a>

## Video Ripple Editing (KDN-17)

| Capability | Example |
| --- | --- |
| KDN-17.01 | [rippleDeleteVideoFrames.ck](Video-Ripple-Editing/rippleDeleteVideoFrames.ck) |

<a id="kdn-18"></a>

## Video Rolling Edit (KDN-18)

| Capability | Example |
| --- | --- |
| KDN-18.01 | [rollVideoEditPoint.ck](Video-Rolling-Edit/rollVideoEditPoint.ck) |

<a id="kdn-19"></a>

## Video Slip Edit (KDN-19)

| Capability | Example |
| --- | --- |
| KDN-19.01 | [slipVideoSourceWindow.ck](Video-Slip-Edit/slipVideoSourceWindow.ck) |

<a id="kdn-20"></a>

## Video Insert and Overwrite Editing (KDN-20)

| Capability | Example |
| --- | --- |
| KDN-20.01 | [insertVideoFramesIntoRegion.ck](Video-Insert-and-Overwrite-Editing/insertVideoFramesIntoRegion.ck) |
| KDN-20.02 | [overwriteVideoFramesWithinRegion.ck](Video-Insert-and-Overwrite-Editing/overwriteVideoFramesWithinRegion.ck) |

<a id="kdn-21"></a>

## Video Audio Extraction and Replacement (KDN-21)

| Capability | Example |
| --- | --- |
| KDN-21.01 | [extractTimelineAudioFromVideo.ck](Video-Audio-Extraction-and-Replacement/extractTimelineAudioFromVideo.ck) |
| KDN-21.02 | [remuxVideoWithSeparateAudio.ck](Video-Audio-Extraction-and-Replacement/remuxVideoWithSeparateAudio.ck) |
| KDN-21.03 | [replaceVideoSoundtrack.ck](Video-Audio-Extraction-and-Replacement/replaceVideoSoundtrack.ck) |
| KDN-21.04 | [replacePictureKeepAudio.ck](Video-Audio-Extraction-and-Replacement/replacePictureKeepAudio.ck) |

<a id="kdn-22"></a>

## Video Multicamera Editing (KDN-22)

| Capability | Example |
| --- | --- |
| KDN-22.01 | [synchronizeVideoCameraOrigins.ck](Video-Multicamera-Editing/synchronizeVideoCameraOrigins.ck) |
| KDN-22.02 | [selectVideoCameraOverTime.ck](Video-Multicamera-Editing/selectVideoCameraOverTime.ck) |

<a id="kdn-23"></a>

## Video Camera Synchronization (KDN-23)

| Capability | Example |
| --- | --- |
| KDN-23.01 | [alignCamerasByAudio.ck](Video-Camera-Synchronization/alignCamerasByAudio.ck) |
| KDN-23.02 | [alignCamerasByTimecode.ck](Video-Camera-Synchronization/alignCamerasByTimecode.ck) |

<a id="kdn-24"></a>

## Video Playback Speed (KDN-24)

| Capability | Example |
| --- | --- |
| KDN-24.01 | [speedUpVideo.ck](Video-Playback-Speed/speedUpVideo.ck) |
| KDN-24.02 | [slowDownVideo.ck](Video-Playback-Speed/slowDownVideo.ck) |

<a id="kdn-25"></a>

## Video Reversal (KDN-25)

| Capability | Example |
| --- | --- |
| KDN-25.01 | [reverseVideoFrames.ck](Video-Reversal/reverseVideoFrames.ck) |

<a id="kdn-26"></a>

## Video Time Remapping (KDN-26)

| Capability | Example |
| --- | --- |
| KDN-26.01 | [remapVideoTimeWithKeyframes.ck](Video-Time-Remapping/remapVideoTimeWithKeyframes.ck) |

<a id="kdn-27"></a>

## Video Freeze Frames (KDN-27)

| Capability | Example |
| --- | --- |
| KDN-27.01 | [freezeVideoFrame.ck](Video-Freeze-Frames/freezeVideoFrame.ck) |

<a id="kdn-28"></a>

## Video Frame Rate Conversion (KDN-28)

| Capability | Example |
| --- | --- |
| KDN-28.01 | [convertVideoSourceFrameRate.ck](Video-Frame-Rate-Conversion/convertVideoSourceFrameRate.ck) |

<a id="kdn-29"></a>

## Video Frame Blending and Holding (KDN-29)

| Capability | Example |
| --- | --- |
| KDN-29.01 | [holdSourceVideoFrames.ck](Video-Frame-Blending-and-Holding/holdSourceVideoFrames.ck) |
| KDN-29.02 | [blendAdjacentVideoFrames.ck](Video-Frame-Blending-and-Holding/blendAdjacentVideoFrames.ck) |

<a id="kdn-30"></a>

## Video Audio Time Stretching (KDN-30)

| Capability | Example |
| --- | --- |
| KDN-30.01 | [stretchVideoAudioAtFixedPitch.ck](Video-Audio-Time-Stretching/stretchVideoAudioAtFixedPitch.ck) |

<a id="kdn-31"></a>

## Video Fades and Crossfades (KDN-31)

| Capability | Example |
| --- | --- |
| KDN-31.01 | [crossfadeVideoFrames.ck](Video-Fades-and-Crossfades/crossfadeVideoFrames.ck) |
| KDN-31.02 | [fadeInVideoSource.ck](Video-Fades-and-Crossfades/fadeInVideoSource.ck) |
| KDN-31.03 | [fadeOutVideoSource.ck](Video-Fades-and-Crossfades/fadeOutVideoSource.ck) |

<a id="kdn-32"></a>

## Video Wipe Transitions (KDN-32)

| Capability | Example |
| --- | --- |
| KDN-32.01 | [wipeVideoLinearly.ck](Video-Wipe-Transitions/wipeVideoLinearly.ck) |
| KDN-32.02 | [wipeVideoRadially.ck](Video-Wipe-Transitions/wipeVideoRadially.ck) |
| KDN-32.03 | [wipeVideoWithDiamond.ck](Video-Wipe-Transitions/wipeVideoWithDiamond.ck) |
| KDN-32.04 | [setVideoWipeDirection.ck](Video-Wipe-Transitions/setVideoWipeDirection.ck) |

<a id="kdn-33"></a>

## Video Mask Transitions (KDN-33)

| Capability | Example |
| --- | --- |
| KDN-33.01 | [transitionVideoByLuminance.ck](Video-Mask-Transitions/transitionVideoByLuminance.ck) |
| KDN-33.02 | [useCustomVideoTransitionMask.ck](Video-Mask-Transitions/useCustomVideoTransitionMask.ck) |
| KDN-33.03 | [blendVideoWithGrayscaleMask.ck](Video-Mask-Transitions/blendVideoWithGrayscaleMask.ck) |
| KDN-33.04 | [animateVideoTransitionMask.ck](Video-Mask-Transitions/animateVideoTransitionMask.ck) |
| KDN-33.05 | [mapMaskedVideoToMesh.ck](Video-Mask-Transitions/mapMaskedVideoToMesh.ck) |
| KDN-33.06 | [mapTwoVideoFramesToMeshes.ck](Video-Mask-Transitions/mapTwoVideoFramesToMeshes.ck) |

<a id="kdn-34"></a>

## Video Transparency and Alpha Blending (KDN-34)

| Capability | Example |
| --- | --- |
| KDN-34.01 | [crossfadeTransparentVideo.ck](Video-Transparency-and-Alpha-Blending/crossfadeTransparentVideo.ck) |
| KDN-34.02 | [overlayTranslucentVideo.ck](Video-Transparency-and-Alpha-Blending/overlayTranslucentVideo.ck) |

<a id="kdn-35"></a>

## Video Composite Blend Modes (KDN-35)

| Capability | Example |
| --- | --- |
| KDN-35.01 | [blendVideoByAddition.ck](Video-Composite-Blend-Modes/blendVideoByAddition.ck) |
| KDN-35.02 | [blendVideoBySubtraction.ck](Video-Composite-Blend-Modes/blendVideoBySubtraction.ck) |
| KDN-35.03 | [multiplyVideoFrames.ck](Video-Composite-Blend-Modes/multiplyVideoFrames.ck) |
| KDN-35.04 | [screenVideoFrames.ck](Video-Composite-Blend-Modes/screenVideoFrames.ck) |
| KDN-35.05 | [blendVideoOverlayMode.ck](Video-Composite-Blend-Modes/blendVideoOverlayMode.ck) |
| KDN-35.06 | [blendVideoByDifference.ck](Video-Composite-Blend-Modes/blendVideoByDifference.ck) |

<a id="kdn-36"></a>

## Video Overlay Placement (KDN-36)

| Capability | Example |
| --- | --- |
| KDN-36.01 | [resizeVideoOverlaySource.ck](Video-Overlay-Placement/resizeVideoOverlaySource.ck) |
| KDN-36.02 | [positionVideoOverlay.ck](Video-Overlay-Placement/positionVideoOverlay.ck) |

<a id="kdn-37"></a>

## Video Animated Transforms (KDN-37)

| Capability | Example |
| --- | --- |
| KDN-37.01 | [translateVideoFrame.ck](Video-Animated-Transforms/translateVideoFrame.ck) |
| KDN-37.02 | [rotateVideoFrame.ck](Video-Animated-Transforms/rotateVideoFrame.ck) |
| KDN-37.03 | [zoomVideoFrame.ck](Video-Animated-Transforms/zoomVideoFrame.ck) |
| KDN-37.04 | [animateVideoFrameTransform.ck](Video-Animated-Transforms/animateVideoFrameTransform.ck) |

<a id="kdn-38"></a>

## Video Track Compositing (KDN-38)

| Capability | Example |
| --- | --- |
| KDN-38.01 | [associateVideoTransitionSources.ck](Video-Track-Compositing/associateVideoTransitionSources.ck) |
| KDN-38.02 | [orderVideoCompositeTracks.ck](Video-Track-Compositing/orderVideoCompositeTracks.ck) |
| KDN-38.03 | [compositeOverlappingVideoTracks.ck](Video-Track-Compositing/compositeOverlappingVideoTracks.ck) |

<a id="kdn-39"></a>

## Video Exposure Contrast and Levels (KDN-39)

| Capability | Example |
| --- | --- |
| KDN-39.01 | [brightenVideoFrame.ck](Video-Exposure-Contrast-and-Levels/brightenVideoFrame.ck) |
| KDN-39.02 | [changeVideoFrameContrast.ck](Video-Exposure-Contrast-and-Levels/changeVideoFrameContrast.ck) |
| KDN-39.03 | [changeVideoFrameExposure.ck](Video-Exposure-Contrast-and-Levels/changeVideoFrameExposure.ck) |
| KDN-39.04 | [changeVideoFrameGamma.ck](Video-Exposure-Contrast-and-Levels/changeVideoFrameGamma.ck) |
| KDN-39.05 | [setVideoFrameLevels.ck](Video-Exposure-Contrast-and-Levels/setVideoFrameLevels.ck) |

<a id="kdn-40"></a>

## Video White Balance and Temperature (KDN-40)

| Capability | Example |
| --- | --- |
| KDN-40.01 | [warmVideoFrame.ck](Video-White-Balance-and-Temperature/warmVideoFrame.ck) |
| KDN-40.02 | [tintVideoFrame.ck](Video-White-Balance-and-Temperature/tintVideoFrame.ck) |
| KDN-40.03 | [balanceVideoFrameWhite.ck](Video-White-Balance-and-Temperature/balanceVideoFrameWhite.ck) |

<a id="kdn-41"></a>

## Video Hue and Saturation (KDN-41)

| Capability | Example |
| --- | --- |
| KDN-41.01 | [rotateVideoFrameHue.ck](Video-Hue-and-Saturation/rotateVideoFrameHue.ck) |
| KDN-41.02 | [saturateVideoFrame.ck](Video-Hue-and-Saturation/saturateVideoFrame.ck) |
| KDN-41.03 | [boostVideoFrameVibrance.ck](Video-Hue-and-Saturation/boostVideoFrameVibrance.ck) |
| KDN-41.04 | [desaturateVideoFrame.ck](Video-Hue-and-Saturation/desaturateVideoFrame.ck) |

<a id="kdn-42"></a>

## Video Color Curves (KDN-42)

| Capability | Example |
| --- | --- |
| KDN-42.01 | [applyVideoRgbCurve.ck](Video-Color-Curves/applyVideoRgbCurve.ck) |
| KDN-42.02 | [applyVideoChannelCurves.ck](Video-Color-Curves/applyVideoChannelCurves.ck) |

<a id="kdn-43"></a>

## Video Lift Gamma Gain (KDN-43)

| Capability | Example |
| --- | --- |
| KDN-43.01 | [liftVideoShadows.ck](Video-Lift-Gamma-Gain/liftVideoShadows.ck) |
| KDN-43.02 | [liftVideoMidtones.ck](Video-Lift-Gamma-Gain/liftVideoMidtones.ck) |
| KDN-43.03 | [liftVideoHighlights.ck](Video-Lift-Gamma-Gain/liftVideoHighlights.ck) |
| KDN-43.04 | [gradeVideoLiftGammaGain.ck](Video-Lift-Gamma-Gain/gradeVideoLiftGammaGain.ck) |

<a id="kdn-44"></a>

## Video Color Lookup Tables (KDN-44)

| Capability | Example |
| --- | --- |
| KDN-44.01 | [applyVideoLookupTable.ck](Video-Color-Lookup-Tables/applyVideoLookupTable.ck) |
| KDN-44.02 | [applyMaskedVideo3dLut.ck](Video-Color-Lookup-Tables/applyMaskedVideo3dLut.ck) |
| KDN-44.03 | [loadVideoCubeLut.ck](Video-Color-Lookup-Tables/loadVideoCubeLut.ck) |
| KDN-44.04 | [loadVideo3dlLut.ck](Video-Color-Lookup-Tables/loadVideo3dlLut.ck) |
| KDN-44.05 | [loadVideoDatLut.ck](Video-Color-Lookup-Tables/loadVideoDatLut.ck) |
| KDN-44.06 | [loadVideoM3dLut.ck](Video-Color-Lookup-Tables/loadVideoM3dLut.ck) |

<a id="kdn-45"></a>

## Video Selective Color Correction (KDN-45)

| Capability | Example |
| --- | --- |
| KDN-45.01 | [replaceVideoColorRange.ck](Video-Selective-Color-Correction/replaceVideoColorRange.ck) |
| KDN-45.02 | [correctVideoColorWithMask.ck](Video-Selective-Color-Correction/correctVideoColorWithMask.ck) |

<a id="kdn-46"></a>

## Video Color Space Conversion (KDN-46)

| Capability | Example |
| --- | --- |
| KDN-46.01 | [convertVideoColorComponents.ck](Video-Color-Space-Conversion/convertVideoColorComponents.ck) |
| KDN-46.02 | [expandRestrictedVideoRange.ck](Video-Color-Space-Conversion/expandRestrictedVideoRange.ck) |
| KDN-46.03 | [convertVideoTransferCurve.ck](Video-Color-Space-Conversion/convertVideoTransferCurve.ck) |
| KDN-46.04 | [convertVideoSdrProfile.ck](Video-Color-Space-Conversion/convertVideoSdrProfile.ck) |

<a id="kdn-47"></a>

## Video Blur and Smoothing (KDN-47)

| Capability | Example |
| --- | --- |
| KDN-47.01 | [blurVideoGaussian.ck](Video-Blur-and-Smoothing/blurVideoGaussian.ck) |
| KDN-47.02 | [blurVideoBox.ck](Video-Blur-and-Smoothing/blurVideoBox.ck) |
| KDN-47.03 | [filterVideoMedian.ck](Video-Blur-and-Smoothing/filterVideoMedian.ck) |
| KDN-47.04 | [blurVideoDirectionally.ck](Video-Blur-and-Smoothing/blurVideoDirectionally.ck) |
| KDN-47.05 | [blurVideoSelectively.ck](Video-Blur-and-Smoothing/blurVideoSelectively.ck) |

<a id="kdn-48"></a>

## Video Sharpening and Detail (KDN-48)

| Capability | Example |
| --- | --- |
| KDN-48.01 | [sharpenVideoFrame.ck](Video-Sharpening-and-Detail/sharpenVideoFrame.ck) |
| KDN-48.02 | [applyVideoUnsharpMask.ck](Video-Sharpening-and-Detail/applyVideoUnsharpMask.ck) |
| KDN-48.03 | [extractVideoHighFrequencyDetail.ck](Video-Sharpening-and-Detail/extractVideoHighFrequencyDetail.ck) |

<a id="kdn-49"></a>

## Video Noise and Grain (KDN-49)

| Capability | Example |
| --- | --- |
| KDN-49.01 | [addVideoGrain.ck](Video-Noise-and-Grain/addVideoGrain.ck) |
| KDN-49.02 | [addVideoRandomNoise.ck](Video-Noise-and-Grain/addVideoRandomNoise.ck) |
| KDN-49.03 | [denoiseVideoFrame.ck](Video-Noise-and-Grain/denoiseVideoFrame.ck) |

<a id="kdn-50"></a>

## Video Optical Effects (KDN-50)

| Capability | Example |
| --- | --- |
| KDN-50.01 | [vignetteVideoFrame.ck](Video-Optical-Effects/vignetteVideoFrame.ck) |
| KDN-50.02 | [bloomVideoHighlights.ck](Video-Optical-Effects/bloomVideoHighlights.ck) |
| KDN-50.03 | [addVideoLensFlare.ck](Video-Optical-Effects/addVideoLensFlare.ck) |
| KDN-50.04 | [offsetVideoColorChannels.ck](Video-Optical-Effects/offsetVideoColorChannels.ck) |

<a id="kdn-51"></a>

## Video Geometric Transforms (KDN-51)

| Capability | Example |
| --- | --- |
| KDN-51.01 | [scaleVideoAroundCenter.ck](Video-Geometric-Transforms/scaleVideoAroundCenter.ck) |
| KDN-51.02 | [rotateVideoAroundCenter.ck](Video-Geometric-Transforms/rotateVideoAroundCenter.ck) |
| KDN-51.03 | [translateVideoWithOffsets.ck](Video-Geometric-Transforms/translateVideoWithOffsets.ck) |
| KDN-51.04 | [reflectVideoHorizontally.ck](Video-Geometric-Transforms/reflectVideoHorizontally.ck) |
| KDN-51.05 | [cropVideoFrame.ck](Video-Geometric-Transforms/cropVideoFrame.ck) |
| KDN-51.06 | [warpVideoPerspective.ck](Video-Geometric-Transforms/warpVideoPerspective.ck) |

<a id="kdn-52"></a>

## Video Geometric Deformations (KDN-52)

| Capability | Example |
| --- | --- |
| KDN-52.01 | [waveVideoFrame.ck](Video-Geometric-Deformations/waveVideoFrame.ck) |
| KDN-52.02 | [rippleVideoFrame.ck](Video-Geometric-Deformations/rippleVideoFrame.ck) |
| KDN-52.03 | [deformVideoFrame.ck](Video-Geometric-Deformations/deformVideoFrame.ck) |
| KDN-52.04 | [displaceVideoFramePixels.ck](Video-Geometric-Deformations/displaceVideoFramePixels.ck) |

<a id="kdn-53"></a>

## Video Artistic Effects (KDN-53)

| Capability | Example |
| --- | --- |
| KDN-53.01 | [posterizeVideoFrame.ck](Video-Artistic-Effects/posterizeVideoFrame.ck) |
| KDN-53.02 | [cartoonVideoFrame.ck](Video-Artistic-Effects/cartoonVideoFrame.ck) |
| KDN-53.03 | [pixelateVideoFrame.ck](Video-Artistic-Effects/pixelateVideoFrame.ck) |
| KDN-53.04 | [tintVideoSepia.ck](Video-Artistic-Effects/tintVideoSepia.ck) |
| KDN-53.05 | [embossVideoFrame.ck](Video-Artistic-Effects/embossVideoFrame.ck) |
| KDN-53.06 | [detectVideoFrameEdges.ck](Video-Artistic-Effects/detectVideoFrameEdges.ck) |

<a id="kdn-54"></a>

## Video Temporal Frame Effects (KDN-54)

| Capability | Example |
| --- | --- |
| KDN-54.01 | [trailVideoFrames.ck](Video-Temporal-Frame-Effects/trailVideoFrames.ck) |
| KDN-54.02 | [persistVideoFrames.ck](Video-Temporal-Frame-Effects/persistVideoFrames.ck) |
| KDN-54.03 | [strobeVideoFrames.ck](Video-Temporal-Frame-Effects/strobeVideoFrames.ck) |
| KDN-54.04 | [blendVideoFrameHistory.ck](Video-Temporal-Frame-Effects/blendVideoFrameHistory.ck) |

<a id="kdn-55"></a>

## Video Stabilization and Restoration (KDN-55)

| Capability | Example |
| --- | --- |
| KDN-55.01 | [reconstructVideoScanlines.ck](Video-Stabilization-and-Restoration/reconstructVideoScanlines.ck) |
| KDN-55.02 | [stabilizeVideoTranslation.ck](Video-Stabilization-and-Restoration/stabilizeVideoTranslation.ck) |
| KDN-55.03 | [deflickerVideoFrames.ck](Video-Stabilization-and-Restoration/deflickerVideoFrames.ck) |

<a id="kdn-57"></a>

## Video Chroma Keying (KDN-57)

| Capability | Example |
| --- | --- |
| KDN-57.01 | [keyVideoGreenScreen.ck](Video-Chroma-Keying/keyVideoGreenScreen.ck) |

<a id="kdn-58"></a>

## Video Luminance Keying (KDN-58)

| Capability | Example |
| --- | --- |
| KDN-58.01 | [keyVideoByLuminance.ck](Video-Luminance-Keying/keyVideoByLuminance.ck) |

<a id="kdn-59"></a>

## Video Shape Masks (KDN-59)

| Capability | Example |
| --- | --- |
| KDN-59.01 | [maskVideoWithRectangle.ck](Video-Shape-Masks/maskVideoWithRectangle.ck) |
| KDN-59.02 | [maskVideoWithEllipse.ck](Video-Shape-Masks/maskVideoWithEllipse.ck) |
| KDN-59.03 | [maskVideoWithPolygon.ck](Video-Shape-Masks/maskVideoWithPolygon.ck) |
| KDN-59.04 | [maskVideoWithCustomCoverage.ck](Video-Shape-Masks/maskVideoWithCustomCoverage.ck) |

<a id="kdn-60"></a>

## Video Animated Mattes (KDN-60)

| Capability | Example |
| --- | --- |
| KDN-60.01 | [animateVectorVideoMatte.ck](Video-Animated-Mattes/animateVectorVideoMatte.ck) |

<a id="kdn-61"></a>

## Video Motion Detection and Tracking (KDN-61)

| Capability | Example |
| --- | --- |
| KDN-61.01 | [detectVideoRegionMotion.ck](Video-Motion-Detection-and-Tracking/detectVideoRegionMotion.ck) |
| KDN-61.02 | [trackVideoRegionAcrossFrames.ck](Video-Motion-Detection-and-Tracking/trackVideoRegionAcrossFrames.ck) |

<a id="kdn-63"></a>

## Video Masked Effects (KDN-63)

| Capability | Example |
| --- | --- |
| KDN-63.01 | [limitVideoEffectToMask.ck](Video-Masked-Effects/limitVideoEffectToMask.ck) |

<a id="kdn-64"></a>

## Video Titles and Typography (KDN-64)

| Capability | Example |
| --- | --- |
| KDN-64.01 | [renderVideoTitleText.ck](Video-Titles-and-Typography/renderVideoTitleText.ck) |
| KDN-64.02 | [positionVideoTitleText.ck](Video-Titles-and-Typography/positionVideoTitleText.ck) |
| KDN-64.03 | [chooseVideoTitleFont.ck](Video-Titles-and-Typography/chooseVideoTitleFont.ck) |
| KDN-64.04 | [formatVideoTitleText.ck](Video-Titles-and-Typography/formatVideoTitleText.ck) |

<a id="kdn-65"></a>

## Video Title Graphic Styles (KDN-65)

| Capability | Example |
| --- | --- |
| KDN-65.01 | [addVideoTitleShape.ck](Video-Title-Graphic-Styles/addVideoTitleShape.ck) |
| KDN-65.02 | [addVideoTitleBackground.ck](Video-Title-Graphic-Styles/addVideoTitleBackground.ck) |
| KDN-65.03 | [gradientVideoTitleGraphic.ck](Video-Title-Graphic-Styles/gradientVideoTitleGraphic.ck) |
| KDN-65.04 | [strokeVideoTitleGraphic.ck](Video-Title-Graphic-Styles/strokeVideoTitleGraphic.ck) |
| KDN-65.05 | [shadowVideoTitleGraphic.ck](Video-Title-Graphic-Styles/shadowVideoTitleGraphic.ck) |

<a id="kdn-66"></a>

## Video Title Animation (KDN-66)

| Capability | Example |
| --- | --- |
| KDN-66.01 | [scrollVideoTitleGraphic.ck](Video-Title-Animation/scrollVideoTitleGraphic.ck) |
| KDN-66.02 | [transformVideoTitleOverTime.ck](Video-Title-Animation/transformVideoTitleOverTime.ck) |
| KDN-66.03 | [fadeVideoTitleOverlay.ck](Video-Title-Animation/fadeVideoTitleOverlay.ck) |
| KDN-66.04 | [animateVideoTitleOpacityCurve.ck](Video-Title-Animation/animateVideoTitleOpacityCurve.ck) |

<a id="kdn-68"></a>

## Video Caption Layout and Timing (KDN-68)

| Capability | Example |
| --- | --- |
| KDN-68.01 | [timeVideoCaptionInterval.ck](Video-Caption-Layout-and-Timing/timeVideoCaptionInterval.ck) |
| KDN-68.02 | [renderVideoCaptionText.ck](Video-Caption-Layout-and-Timing/renderVideoCaptionText.ck) |
| KDN-68.03 | [styleVideoCaptionText.ck](Video-Caption-Layout-and-Timing/styleVideoCaptionText.ck) |
| KDN-68.04 | [positionVideoCaptionCue.ck](Video-Caption-Layout-and-Timing/positionVideoCaptionCue.ck) |
| KDN-68.05 | [layerVideoCaptionCues.ck](Video-Caption-Layout-and-Timing/layerVideoCaptionCues.ck) |

<a id="kdn-69"></a>

## Video Subtitle File Exchange (KDN-69)

| Capability | Example |
| --- | --- |
| KDN-69.01 | [readVideoSrtCaption.ck](Video-Subtitle-File-Exchange/readVideoSrtCaption.ck) |
| KDN-69.02 | [readVideoAssCaption.ck](Video-Subtitle-File-Exchange/readVideoAssCaption.ck) |
| KDN-69.03 | [readVideoVttCaption.ck](Video-Subtitle-File-Exchange/readVideoVttCaption.ck) |
| KDN-69.04 | [extractEmbeddedVideoCaptions.ck](Video-Subtitle-File-Exchange/extractEmbeddedVideoCaptions.ck) |
| KDN-69.05 | [convertVideoCaptionsWithLossReport.ck](Video-Subtitle-File-Exchange/convertVideoCaptionsWithLossReport.ck) |

<a id="kdn-74"></a>

## Video Test Pattern Generation (KDN-74)

| Capability | Example |
| --- | --- |
| KDN-74.01 | [generateVideoColorBars.ck](Video-Test-Pattern-Generation/generateVideoColorBars.ck) |
| KDN-74.02 | [generateSeededVideoNoise.ck](Video-Test-Pattern-Generation/generateSeededVideoNoise.ck) |
| KDN-74.03 | [generateUniformVideoFrame.ck](Video-Test-Pattern-Generation/generateUniformVideoFrame.ck) |

<a id="kdn-75"></a>

## Video Timecode and Counters (KDN-75)

| Capability | Example |
| --- | --- |
| KDN-75.01 | [formatVideoFrameCounter.ck](Video-Timecode-and-Counters/formatVideoFrameCounter.ck) |
| KDN-75.02 | [formatVideoCountdown.ck](Video-Timecode-and-Counters/formatVideoCountdown.ck) |
| KDN-75.03 | [overlayVideoFrameNumber.ck](Video-Timecode-and-Counters/overlayVideoFrameNumber.ck) |
| KDN-75.04 | [formatVideoDropFrameTimecode.ck](Video-Timecode-and-Counters/formatVideoDropFrameTimecode.ck) |

<a id="kdn-77"></a>

## Video Audio Gain and Fades (KDN-77)

| Capability | Example |
| --- | --- |
| KDN-77.01 | [setVideoAudioGain.ck](Video-Audio-Gain-and-Fades/setVideoAudioGain.ck) |
| KDN-77.02 | [normalizeVideoAudio.ck](Video-Audio-Gain-and-Fades/normalizeVideoAudio.ck) |
| KDN-77.03 | [fadeVideoAudio.ck](Video-Audio-Gain-and-Fades/fadeVideoAudio.ck) |

<a id="kdn-78"></a>

## Video Audio Dynamics (KDN-78)

| Capability | Example |
| --- | --- |
| KDN-78.01 | [compressVideoAudio.ck](Video-Audio-Dynamics/compressVideoAudio.ck) |
| KDN-78.02 | [limitVideoAudio.ck](Video-Audio-Dynamics/limitVideoAudio.ck) |
| KDN-78.03 | [gateVideoAudio.ck](Video-Audio-Dynamics/gateVideoAudio.ck) |

<a id="kdn-79"></a>

## Video Audio Equalization and Filtering (KDN-79)

| Capability | Example |
| --- | --- |
| KDN-79.01 | [equalizeVideoSoundtrack.ck](Video-Audio-Equalization-and-Filtering/equalizeVideoSoundtrack.ck) |
| KDN-79.02 | [filterVideoSoundtrack.ck](Video-Audio-Equalization-and-Filtering/filterVideoSoundtrack.ck) |

<a id="kdn-80"></a>

## Video Audio Delay and Modulation (KDN-80)

| Capability | Example |
| --- | --- |
| KDN-80.01 | [reverbVideoSoundtrack.ck](Video-Audio-Delay-and-Modulation/reverbVideoSoundtrack.ck) |
| KDN-80.02 | [echoVideoSoundtrack.ck](Video-Audio-Delay-and-Modulation/echoVideoSoundtrack.ck) |
| KDN-80.03 | [delayVideoSoundtrack.ck](Video-Audio-Delay-and-Modulation/delayVideoSoundtrack.ck) |
| KDN-80.04 | [modulateVideoSoundtrack.ck](Video-Audio-Delay-and-Modulation/modulateVideoSoundtrack.ck) |

<a id="kdn-81"></a>

## Video Audio Spatialization (KDN-81)

| Capability | Example |
| --- | --- |
| KDN-81.01 | [panVideoSoundtrack.ck](Video-Audio-Spatialization/panVideoSoundtrack.ck) |
| KDN-81.02 | [balanceVideoSoundtrack.ck](Video-Audio-Spatialization/balanceVideoSoundtrack.ck) |
| KDN-81.03 | [setVideoStereoWidth.ck](Video-Audio-Spatialization/setVideoStereoWidth.ck) |
| KDN-81.04 | [spatializeVideoAudioBinaurally.ck](Video-Audio-Spatialization/spatializeVideoAudioBinaurally.ck) |

<a id="kdn-82"></a>

## Video Audio Channel Mapping (KDN-82)

| Capability | Example |
| --- | --- |
| KDN-82.01 | [extractVideoAudioChannel.ck](Video-Audio-Channel-Mapping/extractVideoAudioChannel.ck) |
| KDN-82.02 | [remapVideoAudioChannels.ck](Video-Audio-Channel-Mapping/remapVideoAudioChannels.ck) |
| KDN-82.03 | [duplicateVideoAudioChannel.ck](Video-Audio-Channel-Mapping/duplicateVideoAudioChannel.ck) |
| KDN-82.04 | [convertVideoAudioChannelCount.ck](Video-Audio-Channel-Mapping/convertVideoAudioChannelCount.ck) |

<a id="kdn-83"></a>

## Video Timeline Export (KDN-83)

| Capability | Example |
| --- | --- |
| KDN-83.01 | [exportEntireVideoTimeline.ck](Video-Timeline-Export/exportEntireVideoTimeline.ck) |
| KDN-83.02 | [exportPartialVideoTimeline.ck](Video-Timeline-Export/exportPartialVideoTimeline.ck) |

<a id="kdn-84"></a>

## Video Sequence Batch Rendering (KDN-84)

| Capability | Example |
| --- | --- |
| KDN-84.01 | [renderMultipleVideoIntervals.ck](Video-Sequence-Batch-Rendering/renderMultipleVideoIntervals.ck) |
| KDN-84.02 | [exportIndependentVideoSequences.ck](Video-Sequence-Batch-Rendering/exportIndependentVideoSequences.ck) |

<a id="kdn-85"></a>

## Video Encoding Format and Quality (KDN-85)

| Capability | Example |
| --- | --- |
| KDN-85.01 | [chooseVideoCodec.ck](Video-Encoding-Format-and-Quality/chooseVideoCodec.ck) |
| KDN-85.02 | [chooseVideoContainer.ck](Video-Encoding-Format-and-Quality/chooseVideoContainer.ck) |
| KDN-85.03 | [setVideoExportResolution.ck](Video-Encoding-Format-and-Quality/setVideoExportResolution.ck) |
| KDN-85.04 | [setVideoCrf.ck](Video-Encoding-Format-and-Quality/setVideoCrf.ck) |
| KDN-85.05 | [setVideoBitrate.ck](Video-Encoding-Format-and-Quality/setVideoBitrate.ck) |

<a id="kdn-86"></a>

## Video Encoder Configuration (KDN-86)

| Capability | Example |
| --- | --- |
| KDN-86.01 | [encodeVideoTwoPass.ck](Video-Encoder-Configuration/encodeVideoTwoPass.ck) |
| KDN-86.03 | [setVideoEncoderThreads.ck](Video-Encoder-Configuration/setVideoEncoderThreads.ck) |

<a id="kdn-87"></a>

## Video Audio and Subtitle Export (KDN-87)

| Capability | Example |
| --- | --- |
| KDN-87.01 | [exportSeparateVideoAudio.ck](Video-Audio-and-Subtitle-Export/exportSeparateVideoAudio.ck) |
| KDN-87.02 | [exportVideoWithoutAudio.ck](Video-Audio-and-Subtitle-Export/exportVideoWithoutAudio.ck) |
| KDN-87.03 | [exportSubtitleSidecar.ck](Video-Audio-and-Subtitle-Export/exportSubtitleSidecar.ck) |
| KDN-87.04 | [exportCombinedVideoAudio.ck](Video-Audio-and-Subtitle-Export/exportCombinedVideoAudio.ck) |

<a id="kdn-88"></a>

## Video Frame Export (KDN-88)

| Capability | Example |
| --- | --- |
| KDN-88.01 | [exportVideoFrames.ck](Video-Frame-Export/exportVideoFrames.ck) |
| KDN-88.02 | [exportTransparentVideoFrame.ck](Video-Frame-Export/exportTransparentVideoFrame.ck) |
| KDN-88.03 | [numberExportedVideoFrames.ck](Video-Frame-Export/numberExportedVideoFrames.ck) |

<a id="kdn-90"></a>

## Video Effect Chains (KDN-90)

| Capability | Example |
| --- | --- |
| KDN-90.01 | [reorderVideoEffects.ck](Video-Effect-Chains/reorderVideoEffects.ck) |
| KDN-90.02 | [toggleVideoEffect.ck](Video-Effect-Chains/toggleVideoEffect.ck) |
| KDN-90.03 | [bypassVideoChain.ck](Video-Effect-Chains/bypassVideoChain.ck) |
| KDN-90.04 | [chainVideoEffects.ck](Video-Effect-Chains/chainVideoEffects.ck) |

<a id="kdn-91"></a>

## Video Effect Keyframes (KDN-91)

| Capability | Example |
| --- | --- |
| KDN-91.01 | [keyframeVideoEffect.ck](Video-Effect-Keyframes/keyframeVideoEffect.ck) |
| KDN-91.02 | [interpolateVideoEffectParameter.ck](Video-Effect-Keyframes/interpolateVideoEffectParameter.ck) |

<a id="kdn-93"></a>

## Video Frame Caching (KDN-93)

| Capability | Example |
| --- | --- |
| KDN-93.01 | [cacheProcessedVideoFrame.ck](Video-Frame-Caching/cacheProcessedVideoFrame.ck) |
| KDN-93.02 | [reuseCachedVideoFrame.ck](Video-Frame-Caching/reuseCachedVideoFrame.ck) |

<a id="kdn-94"></a>

## Video File Backup (KDN-94)

| Capability | Example |
| --- | --- |
| KDN-94.03 | [backupVideoFile.ck](Video-File-Backup/backupVideoFile.ck) |
| KDN-94.04 | [restoreVideoBackup.ck](Video-File-Backup/restoreVideoBackup.ck) |

<a id="kdn-95"></a>

## Video Render Jobs and Batch Transcoding (KDN-95)

| Capability | Example |
| --- | --- |
| KDN-95.01 | [queueVideoRenders.ck](Video-Render-Jobs-and-Batch-Transcoding/queueVideoRenders.ck) |
| KDN-95.02 | [generateVideoRenderJobs.ck](Video-Render-Jobs-and-Batch-Transcoding/generateVideoRenderJobs.ck) |
| KDN-95.03 | [transcodeVideoFilesInBatch.ck](Video-Render-Jobs-and-Batch-Transcoding/transcodeVideoFilesInBatch.ck) |

<a id="mxml-01"></a>

## Music Score Structure (MXML-01)

| Capability | Example |
| --- | --- |
| MXML-01.01 | [createMusicScore.ck](Music-Score-Structure/createMusicScore.ck) |
| MXML-01.02 | [groupScoreParts.ck](Music-Score-Structure/groupScoreParts.ck) |
| MXML-01.03 | [addScoreParts.ck](Music-Score-Structure/addScoreParts.ck) |
| MXML-01.04 | [addScoreMeasures.ck](Music-Score-Structure/addScoreMeasures.ck) |
| MXML-01.05 | [organizeScoreVoices.ck](Music-Score-Structure/organizeScoreVoices.ck) |
| MXML-01.06 | [assignScoreStaffInstrument.ck](Music-Score-Structure/assignScoreStaffInstrument.ck) |

<a id="mxml-02"></a>

## Music Score Notes and Durations (MXML-02)

| Capability | Example |
| --- | --- |
| MXML-02.01 | [setScorePitch.ck](Music-Score-Notes-and-Durations/setScorePitch.ck) |
| MXML-02.02 | [shiftScoreOctave.ck](Music-Score-Notes-and-Durations/shiftScoreOctave.ck) |
| MXML-02.03 | [setScoreAccidental.ck](Music-Score-Notes-and-Durations/setScoreAccidental.ck) |
| MXML-02.04 | [addRationalScoreDurations.ck](Music-Score-Notes-and-Durations/addRationalScoreDurations.ck) |
| MXML-02.05 | [insertScoreRest.ck](Music-Score-Notes-and-Durations/insertScoreRest.ck) |

<a id="mxml-03"></a>

## Music Score Chords and Voices (MXML-03)

| Capability | Example |
| --- | --- |
| MXML-03.01 | [buildScoreChord.ck](Music-Score-Chords-and-Voices/buildScoreChord.ck) |
| MXML-03.02 | [alignSimultaneousScoreNotes.ck](Music-Score-Chords-and-Voices/alignSimultaneousScoreNotes.ck) |
| MXML-03.03 | [writeIndependentScoreVoices.ck](Music-Score-Chords-and-Voices/writeIndependentScoreVoices.ck) |

<a id="mxml-04"></a>

## Music Score Rhythm and Meter (MXML-04)

| Capability | Example |
| --- | --- |
| MXML-04.01 | [setScoreMeter.ck](Music-Score-Rhythm-and-Meter/setScoreMeter.ck) |
| MXML-04.02 | [dotScoreRhythm.ck](Music-Score-Rhythm-and-Meter/dotScoreRhythm.ck) |
| MXML-04.03 | [notateScoreTuplet.ck](Music-Score-Rhythm-and-Meter/notateScoreTuplet.ck) |
| MXML-04.04 | [setNotatedScoreRhythm.ck](Music-Score-Rhythm-and-Meter/setNotatedScoreRhythm.ck) |

<a id="mxml-05"></a>

## Music Score Clefs and Key Signatures (MXML-05)

| Capability | Example |
| --- | --- |
| MXML-05.01 | [setScoreKeySignature.ck](Music-Score-Clefs-and-Key-Signatures/setScoreKeySignature.ck) |
| MXML-05.02 | [assignScoreClefs.ck](Music-Score-Clefs-and-Key-Signatures/assignScoreClefs.ck) |
| MXML-05.03 | [transposeScoreStaff.ck](Music-Score-Clefs-and-Key-Signatures/transposeScoreStaff.ck) |

<a id="mxml-06"></a>

## Music Score Tempo and Rubato (MXML-06)

| Capability | Example |
| --- | --- |
| MXML-06.01 | [setScoreTempo.ck](Music-Score-Tempo-and-Rubato/setScoreTempo.ck) |
| MXML-06.02 | [mapScoreTempoChanges.ck](Music-Score-Tempo-and-Rubato/mapScoreTempoChanges.ck) |
| MXML-06.03 | [markScoreRubato.ck](Music-Score-Tempo-and-Rubato/markScoreRubato.ck) |

<a id="mxml-07"></a>

## Music Score Dynamics and Articulation (MXML-07)

| Capability | Example |
| --- | --- |
| MXML-07.01 | [markScoreDynamics.ck](Music-Score-Dynamics-and-Articulation/markScoreDynamics.ck) |
| MXML-07.02 | [markScoreArticulation.ck](Music-Score-Dynamics-and-Articulation/markScoreArticulation.ck) |
| MXML-07.03 | [markScoreOrnament.ck](Music-Score-Dynamics-and-Articulation/markScoreOrnament.ck) |

<a id="mxml-08"></a>

## Music Score Ties and Slurs (MXML-08)

| Capability | Example |
| --- | --- |
| MXML-08.01 | [tieScoreNotes.ck](Music-Score-Ties-and-Slurs/tieScoreNotes.ck) |
| MXML-08.02 | [slurScorePhrase.ck](Music-Score-Ties-and-Slurs/slurScorePhrase.ck) |

<a id="mxml-09"></a>

## Music Score Repeats and Navigation (MXML-09)

| Capability | Example |
| --- | --- |
| MXML-09.01 | [repeatScoreMeasures.ck](Music-Score-Repeats-and-Navigation/repeatScoreMeasures.ck) |
| MXML-09.02 | [setAlternateScoreEndings.ck](Music-Score-Repeats-and-Navigation/setAlternateScoreEndings.ck) |
| MXML-09.03 | [markScoreCoda.ck](Music-Score-Repeats-and-Navigation/markScoreCoda.ck) |
| MXML-09.04 | [markScoreSegno.ck](Music-Score-Repeats-and-Navigation/markScoreSegno.ck) |

<a id="mxml-10"></a>

## Music Score Lyrics and Annotations (MXML-10)

| Capability | Example |
| --- | --- |
| MXML-10.01 | [addScoreLyricSyllable.ck](Music-Score-Lyrics-and-Annotations/addScoreLyricSyllable.ck) |
| MXML-10.02 | [annotateScoreChordSymbol.ck](Music-Score-Lyrics-and-Annotations/annotateScoreChordSymbol.ck) |
| MXML-10.03 | [addScoreTextDirection.ck](Music-Score-Lyrics-and-Annotations/addScoreTextDirection.ck) |

<a id="mxml-11"></a>

## Music Score Element Editing (MXML-11)

| Capability | Example |
| --- | --- |
| MXML-11.01 | [insertScoreElement.ck](Music-Score-Element-Editing/insertScoreElement.ck) |
| MXML-11.02 | [replaceScoreNote.ck](Music-Score-Element-Editing/replaceScoreNote.ck) |
| MXML-11.03 | [queryScoreNote.ck](Music-Score-Element-Editing/queryScoreNote.ck) |
| MXML-11.04 | [removeScoreNote.ck](Music-Score-Element-Editing/removeScoreNote.ck) |

<a id="mxml-c"></a>

## MusicXML and MIDI Conversion (MXML-C)

| Capability | Example |
| --- | --- |
| MXML-C01 | [importMidiNoteDurations.ck](MusicXML-and-MIDI-Conversion/importMidiNoteDurations.ck) |
| MXML-C02 | [inferScoreRestsFromMidi.ck](MusicXML-and-MIDI-Conversion/inferScoreRestsFromMidi.ck) |
| MXML-C03 | [splitMidiIntoScoreMeasures.ck](MusicXML-and-MIDI-Conversion/splitMidiIntoScoreMeasures.ck) |
| MXML-C04 | [inferScoreChordsFromMidi.ck](MusicXML-and-MIDI-Conversion/inferScoreChordsFromMidi.ck) |
| MXML-C05 | [inferScoreVoicesFromMidi.ck](MusicXML-and-MIDI-Conversion/inferScoreVoicesFromMidi.ck) |
| MXML-C06 | [quantizeMidiForNotation.ck](MusicXML-and-MIDI-Conversion/quantizeMidiForNotation.ck) |
| MXML-C07 | [importMidiKeySignature.ck](MusicXML-and-MIDI-Conversion/importMidiKeySignature.ck) |
| MXML-C08 | [importMidiChannelInstrument.ck](MusicXML-and-MIDI-Conversion/importMidiChannelInstrument.ck) |
| MXML-C09 | [importMidiTempoMeter.ck](MusicXML-and-MIDI-Conversion/importMidiTempoMeter.ck) |
| MXML-C10 | [importMidiVelocity.ck](MusicXML-and-MIDI-Conversion/importMidiVelocity.ck) |
| MXML-C11 | [importMidiPedalController.ck](MusicXML-and-MIDI-Conversion/importMidiPedalController.ck) |
| MXML-C12 | [exportMidiNotePairs.ck](MusicXML-and-MIDI-Conversion/exportMidiNotePairs.ck) |
| MXML-C13 | [convertScoreDurationToTicks.ck](MusicXML-and-MIDI-Conversion/convertScoreDurationToTicks.ck) |
| MXML-C14 | [mergeScoreTiesInMidi.ck](MusicXML-and-MIDI-Conversion/mergeScoreTiesInMidi.ck) |
| MXML-C15 | [exportScoreDynamicsToMidi.ck](MusicXML-and-MIDI-Conversion/exportScoreDynamicsToMidi.ck) |
| MXML-C16 | [gateMidiScoreArticulation.ck](MusicXML-and-MIDI-Conversion/gateMidiScoreArticulation.ck) |
| MXML-C17 | [expandScoreOrnamentToMidi.ck](MusicXML-and-MIDI-Conversion/expandScoreOrnamentToMidi.ck) |
| MXML-C18 | [expandScoreRepeatsForMidi.ck](MusicXML-and-MIDI-Conversion/expandScoreRepeatsForMidi.ck) |
| MXML-C19 | [exportScoreConductorEvents.ck](MusicXML-and-MIDI-Conversion/exportScoreConductorEvents.ck) |
| MXML-C20 | [exportScoreMidiInstrument.ck](MusicXML-and-MIDI-Conversion/exportScoreMidiInstrument.ck) |
| MXML-C21 | [exportScoreMidiController.ck](MusicXML-and-MIDI-Conversion/exportScoreMidiController.ck) |
| MXML-C22 | [scheduleScoreInChucK.ck](MusicXML-and-MIDI-Conversion/scheduleScoreInChucK.ck) |
| MXML-C24 | [customizeScoreMidiPolicy.ck](MusicXML-and-MIDI-Conversion/customizeScoreMidiPolicy.ck) |

<a id="mxml-io"></a>

## MusicXML File Import and Export (MXML-IO)

| Capability | Example |
| --- | --- |
| MXML-IO.01 | [importMusicXml.ck](MusicXML-File-Import-and-Export/importMusicXml.ck) |
| MXML-IO.02 | [exportMusicXml.ck](MusicXML-File-Import-and-Export/exportMusicXml.ck) |
| MXML-IO.03 | [importCompressedMusicXml.ck](MusicXML-File-Import-and-Export/importCompressedMusicXml.ck) |
| MXML-IO.04 | [exportCompressedMusicXml.ck](MusicXML-File-Import-and-Export/exportCompressedMusicXml.ck) |
| MXML-IO.05 | [convertMusicXmlOrientation.ck](MusicXML-File-Import-and-Export/convertMusicXmlOrientation.ck) |
| MXML-IO.06 | [parseMusicXmlInMemory.ck](MusicXML-File-Import-and-Export/parseMusicXmlInMemory.ck) |
| MXML-IO.07 | [exchangeMusicXmlTitles.ck](MusicXML-File-Import-and-Export/exchangeMusicXmlTitles.ck) |
| MXML-IO.08 | [validateMusicXmlPitch.ck](MusicXML-File-Import-and-Export/validateMusicXmlPitch.ck) |
| MXML-IO.09 | [reportMusicConversionLoss.ck](MusicXML-File-Import-and-Export/reportMusicConversionLoss.ck) |

<a id="scr-01"></a>

## Text Folio Document Management (SCR-01)

| Capability | Example |
| --- | --- |
| SCR-01.01 | [createTextFolio.ck](Text-Folio-Document-Management/createTextFolio.ck) |
| SCR-01.02 | [loadNativeFolio.ck](Text-Folio-Document-Management/loadNativeFolio.ck) |
| SCR-01.03 | [saveNativeFolio.ck](Text-Folio-Document-Management/saveNativeFolio.ck) |
| SCR-01.04 | [duplicateTextFolio.ck](Text-Folio-Document-Management/duplicateTextFolio.ck) |

<a id="scr-02"></a>

## Folio Page Management (SCR-02)

| Capability | Example |
| --- | --- |
| SCR-02.01 | [insertFolioPage.ck](Folio-Page-Management/insertFolioPage.ck) |
| SCR-02.02 | [removeFolioPage.ck](Folio-Page-Management/removeFolioPage.ck) |
| SCR-02.03 | [duplicateFolioPage.ck](Folio-Page-Management/duplicateFolioPage.ck) |
| SCR-02.04 | [moveFolioPage.ck](Folio-Page-Management/moveFolioPage.ck) |

<a id="scr-03"></a>

## Folio Page Size and Orientation (SCR-03)

| Capability | Example |
| --- | --- |
| SCR-03.01 | [useFolioPaperFormat.ck](Folio-Page-Size-and-Orientation/useFolioPaperFormat.ck) |
| SCR-03.02 | [setCustomFolioPaper.ck](Folio-Page-Size-and-Orientation/setCustomFolioPaper.ck) |
| SCR-03.03 | [orientFolioPaper.ck](Folio-Page-Size-and-Orientation/orientFolioPaper.ck) |
| SCR-03.04 | [convertFolioPhysicalUnits.ck](Folio-Page-Size-and-Orientation/convertFolioPhysicalUnits.ck) |

<a id="scr-04"></a>

## Folio Page Presentation (SCR-04)

| Capability | Example |
| --- | --- |
| SCR-04.01 | [renderSingleFolioPage.ck](Folio-Page-Presentation/renderSingleFolioPage.ck) |
| SCR-04.02 | [renderFacingFolioPages.ck](Folio-Page-Presentation/renderFacingFolioPages.ck) |
| SCR-04.03 | [writeMultipageFolio.ck](Folio-Page-Presentation/writeMultipageFolio.ck) |

<a id="scr-05"></a>

## Folio Page Templates and Furniture (SCR-05)

| Capability | Example |
| --- | --- |
| SCR-05.01 | [repeatFolioPageFurniture.ck](Folio-Page-Templates-and-Furniture/repeatFolioPageFurniture.ck) |
| SCR-05.02 | [addFolioRunningHeader.ck](Folio-Page-Templates-and-Furniture/addFolioRunningHeader.ck) |
| SCR-05.03 | [addFolioRunningFooter.ck](Folio-Page-Templates-and-Furniture/addFolioRunningFooter.ck) |
| SCR-05.04 | [applyFolioPageTemplate.ck](Folio-Page-Templates-and-Furniture/applyFolioPageTemplate.ck) |

<a id="scr-06"></a>

## Folio Sections and Page Labels (SCR-06)

| Capability | Example |
| --- | --- |
| SCR-06.01 | [restartFolioPageNumbering.ck](Folio-Sections-and-Page-Labels/restartFolioPageNumbering.ck) |
| SCR-06.02 | [prefixFolioPageLabels.ck](Folio-Sections-and-Page-Labels/prefixFolioPageLabels.ck) |
| SCR-06.03 | [divideFolioIntoSections.ck](Folio-Sections-and-Page-Labels/divideFolioIntoSections.ck) |

<a id="scr-07"></a>

## Folio Layers (SCR-07)

| Capability | Example |
| --- | --- |
| SCR-07.01 | [reorderFolioLayers.ck](Folio-Layers/reorderFolioLayers.ck) |
| SCR-07.02 | [hideFolioLayer.ck](Folio-Layers/hideFolioLayer.ck) |
| SCR-07.03 | [makeFolioLayerNonprinting.ck](Folio-Layers/makeFolioLayerNonprinting.ck) |
| SCR-07.04 | [setFolioLayerOpacity.ck](Folio-Layers/setFolioLayerOpacity.ck) |
| SCR-07.05 | [blendFolioLayers.ck](Folio-Layers/blendFolioLayers.ck) |

<a id="scr-08"></a>

## Folio Frames and Geometry (SCR-08)

| Capability | Example |
| --- | --- |
| SCR-08.01 | [positionFolioFrame.ck](Folio-Frames-and-Geometry/positionFolioFrame.ck) |
| SCR-08.02 | [resizeFolioFrame.ck](Folio-Frames-and-Geometry/resizeFolioFrame.ck) |
| SCR-08.03 | [shapeFolioFrame.ck](Folio-Frames-and-Geometry/shapeFolioFrame.ck) |
| SCR-08.04 | [rotateFolioFrame.ck](Folio-Frames-and-Geometry/rotateFolioFrame.ck) |
| SCR-08.05 | [attachFolioFrameContent.ck](Folio-Frames-and-Geometry/attachFolioFrameContent.ck) |

<a id="scr-09"></a>

## Folio Raster and Vector Images (SCR-09)

| Capability | Example |
| --- | --- |
| SCR-09.01 | [attachFolioRasterImage.ck](Folio-Raster-and-Vector-Images/attachFolioRasterImage.ck) |
| SCR-09.02 | [attachFolioVectorImage.ck](Folio-Raster-and-Vector-Images/attachFolioVectorImage.ck) |

<a id="scr-10"></a>

## Folio Margins and Frame Padding (SCR-10)

| Capability | Example |
| --- | --- |
| SCR-10.01 | [padFolioTextFrame.ck](Folio-Margins-and-Frame-Padding/padFolioTextFrame.ck) |
| SCR-10.02 | [setFolioOuterMargins.ck](Folio-Margins-and-Frame-Padding/setFolioOuterMargins.ck) |
| SCR-10.03 | [spaceFolioFrameContents.ck](Folio-Margins-and-Frame-Padding/spaceFolioFrameContents.ck) |
| SCR-10.04 | [indentFolioParagraph.ck](Folio-Margins-and-Frame-Padding/indentFolioParagraph.ck) |

<a id="scr-11"></a>

## Folio Text Columns (SCR-11)

| Capability | Example |
| --- | --- |
| SCR-11.01 | [setFolioColumnCount.ck](Folio-Text-Columns/setFolioColumnCount.ck) |
| SCR-11.02 | [sizeFolioColumns.ck](Folio-Text-Columns/sizeFolioColumns.ck) |
| SCR-11.03 | [spaceFolioColumns.ck](Folio-Text-Columns/spaceFolioColumns.ck) |
| SCR-11.04 | [flowTextAcrossFolioColumns.ck](Folio-Text-Columns/flowTextAcrossFolioColumns.ck) |

<a id="scr-12"></a>

## Folio Geometry and Baseline Grids (SCR-12)

| Capability | Example |
| --- | --- |
| SCR-12.01 | [makeFolioGeometryGrid.ck](Folio-Geometry-and-Baseline-Grids/makeFolioGeometryGrid.ck) |
| SCR-12.02 | [makeFolioTypeGrid.ck](Folio-Geometry-and-Baseline-Grids/makeFolioTypeGrid.ck) |
| SCR-12.03 | [snapFolioTextBaselines.ck](Folio-Geometry-and-Baseline-Grids/snapFolioTextBaselines.ck) |

<a id="scr-13"></a>

## Folio Guides and Snapping (SCR-13)

| Capability | Example |
| --- | --- |
| SCR-13.01 | [placeFolioGuide.ck](Folio-Guides-and-Snapping/placeFolioGuide.ck) |
| SCR-13.02 | [alignFolioObjectToGuide.ck](Folio-Guides-and-Snapping/alignFolioObjectToGuide.ck) |
| SCR-13.03 | [snapFolioCoordinate.ck](Folio-Guides-and-Snapping/snapFolioCoordinate.ck) |

<a id="scr-14"></a>

## Folio Alignment and Distribution (SCR-14)

| Capability | Example |
| --- | --- |
| SCR-14.01 | [centerFolioObject.ck](Folio-Alignment-and-Distribution/centerFolioObject.ck) |
| SCR-14.02 | [rightAlignFolioObject.ck](Folio-Alignment-and-Distribution/rightAlignFolioObject.ck) |
| SCR-14.03 | [distributeFolioObjects.ck](Folio-Alignment-and-Distribution/distributeFolioObjects.ck) |

<a id="scr-15"></a>

## Folio Frame and Image Fitting (SCR-15)

| Capability | Example |
| --- | --- |
| SCR-15.01 | [fitFolioFrameToImage.ck](Folio-Frame-and-Image-Fitting/fitFolioFrameToImage.ck) |
| SCR-15.02 | [fitFolioImageToFrame.ck](Folio-Frame-and-Image-Fitting/fitFolioImageToFrame.ck) |

<a id="scr-16"></a>

## Folio Font Management (SCR-16)

| Capability | Example |
| --- | --- |
| SCR-16.01 | [registerFolioFontFile.ck](Folio-Font-Management/registerFolioFontFile.ck) |
| SCR-16.02 | [listFolioFontFamilies.ck](Folio-Font-Management/listFolioFontFamilies.ck) |
| SCR-16.03 | [selectFolioFontFamily.ck](Folio-Font-Management/selectFolioFontFamily.ck) |
| SCR-16.04 | [inspectFolioFontFamily.ck](Folio-Font-Management/inspectFolioFontFamily.ck) |
| SCR-16.05 | [styleFolioFontVariant.ck](Folio-Font-Management/styleFolioFontVariant.ck) |

<a id="scr-17"></a>

## Folio Font Metrics (SCR-17)

| Capability | Example |
| --- | --- |
| SCR-17.01 | [measureFolioTextHeight.ck](Folio-Font-Metrics/measureFolioTextHeight.ck) |
| SCR-17.02 | [measureFolioFontAscent.ck](Folio-Font-Metrics/measureFolioFontAscent.ck) |
| SCR-17.03 | [measureFolioFontDescent.ck](Folio-Font-Metrics/measureFolioFontDescent.ck) |
| SCR-17.04 | [measureFolioTextWidth.ck](Folio-Font-Metrics/measureFolioTextWidth.ck) |
| SCR-17.05 | [measureFolioTextBaseline.ck](Folio-Font-Metrics/measureFolioTextBaseline.ck) |

<a id="scr-18"></a>

## Folio Character and Line Spacing (SCR-18)

| Capability | Example |
| --- | --- |
| SCR-18.01 | [setFolioKerning.ck](Folio-Character-and-Line-Spacing/setFolioKerning.ck) |
| SCR-18.02 | [trackFolioLetters.ck](Folio-Character-and-Line-Spacing/trackFolioLetters.ck) |
| SCR-18.03 | [setFolioLineSpacing.ck](Folio-Character-and-Line-Spacing/setFolioLineSpacing.ck) |
| SCR-18.04 | [spaceFolioWords.ck](Folio-Character-and-Line-Spacing/spaceFolioWords.ck) |

<a id="scr-19"></a>

## Folio Glyph Shaping (SCR-19)

| Capability | Example |
| --- | --- |
| SCR-19.01 | [shapeFolioLigatures.ck](Folio-Glyph-Shaping/shapeFolioLigatures.ck) |
| SCR-19.02 | [shapeFolioContextualAlternates.ck](Folio-Glyph-Shaping/shapeFolioContextualAlternates.ck) |
| SCR-19.03 | [shapeFolioSmallCaps.ck](Folio-Glyph-Shaping/shapeFolioSmallCaps.ck) |
| SCR-19.04 | [shapeFolioAlternateGlyphs.ck](Folio-Glyph-Shaping/shapeFolioAlternateGlyphs.ck) |

<a id="scr-20"></a>

## Folio Text Decorations (SCR-20)

| Capability | Example |
| --- | --- |
| SCR-20.01 | [raiseFolioSuperscript.ck](Folio-Text-Decorations/raiseFolioSuperscript.ck) |
| SCR-20.02 | [lowerFolioSubscript.ck](Folio-Text-Decorations/lowerFolioSubscript.ck) |
| SCR-20.03 | [underlineFolioGlyphs.ck](Folio-Text-Decorations/underlineFolioGlyphs.ck) |
| SCR-20.04 | [strikeFolioGlyphs.ck](Folio-Text-Decorations/strikeFolioGlyphs.ck) |
| SCR-20.05 | [outlineFolioGlyphs.ck](Folio-Text-Decorations/outlineFolioGlyphs.ck) |
| SCR-20.06 | [shadowFolioGlyphs.ck](Folio-Text-Decorations/shadowFolioGlyphs.ck) |

<a id="scr-21"></a>

## Folio Paragraph Formatting (SCR-21)

| Capability | Example |
| --- | --- |
| SCR-21.01 | [alignFolioParagraph.ck](Folio-Paragraph-Formatting/alignFolioParagraph.ck) |
| SCR-21.02 | [justifyFolioParagraph.ck](Folio-Paragraph-Formatting/justifyFolioParagraph.ck) |
| SCR-21.03 | [indentFolioFirstLine.ck](Folio-Paragraph-Formatting/indentFolioFirstLine.ck) |
| SCR-21.04 | [setFolioTabStops.ck](Folio-Paragraph-Formatting/setFolioTabStops.ck) |
| SCR-21.05 | [spaceFolioParagraphs.ck](Folio-Paragraph-Formatting/spaceFolioParagraphs.ck) |

<a id="scr-22"></a>

## Folio Text Hyphenation (SCR-22)

| Capability | Example |
| --- | --- |
| SCR-22.03 | [breakFolioWordAtSoftHyphen.ck](Folio-Text-Hyphenation/breakFolioWordAtSoftHyphen.ck) |

<a id="scr-23"></a>

## Folio Multilingual Text (SCR-23)

| Capability | Example |
| --- | --- |
| SCR-23.01 | [renderFolioUnicodeText.ck](Folio-Multilingual-Text/renderFolioUnicodeText.ck) |
| SCR-23.02 | [renderFolioBidirectionalText.ck](Folio-Multilingual-Text/renderFolioBidirectionalText.ck) |
| SCR-23.03 | [shapeFolioComplexScript.ck](Folio-Multilingual-Text/shapeFolioComplexScript.ck) |
| SCR-23.04 | [setFolioParagraphLanguage.ck](Folio-Multilingual-Text/setFolioParagraphLanguage.ck) |

<a id="scr-24"></a>

## Folio Text Flow (SCR-24)

| Capability | Example |
| --- | --- |
| SCR-24.01 | [continueTextInFolioFrame.ck](Folio-Text-Flow/continueTextInFolioFrame.ck) |
| SCR-24.02 | [continueTextOnFolioPage.ck](Folio-Text-Flow/continueTextOnFolioPage.ck) |

<a id="scr-25"></a>

## Folio Text Overflow (SCR-25)

| Capability | Example |
| --- | --- |
| SCR-25.01 | [detectFolioTextOverflow.ck](Folio-Text-Overflow/detectFolioTextOverflow.ck) |
| SCR-25.02 | [recoverFolioFlowSpace.ck](Folio-Text-Overflow/recoverFolioFlowSpace.ck) |

<a id="scr-26"></a>

## Folio Contour Text Wrapping (SCR-26)

| Capability | Example |
| --- | --- |
| SCR-26.01 | [wrapFolioTextAroundPolygon.ck](Folio-Contour-Text-Wrapping/wrapFolioTextAroundPolygon.ck) |

<a id="scr-27"></a>

## Folio Character Styles (SCR-27)

| Capability | Example |
| --- | --- |
| SCR-27.01 | [reuseFolioCharacterStyle.ck](Folio-Character-Styles/reuseFolioCharacterStyle.ck) |

<a id="scr-28"></a>

## Folio Paragraph Styles (SCR-28)

| Capability | Example |
| --- | --- |
| SCR-28.01 | [composeFolioParagraphStyle.ck](Folio-Paragraph-Styles/composeFolioParagraphStyle.ck) |
| SCR-28.02 | [inheritFolioParagraphStyle.ck](Folio-Paragraph-Styles/inheritFolioParagraphStyle.ck) |
| SCR-28.03 | [updateManyFolioParagraphs.ck](Folio-Paragraph-Styles/updateManyFolioParagraphs.ck) |

<a id="scr-29"></a>

## Folio Lists and Drop Caps (SCR-29)

| Capability | Example |
| --- | --- |
| SCR-29.01 | [numberFolioListItems.ck](Folio-Lists-and-Drop-Caps/numberFolioListItems.ck) |
| SCR-29.02 | [bulletFolioListItems.ck](Folio-Lists-and-Drop-Caps/bulletFolioListItems.ck) |
| SCR-29.03 | [nestFolioLists.ck](Folio-Lists-and-Drop-Caps/nestFolioLists.ck) |
| SCR-29.04 | [enlargeFolioInitial.ck](Folio-Lists-and-Drop-Caps/enlargeFolioInitial.ck) |

<a id="scr-30"></a>

## Folio Footnotes and Endnotes (SCR-30)

| Capability | Example |
| --- | --- |
| SCR-30.01 | [placeFolioFootnotes.ck](Folio-Footnotes-and-Endnotes/placeFolioFootnotes.ck) |
| SCR-30.02 | [assembleFolioEndnotes.ck](Folio-Footnotes-and-Endnotes/assembleFolioEndnotes.ck) |
| SCR-30.03 | [resolveFolioNoteReferences.ck](Folio-Footnotes-and-Endnotes/resolveFolioNoteReferences.ck) |
| SCR-30.04 | [renumberFolioNoteMarkers.ck](Folio-Footnotes-and-Endnotes/renumberFolioNoteMarkers.ck) |

<a id="scr-31"></a>

## Folio Table Structure (SCR-31)

| Capability | Example |
| --- | --- |
| SCR-31.01 | [countFolioTableRows.ck](Folio-Table-Structure/countFolioTableRows.ck) |
| SCR-31.02 | [countFolioTableColumns.ck](Folio-Table-Structure/countFolioTableColumns.ck) |
| SCR-31.03 | [editFolioTableCell.ck](Folio-Table-Structure/editFolioTableCell.ck) |
| SCR-31.04 | [insertFolioTableAxes.ck](Folio-Table-Structure/insertFolioTableAxes.ck) |
| SCR-31.05 | [deleteFolioTableAxes.ck](Folio-Table-Structure/deleteFolioTableAxes.ck) |

<a id="scr-32"></a>

## Folio Table Sizing (SCR-32)

| Capability | Example |
| --- | --- |
| SCR-32.01 | [weightFolioTableColumns.ck](Folio-Table-Sizing/weightFolioTableColumns.ck) |
| SCR-32.02 | [setFolioTableRowHeight.ck](Folio-Table-Sizing/setFolioTableRowHeight.ck) |
| SCR-32.03 | [distributeFolioTableCells.ck](Folio-Table-Sizing/distributeFolioTableCells.ck) |
| SCR-32.04 | [growFolioTableToContent.ck](Folio-Table-Sizing/growFolioTableToContent.ck) |

<a id="scr-33"></a>

## Folio Table Cell Spans (SCR-33)

| Capability | Example |
| --- | --- |
| SCR-33.01 | [spanFolioTableRows.ck](Folio-Table-Cell-Spans/spanFolioTableRows.ck) |
| SCR-33.02 | [spanFolioTableColumns.ck](Folio-Table-Cell-Spans/spanFolioTableColumns.ck) |
| SCR-33.03 | [splitFolioTableCell.ck](Folio-Table-Cell-Spans/splitFolioTableCell.ck) |

<a id="scr-34"></a>

## Folio Table Cell Formatting (SCR-34)

| Capability | Example |
| --- | --- |
| SCR-34.01 | [borderFolioTableCell.ck](Folio-Table-Cell-Formatting/borderFolioTableCell.ck) |
| SCR-34.02 | [backgroundFolioTableCell.ck](Folio-Table-Cell-Formatting/backgroundFolioTableCell.ck) |
| SCR-34.03 | [fillFolioTableCell.ck](Folio-Table-Cell-Formatting/fillFolioTableCell.ck) |
| SCR-34.04 | [padFolioTableCell.ck](Folio-Table-Cell-Formatting/padFolioTableCell.ck) |
| SCR-34.05 | [alignFolioTableCell.ck](Folio-Table-Cell-Formatting/alignFolioTableCell.ck) |

<a id="scr-35"></a>

## Folio Table Text (SCR-35)

| Capability | Example |
| --- | --- |
| SCR-35.01 | [styleFolioTableText.ck](Folio-Table-Text/styleFolioTableText.ck) |
| SCR-35.02 | [copyFolioFlowIntoCell.ck](Folio-Table-Text/copyFolioFlowIntoCell.ck) |

<a id="scr-36"></a>

## Folio Reusable Table Styles (SCR-36)

| Capability | Example |
| --- | --- |
| SCR-36.01 | [reuseFolioTableSettings.ck](Folio-Reusable-Table-Styles/reuseFolioTableSettings.ck) |
| SCR-36.02 | [reuseFolioCellSettings.ck](Folio-Reusable-Table-Styles/reuseFolioCellSettings.ck) |

<a id="scr-44"></a>

## Folio Image Linking and Embedding (SCR-44)

| Capability | Example |
| --- | --- |
| SCR-44.01 | [embedFolioImage.ck](Folio-Image-Linking-and-Embedding/embedFolioImage.ck) |
| SCR-44.02 | [refreshLinkedFolioImage.ck](Folio-Image-Linking-and-Embedding/refreshLinkedFolioImage.ck) |

<a id="scr-45"></a>

## Folio Image Positioning and Cropping (SCR-45)

| Capability | Example |
| --- | --- |
| SCR-45.01 | [scaleFolioImageToFrame.ck](Folio-Image-Positioning-and-Cropping/scaleFolioImageToFrame.ck) |
| SCR-45.02 | [cropFolioImageCopy.ck](Folio-Image-Positioning-and-Cropping/cropFolioImageCopy.ck) |
| SCR-45.03 | [centerFolioImageWithinFrame.ck](Folio-Image-Positioning-and-Cropping/centerFolioImageWithinFrame.ck) |
| SCR-45.04 | [preserveFolioImageAspectRatio.ck](Folio-Image-Positioning-and-Cropping/preserveFolioImageAspectRatio.ck) |

<a id="scr-47"></a>

## Folio Image Clipping and Masks (SCR-47)

| Capability | Example |
| --- | --- |
| SCR-47.01 | [clipFolioImageToVectorPath.ck](Folio-Image-Clipping-and-Masks/clipFolioImageToVectorPath.ck) |
| SCR-47.02 | [maskFolioImageAlpha.ck](Folio-Image-Clipping-and-Masks/maskFolioImageAlpha.ck) |
| SCR-47.03 | [setFolioImageFrameShape.ck](Folio-Image-Clipping-and-Masks/setFolioImageFrameShape.ck) |

<a id="scr-50"></a>

## Folio RGB and HSV Colors (SCR-50)

| Capability | Example |
| --- | --- |
| SCR-50.01 | [packFolioRgbColor.ck](Folio-RGB-and-HSV-Colors/packFolioRgbColor.ck) |
| SCR-50.02 | [convertFolioHsvToRgb.ck](Folio-RGB-and-HSV-Colors/convertFolioHsvToRgb.ck) |

<a id="scr-51"></a>

## Folio CMYK Colors (SCR-51)

| Capability | Example |
| --- | --- |
| SCR-51.01 | [representFolioCmyk.ck](Folio-CMYK-Colors/representFolioCmyk.ck) |
| SCR-51.02 | [convertFolioCmykToRgb.ck](Folio-CMYK-Colors/convertFolioCmykToRgb.ck) |

<a id="scr-52"></a>

## Folio Spot Colors (SCR-52)

| Capability | Example |
| --- | --- |
| SCR-52.01 | [nameFolioSpotSwatch.ck](Folio-Spot-Colors/nameFolioSpotSwatch.ck) |

<a id="scr-56"></a>

## Folio Color Swatches (SCR-56)

| Capability | Example |
| --- | --- |
| SCR-56.01 | [resolveFolioNamedColor.ck](Folio-Color-Swatches/resolveFolioNamedColor.ck) |
| SCR-56.02 | [manageFolioSwatches.ck](Folio-Color-Swatches/manageFolioSwatches.ck) |
| SCR-56.03 | [importFolioSwatches.ck](Folio-Color-Swatches/importFolioSwatches.ck) |
| SCR-56.04 | [reuseFolioSwatches.ck](Folio-Color-Swatches/reuseFolioSwatches.ck) |

<a id="scr-64"></a>

## Folio PDF Export (SCR-64)

| Capability | Example |
| --- | --- |
| SCR-64.01 | [exportCompletePdf.ck](Folio-PDF-Export/exportCompletePdf.ck) |
| SCR-64.02 | [exportPartialPdf.ck](Folio-PDF-Export/exportPartialPdf.ck) |
| SCR-64.03 | [exportPdfPageRange.ck](Folio-PDF-Export/exportPdfPageRange.ck) |

<a id="scr-66"></a>

## PDF Font Embedding and Outlines (SCR-66)

| Capability | Example |
| --- | --- |
| SCR-66.01 | [embedPdfFont.ck](PDF-Font-Embedding-and-Outlines/embedPdfFont.ck) |
| SCR-66.02 | [subsetPdfFont.ck](PDF-Font-Embedding-and-Outlines/subsetPdfFont.ck) |
| SCR-66.03 | [outlinePdfText.ck](PDF-Font-Embedding-and-Outlines/outlinePdfText.ck) |

<a id="scr-67"></a>

## PDF Compression and Image Settings (SCR-67)

| Capability | Example |
| --- | --- |
| SCR-67.01 | [compressPdfStreams.ck](PDF-Compression-and-Image-Settings/compressPdfStreams.ck) |
| SCR-67.02 | [resamplePdfImage.ck](PDF-Compression-and-Image-Settings/resamplePdfImage.ck) |
| SCR-67.03 | [choosePdfImageFilter.ck](PDF-Compression-and-Image-Settings/choosePdfImageFilter.ck) |
| SCR-67.04 | [limitPdfOutputSize.ck](PDF-Compression-and-Image-Settings/limitPdfOutputSize.ck) |

<a id="scr-68"></a>

## PDF Bookmarks and Links (SCR-68)

| Capability | Example |
| --- | --- |
| SCR-68.01 | [bookmarkPdfPages.ck](PDF-Bookmarks-and-Links/bookmarkPdfPages.ck) |
| SCR-68.02 | [linkPdfPages.ck](PDF-Bookmarks-and-Links/linkPdfPages.ck) |
| SCR-68.03 | [linkPdfExternalUri.ck](PDF-Bookmarks-and-Links/linkPdfExternalUri.ck) |

<a id="scr-71"></a>

## Folio Contents and Subject Index (SCR-71)

| Capability | Example |
| --- | --- |
| SCR-71.01 | [buildFolioContents.ck](Folio-Contents-and-Subject-Index/buildFolioContents.ck) |
| SCR-71.02 | [buildFolioSubjectIndex.ck](Folio-Contents-and-Subject-Index/buildFolioSubjectIndex.ck) |

<a id="scr-72"></a>

## Folio Numbering and References (SCR-72)

| Capability | Example |
| --- | --- |
| SCR-72.01 | [numberFolioPages.ck](Folio-Numbering-and-References/numberFolioPages.ck) |
| SCR-72.02 | [numberFolioSections.ck](Folio-Numbering-and-References/numberFolioSections.ck) |
| SCR-72.03 | [updateFolioPageReference.ck](Folio-Numbering-and-References/updateFolioPageReference.ck) |

<a id="scr-73"></a>

## Folio Barcodes and QR Codes (SCR-73)

| Capability | Example |
| --- | --- |
| SCR-73.01 | [drawCode39Barcode.ck](Folio-Barcodes-and-QR-Codes/drawCode39Barcode.ck) |
| SCR-73.02 | [drawQrCode.ck](Folio-Barcodes-and-QR-Codes/drawQrCode.ck) |

<a id="scr-76"></a>

## Folio Charts and Diagrams (SCR-76)

| Capability | Example |
| --- | --- |
| SCR-76.01 | [drawFolioStructureDiagram.ck](Folio-Charts-and-Diagrams/drawFolioStructureDiagram.ck) |
| SCR-76.02 | [drawFolioBarChart.ck](Folio-Charts-and-Diagrams/drawFolioBarChart.ck) |

<a id="scr-83"></a>

## Folio Reusable Compositions (SCR-83)

| Capability | Example |
| --- | --- |
| SCR-83.03 | [reuseFolioComposition.ck](Folio-Reusable-Compositions/reuseFolioComposition.ck) |

<a id="scr-84"></a>

## Folio Reusable Palette Colors (SCR-84)

| Capability | Example |
| --- | --- |
| SCR-84.02 | [reuseFolioPaletteColor.ck](Folio-Reusable-Palette-Colors/reuseFolioPaletteColor.ck) |

<a id="scr-85"></a>

## Folio Structured Data Generation (SCR-85)

| Capability | Example |
| --- | --- |
| SCR-85.01 | [makeFolioFromStructuredRows.ck](Folio-Structured-Data-Generation/makeFolioFromStructuredRows.ck) |

<a id="scr-86"></a>

## Folio Batch Export (SCR-86)

| Capability | Example |
| --- | --- |
| SCR-86.01 | [exportFolioBatch.ck](Folio-Batch-Export/exportFolioBatch.ck) |
| SCR-86.02 | [exportFolioInTwoFormats.ck](Folio-Batch-Export/exportFolioInTwoFormats.ck) |

<a id="scr-87"></a>

## Folio Backup and Recovery (SCR-87)

| Capability | Example |
| --- | --- |
| SCR-87.03 | [backupNativeFolio.ck](Folio-Backup-and-Recovery/backupNativeFolio.ck) |
| SCR-87.04 | [restoreNativeFolio.ck](Folio-Backup-and-Recovery/restoreNativeFolio.ck) |

<a id="scr-88"></a>

## Folio Structure and Resource Validation (SCR-88)

| Capability | Example |
| --- | --- |
| SCR-88.01 | [checkFolioResourceFiles.ck](Folio-Structure-and-Resource-Validation/checkFolioResourceFiles.ck) |
| SCR-88.02 | [checkFolioStructure.ck](Folio-Structure-and-Resource-Validation/checkFolioStructure.ck) |
| SCR-88.03 | [validateFolioBeforePublication.ck](Folio-Structure-and-Resource-Validation/validateFolioBeforePublication.ck) |
