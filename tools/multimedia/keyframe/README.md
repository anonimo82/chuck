# KeyframeIO

Shared scalar automation foundation for offline multimedia. No additional native library required.

```chuck
@import "KeyframeIO";
<<< KeyframeIO.interpolate(0.0, 100.0, 0.25, "smooth") >>>;
<<< KeyframeIO.valueAt("curve.tsv", 2.5) >>>;
```

Each whitespace-separated row in a curve file is time in seconds, scalar value, outgoing interpolation mode. Example:

```text
0 10 linear
2 30 smooth
4 50 step
6 70 linear
```

Modes: step (hold until next key), linear, smooth (smoothstep), easeIn (quadratic), easeOut (quadratic). Each key specifies its outgoing segment; the final mode is parsed but unused. Outside the curve, the nearest endpoint is held. interpolate clamps fraction to [0,1]. Times must be finite, nonnegative, strictly increasing and at most 1e12 seconds. Values must be finite. Maximum 100000 keys and 8 MiB input; LF/CRLF and comments starting with # supported. valid returns 1/0, count returns -1 on error, valueAt/interpolate return NaN on error. File queries reparse each call: not intended for real-time audio. Native consumers can load once and sample in memory using keyframe.h (binary search). This PR does not yet animate any other module, write curves or support multidimensional/quaternion interpolation. Twenty-four numerical and validation smoke checks await execution.

## Persistent curves

```chuck
@import "KeyframeIO";
KeyframeCurve curve;
curve.add(0.0, 0.0, "linear");
curve.add(2.0, 1.0, "smooth");
now => time start;
repeat(120) {
    <<< curve.valueAt((now-start)/second) >>>;
    (second/60) => now;
}
```

Each object owns its independent native curve. load(path) replaces the contents only on success; add(timeSeconds,value,mode) appends in strictly increasing time order; set(index,timeSeconds,value,mode) edits a key without violating order; remove(index) deletes one; clear() removes all; count() returns the number of keys; valueAt(timeSeconds) samples in memory without allocation or file reads. Empty curves and nonfinite query times return NaN; invalid edits return 0 without changing the curve. The destructor releases native storage. No cross-thread synchronization is provided. Editing and file loading can allocate or block; do not perform them in real-time audio callbacks. Static KeyframeIO methods and existing offline media functions remain compatible.

Future media objects will accept ordinary numerical parameters rather than requiring curves or manifests, so ChucK can control them using any numerical source. This PR provides the persistent curve foundation only; incremental media APIs remain future work.

## Advanced editing (F02.01)

insert(timeSeconds,keyValue,mode) inserts in chronological order, duplicateKey(keyIndex,timeSeconds) copies a key and its outgoing mode, moveKey(keyIndex,timeSeconds) reorders without changing its value or mode. Duplicate times are rejected; moving to the same time succeeds without change. keyTime/keyValue return NaN for invalid indices; keyMode returns -1 on invalid index, otherwise 0=step, 1=linear, 2=smooth, 3=easeIn, 4=easeOut. copyFrom(sourceCurve) replaces contents with an independent copy, including empty curves; self-copy succeeds. Existing add/set ordering rules remain unchanged. GLX-14.01–05 scalar editing foundation; other domain adapters and full family certification remain pending. Group keyframe-advanced: 40 checks, native validation pending.

## Temporal Bezier easing (F02.02)

KeyframeIO.interpolateBezier(fromValue,toValue,fraction,x1,y1,x2,y2) solves normalized cubic time via bisection; finite x in [0,1], finite y within +/-1e6, overshoot allowed, fraction clamped, invalid inputs return NaN. KeyframeCurve.setHandle(keyIndex,handleSide,controlX,controlY), clearHandle, handleActive and handleCoordinate(keyIndex,handleSide,coordinateAxis) expose independent incoming (side 0) and outgoing (side 1) handles in segment-normalized coordinates. Axis 0=x, 1=y. If either handle is active, Bezier overrides the segment's legacy mode; missing side uses its linear control point (1/3 or 2/3). Clearing both restores the original mode. Handles follow keys on move/duplicate/copy/set; existing TSV load format remains unchanged and cannot store handles. GLX-15.06/.07/.08 foundation; other adapters pending. Group keyframe-bezier: 36 checks, native validation pending.

## Scalar control adapters (F02.03)

MediaControl, exposed by KeyframeIO, accepts ordinary scalar values from ChucK functions, oscillators, envelopes, MIDI events, analysis results and KeyframeCurve. mapRange(inputValue,inputLow,inputHigh,outputLow,outputHigh,clampInput) maps an increasing finite input interval to an arbitrary finite output interval, optionally clamping (1) or extrapolating (0). quantize(inputValue,stepSize,gridOrigin) rounds to the nearest grid point, ties away from zero relative to origin. thresholdGate(inputValue,thresholdValue) returns 0/1 (inclusive threshold), -1 on invalid input; selectValue(gateState,offValue,onValue) selects a finite value for a binary gate. Invalid floating results return NaN. No scheduler, oscillator duplication, MIDI acquisition or automatic parameter binding; use native ChucK sources and explicit calls. R5.05/DEC-024 shared control foundation, ARD-32.02/.03 and GIM-35.05 partial numerical support. Group keyframe-controls: 31 checks, native validation pending.

