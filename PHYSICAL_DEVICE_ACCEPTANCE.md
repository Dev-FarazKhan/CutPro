# CutPro physical-device acceptance checklist

## Caption and branding checks

- Confirm the CutPro monogram and label in the Android launcher. Open a saved project and confirm the new icon after an in-place update.
- Generate two caption batches and add a manual cue. Delete one cue, select multiple cues, then delete a generated group. Verify undo, redo, reopen and the exported cue boundaries.
- Apply Clean White, Yellow Highlight and Podcast Bold, enlarge and reduce a cue with pinch and the corner handle, then compare on-device preview and Gallery playback. Repeat with Urdu and confirm word boundaries and right-to-left rendering.
- Use two source videos in an original template. Measure import, preview, final render and Gallery publication at matching settings. Profile gesture latency separately.


## Direct gesture acceptance

- Select and drag text, a corrected caption, a music or voiceover clip and a visual overlay. Watch the range follow the finger. Test edge scrolling, snapping, both duration handles, undo, redo and reopening the draft.
- Drag text and a sticker or image in the preview. Test two-finger resize and rotation, then compare the saved position and exported frame. Check caption timing on the edited timeline and the actual Gallery playback.
- Profile a representative project on the handset during drag, trim, scroll, zoom and seeking. Record frame timings and slow frames. Run the complete two-video template workflow and record actual Gallery export duration using the prior source files and resolution.


## Template slot and recovery acceptance

- In two templates with visibly distinct grading and motion, select source ranges that start away from zero. Confirm slot order and thumbnail changes, scrub each selected source window and reopen the resulting project.
- Select a video clip and use Replace. Verify the source changes while the clip duration, transition, speed and keyframes are preserved. Verify undo, redo and reopening. Use a disposable project to check that a missing source can be replaced without losing other edits.
- Compare ordinary playback, fullscreen rendered preview and 480p/720p Gallery files. Record timing for each export stage using the same footage and settings as the failing case. The standalone Android zoom benchmark cannot establish end-to-end timing.


## Current build

Use the reference-sampled neutral editor and light hubs. Blue-build screenshots are historical. The user requested one manual acceptance round after the candidate is ready.


## Dark-blue editor and manual caption timing

- Check the editor at both small and typical portrait dimensions. Compare against the supplied reference proportions. Confirm the preview fits portrait and landscape footage without unexpected clipping.
- Play the two-video template immediately, verify the live cut and keyframe timing, then compare fullscreen edited preview and 480p/720p 30 fps Gallery exports. Capture stage times against the same prior project and selected settings.
- Select an English or Urdu caption from Caption List, change 5.000–7.500 to 5.500–8.000, drag the middle and both edges, then save, undo, redo, reopen and compare the saved file to the speech.


## Device retest after multilingual and template repairs

- Test Cinematic Travel Reel, Product Showcase and Modern YouTube Intro. Time the built-in preview, verify that it opens as a bundled file, and then apply the template using real videos. Confirm that each editable title, transition and camera movement survives save, reopen and export.
- Reproduce the previous two-clip export at 480p and 720p, both 30 fps. Capture the reported stage timings, media properties, RAM and final Gallery file. Compare the whole process with the previous build where feasible.
- Use independent reference transcripts for English and Pakistani Urdu and a genuine mixed conversation. Include speech with pauses, accents and background noise. Record WER/CER, matched-word and phrase timing error, processing duration and sampled device memory. Report Urdu lyrics separately.
- Test manual language selection and automatic detection, review complete RTL and LTR phrases, highlight a complete word, and compare foreground playback and actual Gallery output. Check timing and spelling independently. Repeat Generate, Cancel, retry and Replace overlaps.


## December 11 caption and handset verification

