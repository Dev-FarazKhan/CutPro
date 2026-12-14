# CutPro editor verification matrix

## Visual reference and functionality comparison

| Reference | CutPro behavior checked | Open verification or gap |
|---|---|---|
| Recording 1, 0:22 and 1:43–4:43 | Light project browser, neutral editor, fixed playhead, compact playback, existing crop and transform controls | Complete mobile button audit and interaction latency |
| Recording 2, 0:33, 1:52, 3:00 and 4:24–4:40 | Real speech language selector, captions progress, word highlighting, separate audio and caption rows, caption preset thumbnails | Independent English and Urdu handset recognition and synchronization, complete text effects and animation durations |
| Recording 3, 0:08, 1:00, 2:17, 3:09 and 4:40 | Resolution, frame rate and quality. Overlay and source picker. Crop, filters, adjustments, masks and keyframes remain on their existing paths | Real Gallery acceptance, independent effect and filter ranges, video gaps, full control audit |
| Latest recording, 0:05 and 2:00 | Light portrait grid, search, categories, real posters, recent and favorite views, editable original templates | Full two-slot device workflow and export timings |
| Latest recording, 2:30–3:10 | Direct preview selection and resize handle, taller lanes and contextual tools | Physical pinch accuracy, frame pacing and parity with export |
| Latest recording, 3:35–5:20 | Caption setup, language, progress, manual list, scoped deletion and template application. FFmpeg verifies three template looks and the cue window | Android capture of refined caption panels, batch delete and template acceptance |
| Latest recording, 6:10 onward | Existing light Projects and Profile with current authentication flows | Profile/settings audit and revised secondary settings remaining |
| Android package | CutPro monogram in adaptive and legacy launcher resources and splash | Physical launcher drawer screenshot and cache behavior |


## Direct editing verification

| Workflow | Evidence | Remaining acceptance |
|---|---|---|
| Timeline item positioning and trims | Range-placement tests and editor widget test with feedback, commit, autosave and undo | Audio, caption and overlay gestures on the phone, track lock and edge-scroll acceptance |
| Canvas transforms | Text and overlay use local gesture state, and the canvas widget regression verifies movement before commit | Two-finger gestures on Android, exact export comparison and frame-time profiling |
| Independent effect and filter intervals | Existing project and clip-wide controls | Independent ranges, handles and a complete contextual lane remain open |


## Template source ranges and clip replacement

| Workflow | Source and access | Current evidence | Remaining acceptance |
|---|---|---|---|
| Template source range | Templates → Use template → Slots | JSON round-trip tests preserve the source start and slot duration | Android range controls, thumbnails, project reopen and Gallery frames |
| Replace and missing-video recovery | Editor → Edit → Replace | Regression protects timing, speed, transitions and keyframes while changing the source | Android clip selection, project repair, undo and redo |
| Scale-only video animation | Video keyframe or editable template | FFmpeg pixel regression and Android native filter benchmark | In-app preview, final Gallery export and measured end-to-end latency |


## Current build

Use the reference-sampled neutral editor and light hubs. Blue-build screenshots are historical. The user requested one manual acceptance round after the candidate is ready.


| Workflow | Source and access | Current evidence | Remaining acceptance |
|---|---|---|---|
| Compact workspace, blue theme, resolution and ratio | Editor header and toolbar, theme.dart | Portrait layout, transport and clip-trim widget coverage | New physical screenshots and small-device landscape coverage |
| Video trim, split, reorder, duplicate, crop, speed, freeze, reverse | Filmstrip and contextual tools | Existing timeline, render and autosave regression tests | Combined handset edits and Gallery verification |
| Caption text and timing | Captions toolbar, Caption List, Timing, selected timeline cue | Millisecond validation, existing review model and undo/redo | Gesture, preview and Gallery parity with real English and Urdu speech |
| Template playback and rendering | Templates, editor Play, fullscreen | Bundled previews, editable recipes and live playback path | Compare exact two-video Android render stages, media and Gallery timings |
| Audio, overlays, filters and transitions | Respective editor categories | Existing FFmpeg and state regression coverage | Independently verify each control and combined edit on the phone |
| Login, Projects, Import, Account and Export | Existing navigation with shared blue palette | Existing architecture and persistence retained | Full compact UI and runtime parity audit |
| Experimental AI | Existing applicable code retained | No new development | Intentionally deferred |