## Offline envelopes and local time (F02.04)

MediaControl.adsrAt(timeSeconds,attackSeconds,decaySeconds,sustainLevel,releaseSeconds,releaseAtSeconds) evaluates a single gate starting at local time zero, with linear attack, decay and release, sustain in [0,1], finite nonnegative durations and explicit gate-off time. Release starts at the value reached at gate-off, even during attack or decay. Zero-duration phases skip immediately, negative query times and completed release return zero. Invalid arguments return NaN. This stateless random-access evaluator is intended for offline and arbitrary-order sampling; native ChucK ADSR remains the stateful realtime solution. MediaControl.localTime(timeSeconds,originSeconds,playbackRate,offsetSeconds) computes (time-origin)*rate+offset, including reverse and freeze, without clamping. Compose with KeyframeCurve and scalar adapters; explicit binding only. DEC-024/R5.05, AUD-12 and ARD-32.03 partial shared foundation, not additional canonical IDs. Group keyframe-envelope: 30 checks, native validation pending.

## Multicomponent curves (F02.05)

KeyframeMultiCurve.configure(dimensionCount) resets the container to 1–64 empty channels; dimensions() reports its size. setChannel(index,sourceCurve) stores an independent copy of a nonempty KeyframeCurve, including interpolation handles. getChannel(index,targetCurve) copies a populated channel into an existing curve. clearChannel(index) empties that channel. sample(timeSeconds,outputValues) samples all channels at the same instant into a caller-owned float array of exactly the configured dimension; invalid/empty channels fail before writing outputs. channelValueAt(index,timeSeconds) samples one channel or returns NaN. Channels retain independent time grids and interpolation modes, including endpoint holds. Suitable for numerical XY/XYZ, RGBA or other component tuples with caller-defined units/ranges. No implicit color-space conversions, angle wrapping, quaternion interpolation, skeletal animation or automatic binding; those require domain-specific semantics. R5.05/DEC-024 shared foundation. Group keyframe-multicomponent: 52 checks, native validation pending.

## Motion paths (F02.06)

KeyframeMotionPath.setPoints(dimensionCount,points) copies a flattened 2D or 3D polyline with 2–100000 finite vertices and precomputes cumulative Euclidean lengths. Invalid replacements leave the previous path intact. pointCount() and length() report vertex count and total length (NaN before initialization). sample(progress,distanceMode,outputValues) clamps finite progress to [0,1], with mode 0 allocating equal progress to each segment, or mode 1 allocating progress by arc length; output must have exactly the configured dimensions. Zero-length segments are supported, including a fully stationary path. Use KeyframeCurve or MediaControl to drive progress explicitly. No automatic attachment to domain objects; curved paths can be discretized by callers, with approximation error dependent on sampling density. GLX-17.01–03 numerical trajectory foundation; GLX-16 topology/morphing remains separate. Group keyframe-motion-path: 52 checks, native validation pending.

## Temporal sequences (F02.07)

KeyframeSequence.add(start,duration,offset,rate) appends a temporal instance and returns its zero-based index (-1 on failure). set(index,start,duration,offset,rate) replaces an instance, duplicate(index,start) appends a copy with a new start, remove(index) deletes and shifts subsequent indices. count(), duration() (maximum end time, zero if empty), clear(), active(index,time) and localTime(index,time) provide explicit random-access evaluation. Intervals are half-open [start,start+duration), start nonnegative, duration positive, all arguments finite; negative and zero playback rates supported. localTime returns NaN outside active intervals. Maximum 100000 instances. Overlapping instances are independent; caller selects or combines their outputs and explicitly evaluates shared KeyframeCurve/MultiCurve/paths. Nested time mappings can be composed by the caller; no owned scene graph, automatic rendering, shared object propagation or scheduler. Partial GLX-18.01/.03–.05 and GLX-19.01–06 temporal foundation, not full scene composition certification. Group keyframe-sequence: 47 checks, native validation pending.

## F02 integration checkpoint

The integration group covers explicit composition of temporal instances, custom easing, distance-based motion paths, independent multichannel snapshots, offline envelopes, scalar adapters and failure without output mutation. 46 integration checks; eight F02 groups total 334 declared checks. Native build and Local validation required before certification. This foundation does not certify complete domain-specific animation or automation families: topology-compatible morphing, scene composition and shared-object propagation, persistent custom handles, domain adapters (including audio/MIDI automation and color/rotation semantics), and batch integration remain to be reconciled with the canonical inventory. No new dependencies or GitHub Actions.