| Check | Evidence |
|---|---|
| Download crash repaired | The crash was reproduced on the phone and isolated to Kotlin Unit in the Flutter method-channel reply. Same-signature repair installed in place. |
| Repeated generation and editable RTL review | Two phone captures showed the six editable timed Urdu fields on the 30.9-second project after the fix. Captured fields establish reachability and displayed direction. Editing an applied project still needs hands-on verification. |
| Engine timing and cancellation | Exact optimized ARM64 library was run against public English and Urdu fixtures on the phone. Base's sample improved from 119.9 to 4.4 seconds without changing decoded bytes. Cancellation produced no data, and the following repeat succeeded. |
| Timeline words and voice synchronization | English test returned 22 word intervals, including one estimate marked in the result and surfaced by the review code. Urdu returned 41 native intervals. Phone playback with applied animated captions and independent audio-frame alignment remain pending. |
| Approved visual layout and controls | Actual Studio and review captures compared against all 13 approved mocks. Import grid, caption-on-canvas styling, richer preview and export sequence still differ from the designs. See implementation report. |
| Gallery artifact and cue timing | The 30.934-second Urdu project appeared in the CutPro Gallery album and decoded fully as 480 × 854 H.264 at 30 fps with AAC. Magenta RTL captions changed on exported frames at 13.033, 17.533 and 27.033 seconds, one frame after the displayed cue boundaries due to the stream timestamp offset. |
| Playback smoothness | The preview displayed a changed frame after playback interaction. Android returned no usable surface timing trace and only eight host view draws. These data cannot measure video cadence or Flutter raster smoothness. |
| Foreground Base retry | The tester cancelled and retried the full-timeline Urdu job on the optimized APK. The Android capture shows the 87% indicator, six to seven seconds elapsed, and 13 editable right-to-left timed cues when finished. |
| Repeat apply | The tester confirmed replacement on the handset. FFmpeg decoded the subsequent Gallery file, and the tester flagged spoken-voice alignment. |
| Acoustic retiming | The new handset library responds to a deliberate 1.20-second English audio shift with 0 ms median and 40 ms maximum error for 20 independently timed starts. On the reported Urdu audio, the first timed group moves from the opening to 1.48 seconds. Verify by listening on the revised Android build. |

## Approved palette and runtime checkpoints

- [x] First APK updated in place on the Android handset with the existing package identity.
- [x] First handset build displays the Auto Captions entry and setup fields.
- [x] Known Urdu QA media exists in Movies and is indexed by Android.
- [x] Android Urdu generation, timed review, Magenta application and Gallery output on the crash-repair build.
- [x] Optimized Base full-timeline Urdu Cancel, retry, measurable native progress in the UI and new Review captions result.
- [x] Replace overlapping generated captions in the Android review and decode the replacement Gallery file.
- [ ] Regenerate with word timing enabled, correct a cue using its clock, and compare its playback to the voice in the editor and new Gallery export. Reopen the project and verify the timestamp persisted.
- [ ] Verify Small model memory fallback.
- [ ] Compare the approved-gradient home, editor, captions and export on the handset and capture corresponding after screenshots.
- [ ] Try both direct crop edges and timeline trim handles, play the edited preview twice, and compare Gallery export with the preview.
- [ ] Run a repeatable cold/warm Flutter profile sequence. Capture UI and raster frame percentiles, memory and draw latency before drawing a performance conclusion.

## First corrective build acceptance

The in-place first repair installation passed. The phone was locked during the subsequent interaction check, so the workflows below remain pending.

| Case | Physical baseline | Acceptance of first repair |
|---|---|---|
| Authentication and workspace colors | Original Sign In captured directly on the handset. Old editor and home colors visible in supplied recording. | Pending live check of exact accents, labels and contrast. |
| Project creation and media import | Existing device recording shows the two-step import and provider switching. | Pending a new test project from the licensed QA MP4, order and cancellation. |
| Timeline and direct editing | Original recording shows split, duplicate, manual text movement and crop dialog. | Pending trim, split, delete, reorder, undo/redo, reopening and comparing timestamps. |
| Auto Captions | Original recording shows the cramped caption workspace. | Pending actual English and Pakistani Urdu, full timeline and selected clip, model progress/retry, cancellation, review, style, RTL and save. |
| Audio and advanced controls | Original recording demonstrates an empty device audio picker, static parameter dialogs and blocking preview. | Pending on-device diagnosis with known input and profiling. |
| Export | Original recording ends with the extra Export settings entry. | Pending real rendered playback, cancellation, Gallery publication and verification of the saved media. |

Use a disposable project and an in-place update signed with the existing engineering certificate. Save paired editor, caption and export screenshots using the same project and playhead. Profile the same sequence before and after any playback change. Record device display, Flutter build mode, interaction sequence, VSYNC budget, Flutter UI and raster percentiles, peak app memory, input-to-visible latency and FFmpeg duration. Keep Android host-view frame diagnostics separate from Flutter raster results. Measure WER for English and Urdu independently and retain the transcript normalization and timing samples. The local Urdu FLEURS fixture is for runtime smoke testing and does not establish general recognition accuracy.

This checklist records the remaining Android runtime verification for the accompanying engineering APK. Record the phone model, Android version, storage available, build hash, and result for each item.

## Project compatibility and editing

- [ ] Open an existing project using the approved test installation. Verify its media, captions, tracks, and saved settings still load. Sign in with an authorized test account.
- [ ] Create a fixture with two distinct clips, different tones or spoken lines in each, and known durations. Add cross dissolve, slide, zoom, wipe, and blur one at a time. For each, compare the overlap in rendered preview and Gallery output and verify the audio crosses over in the same window.
- [ ] Configure a freeze of 3.25 seconds. Compare the chosen frame and hold duration in preview and export. Also check a short reverse, a crop, a keyframed transform, and a stepped speed change.
- [ ] Drag the timeline and pinch or use the available zoom controls as applicable. Verify the displayed position and image match the centered playhead, that source thumbnails and waveforms load, and that tapping a clip still selects it.
- [ ] Review detected silence in a spoken clip. Clear one candidate, shorten another range, remove the selected interval, and verify the retained speech and pinned overlay timing. Test undo, redo, save, and reopen.
- [ ] Test imported music, overlapping tracks, voiceover permissions, fades, and ducking. Check both preview and exported audio around a cut.
- [ ] Import a UTF-8 English and Urdu SRT fixture, apply styles and animation, and compare visual glyph shaping and caption timing in preview and output. Verify an imported TTF or OTF appears after reopening.

## Export and recovery

- [ ] Export at 720p/30 fps with a target bitrate. Repeat at 1080p/60 fps with automatic bitrate. Open each file from the CutPro Gallery album and check resolution, frame rate, total duration, audio and timed overlays.
- [ ] Cancel a longer export during clip rendering and during transition assembly. Confirm progress stops, no partial file appears in the Gallery, the timeline stays editable, and a retry succeeds.
- [ ] Exercise Gallery permission handling on the handset. Confirm the app reports a retained private output when system publication fails and accurately reports success when the video appears in the album.
- [ ] Lock the screen or background the app during preview and export on a disposable test project. Record cancellation/completion behavior, any sync drift, excessive heat, memory pressure, or crashes.
- [ ] Reopen a project after app restart and verify autosave restoration. On a disposable project, test deliberate low-storage or missing-media errors and confirm that success is never reported for a failed render.

## Offline AI on Android

- [ ] Download and cancel the optional speech model. Retry successfully, enable airplane mode, and generate English and Urdu captions from forward clips. Compare timings with speech, edit a line, reopen the project, and compare animated captions in rendered preview and Gallery export.
- [ ] Try the still person cutout and person crop on portrait and landscape photos. Compare edges and saved transparency through export. Test a still with no person and a low-memory device if available.
- [ ] Create a short person cutout from video and layer it over a contrasting clip. Compare timing and transparency after reopening and in the Gallery export. Cancel analysis and confirm it leaves the current timeline intact.
- [ ] Record handset model, Android version, RAM, cold and warm processing times, and any heat or memory-related failure.

## Extended offline editing acceptance

- [ ] Build a project with two clips, an overlapped transition, a muted section and separate narration. Generate full-timeline captions after downloading the model, then enable airplane mode and rerun. Check transcription across a timeline with more than two minutes of audio. Check text editing, undo, redo, save and reopen.
- [ ] Compare Base and Small on the same Urdu recording if the handset meets the free-memory requirement. Review words around timeline seams, Urdu shaping and export timing. Cancel during download and transcription, then retry.
- [ ] Cut out a person from a 20–30 second clip. Verify the transparent result during rendered preview and after Gallery export. Compare a fast passage, no-person frames and high-detail edges. Copy and reopen the saved project on the same device.
- [ ] Smart Reframe a moving person from landscape to portrait and check both ends of the crop. Apply Follow Person to a sticker and drag its offset. Compare the editing position with rendered preview and export. Review a second person entering frame.
- [ ] Apply AI voice cleanup to a noisy voiceover and compare its dry and wet settings. Add two volume keyframes, reopen the editor and listen across the ramp and track fades.
- [ ] Reverse a clip longer than five seconds with distinct spoken words and frames. Check duration and picture/sound order across the joins. On a disposable project, exercise cancellation on a 60-second clip.
- [ ] Test all six blend modes with a half-opacity image, a feathered mask and a moving overlay. Compare the rendered preview and the Gallery export.
- [ ] Pinch to zoom at a known playhead time, then drag and snap to a clip boundary. Check timeline navigation on portrait and landscape screens and test each caption style.

## Professional editor on Android

- [ ] Select multiple device videos, reorder them in CutPro, import and reopen the project after restarting the app. Confirm the same clips and order remain. Append more than one clip to an existing timeline.
- [ ] Add a speed curve with three or more points, then split and trim it. Compare contact sounds or speech to visible motion in rendered preview and Gallery output, including a slow-to-fast ramp and reverse.
- [ ] Create custom easing for a primary clip and position and opacity keys for text and overlays. Reopen the project, play the rendered preview, and inspect key timing in export.
- [ ] Follow a textured object with both text and a visual overlay. Try a brightness change and a partial occlusion, cancel an analysis, and check that a cancelled attempt leaves the project unchanged.
- [ ] Where offered, compare 6, 12 and 24 fps person cutouts against a contrasting background. Record device RAM, processing time, heat and storage. Export with transparency composited over video.
- [ ] Generate more than 64 valid timed words, edit several caption cues, apply a caption style and directional animation, and render the project to check timing and readability.
- [ ] Search fonts, effects, captions and transitions. Inspect the timeline strips while scrubbing and pinching. Review portrait, landscape, large text and screen-reader behavior.
- [ ] Verify export progress, cancellation, successful Gallery playback, and the app-storage receipt when Gallery access fails. Change resolution, frame rate and target bitrate and compare the resulting file.
- [ ] Put the app in the background during an edit and reopen. Confirm undo, redo, active edits and the expected backup after a recoverable read failure on a disposable project.

## Advanced editing and storage on Android

- [ ] In both rendered preview and Gallery export, compare keyframed text/overlay scale and angle, a moving feathered mask (including disabling and restoring it), clip hue and vignette, and a left-to-right volume ramp. Reopen and undo edits before verifying again.
- [ ] Track one textured object while it changes scale and angle. Briefly obscure it, then inspect the alignment of attached text and a sticker. Try a shot cut or similar nearby texture and verify that a bad result can be cancelled or undone.
- [ ] Compare 540 and 720-pixel cutouts on an edge-heavy or moving subject. Check 6 fps for 60 seconds and higher rates up to their displayed limits on compatible hardware. Record time, heat, peak memory, disk footprint and any mask ghosting after a shot change.
- [ ] Compare audible landmarks and video at the start, middle and end of a multi-minute ramp. Reverse a 90 to 120-second clip with sound. Cancel and retry while watching temporary space, and verify the published video plays.
- [ ] In airplane mode after installing a model, generate a long Urdu transcript in one session. Compare Base and Small when available, check punctuation, edit timed words, and record elapsed time and device memory.
- [ ] On a disposable project, interrupt an autosave and reopen. Check low-storage messaging, media cleanup after cancellation, and Gallery publication on both allowed and denied permission paths.
- [ ] Try previous/next frame, filters, text animations, mixed Urdu and English paragraphs, and the layout at large text sizes. Compare subtitles in rendered preview and in the saved video.
