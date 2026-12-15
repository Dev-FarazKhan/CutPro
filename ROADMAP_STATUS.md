# CutPro roadmap status

## Planned — 120 FPS Motion Boost

Target: convert 30 fps footage to 60 or 120 fps through motion-compensated frame interpolation, not merely duplicated frames. Preserve original playback duration and audio synchronization. Evaluate scene-cut handling, fast-motion artifacts, encoder support, memory/storage limits, cancellation and performance on Android. Status: proposed; no implementation or device validation yet.


## Caption management and launcher checkpoint

Caption deletion, generated-group identity, multi-selection, caption templates, larger timeline lanes, portrait template browsing and packaged CutPro launcher assets have source and regression evidence. See the editor verification matrix for recording-by-recording comparisons. Device launcher appearance, actual Android caption gestures, independent word alignment, full in-app export and independent effect/filter ranges remain open.


## Direct timeline and canvas gestures

Selected text, captions, audio and visual layers can move on the timeline while a cyan outline follows the finger. Their handles adjust range bounds. The gesture snaps to the playhead and clip boundaries when enabled and scrolls near the edges. Caption constraints prevent overlap. Primary video retains ripple trimming and gains live trim feedback for supported clips.

The canvas updates text, captions, stickers and overlays locally while dragging, pinching or rotating. It snaps the center within five pixels and commits on release. Keyframed transform properties retain their existing animation. Automated tests exercise positioning, caption gaps, selected text dragging, saving, undo and canvas repaint before commit. Android interaction profiles and export comparison remain open.


## Template source ranges and replacement

The twelve built-in recipes accept a source start for each of their two video slots. A contextual Replace action preserves the timeline window and existing effects and keyframes. A draft with missing media can be opened to replace the affected clips. The real FFmpeg fixture checks animated scale output pixels. A standalone Android filter benchmark recorded 1.577–1.594 seconds for the resize path and 35.484–37.619 seconds for the former affine path on 1.2 seconds of generated 720 × 1280 footage. The Android app workflow and Gallery performance are pending. Analysis, 100 Flutter tests, two JVM tests and a signed Android engineering build passed.


## Current palette

The latest direction supersedes the dark-blue checkpoint. CutPro uses the reference-sampled light hubs, neutral editor and aqua selection. Physical acceptance remains open.


## Dark-blue editor and manual caption timing

The revised blue palette, compact editor, caption interval controls, and a lightweight ordinary template playback path are implemented. Physical preview and Gallery checks, speech accuracy, performance and the remaining conventional roadmap audit are open. New experimental AI work is excluded from the current scope.


## Multilingual caption and template repair

The physical-device failure remains open. Twelve original editable template recipes have bundled sample playback, with personalized preview and Gallery acceptance pending. Offline Auto Captions now offers automatic language detection and separate phrase, phrase-highlight and individual-word presentation. Automated coverage protects phrase integrity and persisted highlight selection. Natural mixed Urdu and English, independent language accuracy, acoustic synchronization and handset export performance remain unverified.


This tracker preserves the 36 roadmap sections, original requirement text, and source line numbers. Pending audit means implementation and verification evidence still need to be established.

## Android captions after handset repair

The download response crash was corrected and actual Android Urdu generation reached the editable right-to-left review. The optimized Base four-beam run returned the same Urdu payload in 4.4 seconds compared with 119.9 seconds on the unoptimized engineering build. The five-sample phone benchmark recorded 69 Base and 59 Small errors among 160 reference words. A bounded native repair recovered 22 timed English words in the test clip, with one explicitly estimated interval. The earlier crash-repair build saved a real styled Urdu export to Android Gallery. FFmpeg decoded the full video and identified three rendered cue changes within one frame of the reviewed timeline. The optimized APK installed in place with the existing signing certificate. On the optimized APK the tester cancelled and retried the full-timeline Base Urdu job. Android recording captured real 87% progress with elapsed time before 13 editable right-to-left timed cues appeared. Repeat application can replace only overlapping automatic captions after confirmation. The tester verified replacement on the phone and reported a remaining voice-to-caption mismatch. Current code uses model-specific audio alignment when memory permits and supports millisecond editing in review. An Android known-delay test verified the timing follows the audio. The updated preview and Gallery output still need a listening pass, and other UI comparison items stay open.

## Approved pink, magenta and purple workspace

The current branch shares the signed-in and editor palette with the approved mockups. It includes a frame-guided crop sheet, contextual timeline lanes and trim handles, and cancellable fullscreen rendered preview. Android verified the first corrective build's caption setup and the known test clip's MediaStore entry. Model execution, timing and export remain pending on the handset. Flutter analysis and the 79-test regression suite passed.

## Physical-device acceptance correction

The installed December 9 build failed user acceptance. The first corrective APK shares the installed engineering line's certificate and legal package identity. It changes visual accents, navigation order, direct export access, and the offline caption setup and review workflow. Analysis, 78 Flutter tests, the Android JVM tests and the signed build passed. Android accepted the in-place update on the physical handset. Functional device retest and user acceptance remain pending. See the implementation report for the defect register.

The 36 sections and all 2,043 requirement references are preserved. Previously unassessed rows remain pending. No row is device-verified based solely on recording review, desktop tests or a signed build.

## Current engineering evidence

- Flutter analysis is clean and all 77 Flutter tests passed, including the previous 65. Two native JVM mask tests also passed. Offline Android engineering assembly and APK signature verification passed.
- Shared keyframe curves now animate text and overlay scale and rotation, mask size, position and feather, clip-local hue, lightness, contrast, vignette and volume, and eased auxiliary volume and stereo balance. Rendered previews and exports use the same graphs. Remaining properties are tracked below and in the implementation report.
- The object tracker estimates translation, scale and in-plane rotation and can search for the original texture after a brief occlusion. Person cutouts use temporal mask smoothing and can run up to 60 seconds at 6 fps, 30 seconds at 12 fps or 20 seconds at 24 fps where available.
- Long reverse reads bounded slices directly with FFmpeg's concat demuxer, removing the duplicate joined staging file. It allows up to 120 source seconds with a 320 MiB slice budget. Rubber Band uses average tempo over each command interval to reduce drift, with a real 24-second synchronization fixture.
- Full-timeline captions reuse one Whisper context and read bounded windows from the rendered PCM file. On five public Urdu clips, Base beam width four reduced errors from 76 to 68 among 160 reference words relative to the greedy desktop comparison. The captions remain editable.
- Frame stepping, searchable filters and animations, caption fade and pulse presets, and paragraph controls are implemented. The bounded FFmpeg fixture runner and Windows 5 GiB watchdog protect development storage. The Android renderer checks available storage before export and each render stage.

## Reference video observations

- Video 1 (5:00) shows recent projects, a media grid, a dark portrait editor, and clip-specific controls. A fixed playhead and sequential thumbnail strip anchor the timeline. Category tabs, search, thumbnails, and confirm controls keep effects and filters near the preview.
- Video 2 (4:58) shows text editing on the canvas, font and style categories, entry/exit/loop animation tabs, a separate audio waveform, and caption generation with language selection and cancellable progress. The recording explicitly prompts a two-finger canvas resize. A timed caption lane and Arabic-script text are visible.
- Video 3 (4:54) starts with resolution, frame rate, and bitrate settings, then shows a percentage progress screen and a saved-to-device screen with playback. Later it shows layered video and audio lanes, trim handles, animation, speed curves, transitions, color controls, and canvas controls.
- The recordings inform control placement and interaction goals. Reference review used 24 evenly spaced frames per video. Events between samples and touch motions with no on-screen prompt require closer review.

## Requirements from the development brief

| Requirement | Status | Source | Test evidence | Limits |
|---|---|---|---|---|
| Firebase authentication and registration | Existing integration | lib/auth_screen.dart, lib/registration_service.dart | Application construction only | Service-backed flows and physical-device behavior pending |
| Render supported timeline edits and save to the CutPro Gallery album | Partial | lib/gallery_export_service.dart, lib/text_overlay_renderer.dart | Color and text unit/widget tests, stream verification tests | One handset Urdu caption export verified in Android Gallery. Other edit combinations and export cases remain open. |
| Verify encoded duration, dimensions, frame rate, video format and audio before publishing | Unit verified | lib/rendered_video_verifier.dart | test/rendered_video_verifier_test.dart, four tests | Full on-device export pending |
| Protect existing private configuration and back up source | Completed for this iteration | Local source backup | SHA-256 comparison of 180 backed-up files | Backup is stored locally on E: |

The 36-section tracker retains 2,043 individual requirement references. Current row classifications are 1,844 pending audit, 191 partial, seven present in source and one unit verified. Recent Android caption and Gallery observations are recorded on their specific partial rows. They do not establish acceptance of the other requirements.

## Master roadmap

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1 | Complete Professional Video Editing App – Master Roadmap | Pending audit | — | Pending | — |
| 2 | Your goal should be to build a complete professional video editing application that combines the simplicity of CapCut, the advanced editing capabilities of DaVinci Resolve, and the flexibility of professional desktop editing software. | Pending audit | — | Pending | — |
| 4 | I am going to give you a complete feature roadmap in English, covering everything from basic editing to advanced professional tools, including: | Pending audit | — | Pending | — |
| 5 | Every editing tool and its name. | Pending audit | — | Pending | — |
| 6 | Every timeline feature and control. | Pending audit | — | Pending | — |
| 7 | Video, audio, text, subtitles and image editing. | Pending audit | — | Pending | — |
| 8 | Manual alignment, positioning, resizing and rotation. | Pending audit | — | Pending | — |
| 9 | Effects, transitions, filters, color grading and animations. | Pending audit | — | Pending | — |
| 10 | Fonts, typography, text styling and overlay controls. | Pending audit | — | Pending | — |
| 11 | Professional audio editing and mixing. | Pending audit | — | Pending | — |
| 12 | Keyframes, masks, tracking and compositing. | Pending audit | — | Pending | — |
| 13 | Export, rendering, project management and performance. | Pending audit | — | Pending | — |
| 14 | UI/UX, keyboard shortcuts, settings and advanced features. | Pending audit | — | Pending | — |
| 15 | Important development principle: Every feature should be functional, not just visually present. For example, when a user changes the position of a video manually, the actual video transformation must update correctly in the preview and exported video. | Pending audit | — | Pending | — |

### 1. Complete Application Modules

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 18 | Your editing application should be divided into these major modules. | Pending audit | — | Pending | — |
| 19 | No. · Module name · Purpose | Pending audit | — | Pending | — |
| 20 | 01 · Home Dashboard · Projects and recent activity | Pending audit | — | Pending | — |
| 21 | 02 · Project Management · Create, open and manage projects | Pending audit | — | Pending | — |
| 22 | 03 · Media Library · Import and organize media | Pending audit | — | Pending | — |
| 23 | 04 · Preview Monitor · Display edited video | Pending audit | — | Pending | — |
| 24 | 05 · Timeline Editor · Arrange and edit multiple tracks | Pending audit | — | Pending | — |
| 25 | 06 · Video Editing Tools · Cut, trim, crop, transform | Pending audit | — | Pending | — |
| 26 | 07 · Audio Editing · Music, sound and voice editing | Pending audit | — | Pending | — |
| 27 | 08 · Text & Typography · Titles, captions and text overlays | Pending audit | — | Pending | — |
| 28 | 09 · Transitions · Connect clips smoothly | Pending audit | — | Pending | — |
| 29 | 10 · Visual Effects · Apply visual effects | Pending audit | — | Pending | — |
| 30 | 11 · Filters · Apply visual styles | Pending audit | — | Pending | — |
| 31 | 12 · Color Correction · Adjust video colors | Pending audit | — | Pending | — |
| 32 | 13 · Color Grading · Professional cinematic colors | Pending audit | — | Pending | — |
| 33 | 14 · Animation & Keyframes · Animate objects and properties | Pending audit | — | Pending | — |
| 34 | 15 · Masking & Compositing · Combine and manipulate layers | Pending audit | — | Pending | — |
| 35 | 16 · AI Editing Tools · Automated editing assistance | Pending audit | — | Pending | — |
| 36 | 17 · Subtitle Editor · Create and edit subtitles | Pending audit | — | Pending | — |
| 37 | 18 · Speed Controls · Slow motion and speed ramping | Pending audit | — | Pending | — |
| 38 | 19 · Motion Tracking · Track moving objects | Pending audit | — | Pending | — |
| 39 | 20 · Export & Rendering · Render final video | Pending audit | — | Pending | — |
| 40 | 21 · Project Settings · Resolution, frame rate and format | Pending audit | — | Pending | — |
| 41 | 22 · Preferences & Customization · Personalize the editor | Pending audit | — | Pending | — |
| 42 | 23 · Keyboard Shortcuts · Professional editing workflow | Pending audit | — | Pending | — |
| 43 | 24 · Asset & Template Store · Effects, fonts and templates | Pending audit | — | Pending | — |
| 44 | 25 · Advanced Professional Tools · Scopes, compositing and advanced controls | Pending audit | — | Pending | — |
| 46 | Now let's break down every module into its individual features. | Pending audit | — | Pending | — |

### 2. Home Dashboard & Project Management

#### 2.1 Home Dashboard

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 49 | New Project | Partial | lib/main.dart, lib/project_store.dart, lib/timeline_editor_screen.dart | Autosave, recovery and undo/redo automated tests | Local project dashboard and recovery. Phone filesystem and lifecycle acceptance remain open. |
| 50 | Open Project | Present in source | lib/main.dart, ProjectsHomeScreen | Static source inspection | Local projects. |
| 51 | Recent Projects | Partial | lib/main.dart, lib/project_store.dart, lib/timeline_editor_screen.dart | Autosave, recovery and undo/redo automated tests | Local project dashboard and recovery. Phone filesystem and lifecycle acceptance remain open. |
| 52 | All Projects | Present in source | lib/main.dart, ProjectsHomeScreen | Static source inspection | Local projects. |
| 53 | Draft Projects | Pending audit | — | Pending | — |
| 54 | Saved Projects | Pending audit | — | Pending | — |
| 55 | Archived Projects | Pending audit | — | Pending | — |
| 56 | Deleted Projects | Partial | lib/main.dart, ProjectsHomeScreen, lib/project_store.dart, ProjectStore | Static source inspection | Deletion offers immediate undo. Storage retains a backup. Trash and restore workflows need development. |
| 57 | Project Search | Present in source | lib/main.dart, ProjectsHomeScreen | Static source inspection | Local projects. |
| 58 | Project Sorting | Present in source | lib/main.dart, ProjectsHomeScreen | Static source inspection | Local projects. |
| 59 | Grid View | Pending audit | — | Pending | — |
| 60 | List View | Pending audit | — | Pending | — |
| 61 | Project Thumbnail | Pending audit | — | Pending | — |
| 62 | Project Preview | Pending audit | — | Pending | — |
| 63 | Project Name | Pending audit | — | Pending | — |
| 64 | Project Creation Date | Pending audit | — | Pending | — |
| 65 | Last Modified Date | Pending audit | — | Pending | — |
| 66 | Project Duration | Pending audit | — | Pending | — |
| 67 | Project Resolution | Pending audit | — | Pending | — |
| 68 | Project Frame Rate | Pending audit | — | Pending | — |
| 69 | Project File Size | Pending audit | — | Pending | — |
| 70 | Duplicate Project | Present in source | lib/main.dart, ProjectsHomeScreen | Static source inspection | New project metadata retains the original media path. |
| 71 | Rename Project | Present in source | lib/main.dart, ProjectsHomeScreen | Static source inspection | Local projects. |
| 72 | Delete Project | Partial | lib/main.dart, ProjectsHomeScreen, lib/project_store.dart, ProjectStore | Static source inspection | Deletion offers immediate undo. Storage retains a backup. Trash and restore workflows need development. |
| 73 | Restore Project | Partial | lib/main.dart, ProjectsHomeScreen, lib/project_store.dart, ProjectStore | Static source inspection | Deletion offers immediate undo. Storage retains a backup. Trash and restore workflows need development. |
| 74 | Export Project | Pending audit | — | Pending | — |
| 75 | Import Project | Pending audit | — | Pending | — |
| 76 | Project Backup | Partial | lib/timeline_editor_screen.dart, lib/project_store.dart, ProjectStore | Static source inspection | Debounced and lifecycle saves use local JSON. Storage failures are not surfaced. |
| 77 | Auto Save | Partial | lib/timeline_editor_screen.dart, lib/project_store.dart, ProjectStore | Static source inspection | Debounced and lifecycle saves use local JSON. Storage failures are not surfaced. |
| 78 | Cloud Sync | Pending audit | — | Pending | — |
| 79 | Storage Management | Pending audit | — | Pending | — |
| 80 | Recovery Manager | Partial | lib/project_store.dart, lib/render_job.dart, tool/verify_windows.ps1, test/support/ffmpeg_fixture.dart | Valid save journal recovery, render progress regression, unbounded PCM and process timeout regression | Desktop resource controls and Android storage preflight. Handset cancellation, unexpected termination and Gallery publication remain to be tested. |

#### 2.2 New Project Settings

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 82 | Project Name | Pending audit | — | Pending | — |
| 83 | Project Location | Pending audit | — | Pending | — |
| 84 | Project Resolution | Pending audit | — | Pending | — |
| 85 | Aspect Ratio | Pending audit | — | Pending | — |
| 86 | Frame Rate (FPS) | Pending audit | — | Pending | — |
| 87 | Color Space | Pending audit | — | Pending | — |
| 88 | Audio Sample Rate | Pending audit | — | Pending | — |
| 89 | Audio Channel Configuration | Pending audit | — | Pending | — |
| 90 | Timeline Start Timecode | Pending audit | — | Pending | — |
| 91 | Default Background Color | Pending audit | — | Pending | — |
| 92 | Default Thumbnail | Pending audit | — | Pending | — |
| 93 | Project Description | Pending audit | — | Pending | — |

#### 2.3 Aspect Ratios

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 95 | 16:9 – Landscape | Pending audit | — | Pending | — |
| 96 | 9:16 – Vertical | Pending audit | — | Pending | — |
| 97 | 1:1 – Square | Pending audit | — | Pending | — |
| 98 | 4:5 – Portrait | Pending audit | — | Pending | — |
| 99 | 4:3 – Standard | Pending audit | — | Pending | — |
| 100 | 21:9 – Cinematic | Pending audit | — | Pending | — |
| 101 | 2.35:1 – Anamorphic | Pending audit | — | Pending | — |
| 102 | Custom Aspect Ratio | Pending audit | — | Pending | — |

#### 2.4 Project Presets

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 104 | YouTube Video | Pending audit | — | Pending | — |
| 105 | YouTube Shorts | Pending audit | — | Pending | — |
| 106 | Instagram Reels | Pending audit | — | Pending | — |
| 107 | Instagram Stories | Pending audit | — | Pending | — |
| 108 | TikTok Video | Pending audit | — | Pending | — |
| 109 | Facebook Video | Pending audit | — | Pending | — |
| 110 | Facebook Reels | Pending audit | — | Pending | — |
| 111 | Podcast Video | Pending audit | — | Pending | — |
| 112 | Cinematic Film | Pending audit | — | Pending | — |
| 113 | Gaming Video | Pending audit | — | Pending | — |
| 114 | Documentary | Pending audit | — | Pending | — |
| 115 | Wedding Video | Pending audit | — | Pending | — |
| 116 | Advertisement | Pending audit | — | Pending | — |
| 117 | Custom Preset | Pending audit | — | Pending | — |

### 3. Main Editing Workspace (UI/UX)

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 119 | This is one of the most important parts of your application. | Pending audit | — | Pending | — |
| 128 | blackmagicdesign.com | Pending audit | — | Pending | — |

#### 3.1 Main Interface Layout

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 132 | Top Menu Bar | Pending audit | — | Pending | — |
| 133 | Application Logo | Pending audit | — | Pending | — |
| 134 | Project Name Display | Pending audit | — | Pending | — |
| 135 | Save Button | Pending audit | — | Pending | — |
| 136 | Undo Button | Partial | lib/main.dart, lib/project_store.dart, lib/timeline_editor_screen.dart | Autosave, recovery and undo/redo automated tests | Local project dashboard and recovery. Phone filesystem and lifecycle acceptance remain open. |
| 137 | Redo Button | Partial | lib/main.dart, lib/project_store.dart, lib/timeline_editor_screen.dart | Autosave, recovery and undo/redo automated tests | Local project dashboard and recovery. Phone filesystem and lifecycle acceptance remain open. |
| 138 | Workspace Selector | Pending audit | — | Pending | — |
| 139 | Left Sidebar | Pending audit | — | Pending | — |
| 140 | Media Library Panel | Pending audit | — | Pending | — |
| 141 | Preview Monitor | Pending audit | — | Pending | — |
| 142 | Right Inspector Panel | Pending audit | — | Pending | — |
| 143 | Timeline Workspace | Pending audit | — | Pending | — |
| 144 | Timeline Toolbar | Pending audit | — | Pending | — |
| 145 | Playback Controls | Pending audit | — | Pending | — |
| 146 | Audio Meters | Pending audit | — | Pending | — |
| 147 | Status Bar | Pending audit | — | Pending | — |
| 148 | Full Screen Mode | Pending audit | — | Pending | — |
| 149 | Panel Resize Handles | Pending audit | — | Pending | — |
| 150 | Panel Show/Hide Controls | Pending audit | — | Pending | — |
| 151 | Drag-and-Drop Support | Pending audit | — | Pending | — |
| 152 | Customizable Workspace Layout | Pending audit | — | Pending | — |
| 153 | Dockable Panels | Pending audit | — | Pending | — |
| 154 | Floating Panels | Pending audit | — | Pending | Desktop or interoperability requirement. Android applicability pending. |
| 155 | Reset Workspace Layout | Pending audit | — | Pending | — |

#### 3.2 Top Menu Bar

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 157 | File | Pending audit | — | Pending | — |
| 158 | Edit | Pending audit | — | Pending | — |
| 159 | View | Pending audit | — | Pending | — |
| 160 | Playback | Pending audit | — | Pending | — |
| 161 | Timeline | Pending audit | — | Pending | — |
| 162 | Clip | Pending audit | — | Pending | — |
| 163 | Track | Pending audit | — | Pending | — |
| 164 | Effects | Pending audit | — | Pending | — |
| 165 | Audio | Pending audit | — | Pending | — |
| 166 | Text | Pending audit | — | Pending | — |
| 167 | Color | Pending audit | — | Pending | — |
| 168 | Window | Pending audit | — | Pending | — |
| 169 | Help | Pending audit | — | Pending | — |

#### 3.3 Left Sidebar

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 171 | Media | Pending audit | — | Pending | — |
| 172 | Audio | Pending audit | — | Pending | — |
| 173 | Text | Pending audit | — | Pending | — |
| 174 | Captions | Pending audit | — | Pending | — |
| 175 | Stickers | Pending audit | — | Pending | — |
| 176 | Effects | Pending audit | — | Pending | — |
| 177 | Transitions | Pending audit | — | Pending | — |
| 178 | Filters | Pending audit | — | Pending | — |
| 179 | Templates | Partial | lib/starter_templates.dart, lib/main.dart | Twelve editable recipes with source-window selection and JSON round-trip regressions | Android preview and Gallery acceptance, photos, custom templates and favorites remain open |
| 180 | Stock Library | Pending audit | — | Pending | — |
| 181 | Favorites | Pending audit | — | Pending | — |
| 182 | Downloads | Pending audit | — | Pending | — |
| 183 | Brand Assets | Pending audit | — | Pending | — |

#### 3.4 Right Inspector Panel

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 185 | When a user selects a video, image, audio, text or effect, the inspector should automatically display the relevant controls. | Pending audit | — | Pending | — |
| 186 | Basic Properties | Pending audit | — | Pending | — |
| 187 | Transform Properties | Pending audit | — | Pending | — |
| 188 | Position | Pending audit | — | Pending | — |
| 189 | Scale | Pending audit | — | Pending | — |
| 190 | Rotation | Pending audit | — | Pending | — |
| 191 | Opacity | Pending audit | — | Pending | — |
| 192 | Anchor Point | Pending audit | — | Pending | — |
| 193 | Crop | Pending audit | — | Pending | — |
| 194 | Mask | Pending audit | — | Pending | — |
| 195 | Blend Mode | Pending audit | — | Pending | — |
| 196 | Speed | Pending audit | — | Pending | — |
| 197 | Animation | Pending audit | — | Pending | — |
| 198 | Keyframes | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 199 | Color Adjustment | Pending audit | — | Pending | — |
| 200 | Effects | Pending audit | — | Pending | — |
| 201 | Audio Properties | Pending audit | — | Pending | — |
| 202 | Reset Properties | Pending audit | — | Pending | — |

### 4. Media Import & Media Library

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 212 | digitalcameraworld.com | Pending audit | — | Pending | — |

#### 4.1 Import Features

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 216 | Import Video | Partial | lib/media_import_screen.dart, lib/main.dart | Mobile-size widget checks and Android assembly | System file browser followed by CutPro clip review, thumbnails and reordering. Device picker, source relink and arbitrary media library remain pending. |
| 217 | Import Audio | Pending audit | — | Pending | — |
| 218 | Import Images | Pending audit | — | Pending | — |
| 219 | Import GIF | Pending audit | — | Pending | — |
| 220 | Import SVG | Pending audit | — | Pending | — |
| 221 | Import PNG | Pending audit | — | Pending | — |
| 222 | Import JPG | Pending audit | — | Pending | — |
| 223 | Import JPEG | Pending audit | — | Pending | — |
| 224 | Import WebP | Pending audit | — | Pending | — |
| 225 | Import WAV | Pending audit | — | Pending | — |
| 226 | Import MP3 | Pending audit | — | Pending | — |
| 227 | Import AAC | Pending audit | — | Pending | — |
| 228 | Import FLAC | Pending audit | — | Pending | — |
| 229 | Import M4A | Pending audit | — | Pending | — |
| 230 | Import MOV | Pending audit | — | Pending | — |
| 231 | Import MP4 | Pending audit | — | Pending | — |
| 232 | Import MKV | Pending audit | — | Pending | — |
| 233 | Import AVI | Pending audit | — | Pending | — |
| 234 | Import WebM | Pending audit | — | Pending | — |
| 235 | Import ProRes | Pending audit | — | Pending | — |
| 236 | Import Image Sequences | Pending audit | — | Pending | — |
| 237 | Import Folder | Pending audit | — | Pending | — |
| 238 | Import Multiple Files | Partial | lib/media_import_screen.dart, lib/main.dart | Mobile-size widget checks and Android assembly | System file browser followed by CutPro clip review, thumbnails and reordering. Device picker, source relink and arbitrary media library remain pending. |
| 239 | Drag-and-Drop Import | Pending audit | — | Pending | — |
| 240 | Batch Import | Pending audit | — | Pending | — |
| 241 | Import from External Drive | Pending audit | — | Pending | — |
| 242 | Import from Cloud Storage | Pending audit | — | Pending | — |
| 243 | Import from Camera | Pending audit | — | Pending | — |

#### 4.2 Media Library Organization

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 245 | Media Bin | Pending audit | — | Pending | — |
| 246 | Smart Bins | Pending audit | — | Pending | — |
| 247 | Custom Folders | Pending audit | — | Pending | — |
| 248 | Subfolders | Pending audit | — | Pending | — |
| 249 | Media Tags | Pending audit | — | Pending | — |
| 250 | Color Labels | Pending audit | — | Pending | — |
| 251 | Favorites | Pending audit | — | Pending | — |
| 252 | Search Media | Pending audit | — | Pending | — |
| 253 | Filter Media | Pending audit | — | Pending | — |
| 254 | Sort Media | Pending audit | — | Pending | — |
| 255 | Rename Media | Pending audit | — | Pending | — |
| 256 | Delete Media | Pending audit | — | Pending | — |
| 257 | Replace Media | Partial | lib/timeline_editor_screen.dart, lib/editor_models.dart | Source-window regression preserves timeline duration, transitions and keyframes | Android selection, undo and Gallery verification pending |
| 258 | Relink Missing Media | Partial | lib/main.dart, lib/timeline_editor_screen.dart | Draft opens with missing-source prompt and supports per-clip replacement | Handset recovery pending. Automatic media search and batch relinking are unavailable. |
| 259 | Duplicate Media Detection | Pending audit | — | Pending | — |
| 260 | Media Metadata | Pending audit | — | Pending | — |
| 261 | File Information | Pending audit | — | Pending | — |
| 262 | Media Duration | Pending audit | — | Pending | — |
| 263 | Media Resolution | Pending audit | — | Pending | — |
| 264 | Media Frame Rate | Pending audit | — | Pending | — |
| 265 | Audio Channel Information | Pending audit | — | Pending | — |
| 266 | Thumbnail Generation | Pending audit | — | Pending | — |
| 267 | Waveform Generation | Partial | lib/timeline_editor_screen.dart | FFmpeg PNG waveform output test | On-demand source waveform. Scrolling waveform lane and live recording waveform pending. |
| 268 | Proxy Generation | Pending audit | — | Pending | — |

#### 4.3 Media Preview

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 270 | Hover Scrubbing | Pending audit | — | Pending | — |
| 271 | Double-Click Preview | Pending audit | — | Pending | — |
| 272 | Source Preview | Pending audit | — | Pending | — |
| 273 | In Point | Pending audit | — | Pending | — |
| 274 | Out Point | Pending audit | — | Pending | — |
| 275 | Mark In | Pending audit | — | Pending | — |
| 276 | Mark Out | Pending audit | — | Pending | — |
| 277 | Play | Pending audit | — | Pending | — |
| 278 | Pause | Pending audit | — | Pending | — |
| 279 | Frame Forward | Pending audit | — | Pending | — |
| 280 | Frame Backward | Pending audit | — | Pending | — |
| 281 | Add to Timeline | Pending audit | — | Pending | — |
| 282 | Insert to Timeline | Pending audit | — | Pending | — |
| 283 | Replace Clip | Partial | lib/timeline_editor_screen.dart, lib/editor_models.dart | Source-window regression preserves timeline duration, transitions and keyframes | Android selection, undo and Gallery verification pending |
| 284 | Preview Full Screen | Pending audit | — | Pending | — |

### 5. Preview Monitor & Video Canvas

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 294 | photography.tutsplus.com | Pending audit | — | Pending | — |
| 297 | The preview monitor is where users visually control the actual composition. | Pending audit | — | Pending | — |

#### 5.1 Playback Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 299 | Play | Partial | lib/video_timeline.dart, lib/timeline_editor_screen.dart | test/video_timeline_test.dart | Per-source timing and half-open clip boundaries. Frame-level Android playback pending. |
| 300 | Pause | Partial | lib/video_timeline.dart, lib/timeline_editor_screen.dart | test/video_timeline_test.dart | Per-source timing and half-open clip boundaries. Frame-level Android playback pending. |
| 301 | Stop | Pending audit | — | Pending | — |
| 302 | Loop Playback | Pending audit | — | Pending | — |
| 303 | Previous Frame | Pending audit | — | Pending | — |
| 304 | Next Frame | Pending audit | — | Pending | — |
| 305 | Previous Edit Point | Pending audit | — | Pending | — |
| 306 | Next Edit Point | Pending audit | — | Pending | — |
| 307 | Jump to Start | Pending audit | — | Pending | — |
| 308 | Jump to End | Pending audit | — | Pending | — |
| 309 | Playback Speed | Pending audit | — | Pending | — |
| 310 | Playback Resolution | Pending audit | — | Pending | — |
| 311 | Full Screen Preview | Pending audit | — | Pending | — |
| 312 | Frame-by-Frame Playback | Partial | lib/text_overlay_renderer.dart, lib/video_timeline.dart, lib/editor_library.dart | Saved RTL direction and typography, frame-clock stepping and caption envelope tests | Frame stepping uses the output timeline clock and native seeks remain unverified. Full type shaping and presets are incomplete. |
| 313 | Timecode Display | Pending audit | — | Pending | — |
| 314 | Current Frame Display | Pending audit | — | Pending | — |

#### 5.2 Canvas Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 316 | Zoom In | Pending audit | — | Pending | — |
| 317 | Zoom Out | Pending audit | — | Pending | — |
| 318 | Fit to Screen | Pending audit | — | Pending | — |
| 319 | Fit to Width | Pending audit | — | Pending | — |
| 320 | Fit to Height | Pending audit | — | Pending | — |
| 321 | 100% Zoom | Pending audit | — | Pending | — |
| 322 | Custom Zoom | Pending audit | — | Pending | — |
| 323 | Pan Canvas | Pending audit | — | Pending | — |
| 324 | Hand Tool | Pending audit | — | Pending | — |
| 325 | Move Tool | Pending audit | — | Pending | — |
| 326 | Selection Tool | Pending audit | — | Pending | — |
| 327 | Transform Tool | Pending audit | — | Pending | — |
| 328 | Crop Tool | Pending audit | — | Pending | — |
| 329 | Rotate Tool | Pending audit | — | Pending | — |
| 330 | Anchor Point Tool | Pending audit | — | Pending | — |

#### 5.3 Visual Guides

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 332 | Center Guide | Pending audit | — | Pending | — |
| 333 | Horizontal Guide | Pending audit | — | Pending | — |
| 334 | Vertical Guide | Pending audit | — | Pending | — |
| 335 | Grid Overlay | Pending audit | — | Pending | — |
| 336 | Rule of Thirds | Pending audit | — | Pending | — |
| 337 | Safe Area | Pending audit | — | Pending | — |
| 338 | Title Safe Area | Pending audit | — | Pending | — |
| 339 | Action Safe Area | Pending audit | — | Pending | — |
| 340 | Aspect Ratio Guide | Pending audit | — | Pending | — |
| 341 | Ruler | Pending audit | — | Pending | — |
| 342 | Snap to Guides | Pending audit | — | Pending | — |
| 343 | Snap to Center | Pending audit | — | Pending | — |
| 344 | Snap to Edges | Pending audit | — | Pending | — |
| 345 | Custom Guides | Pending audit | — | Pending | — |
| 346 | Guide Visibility Toggle | Pending audit | — | Pending | — |

#### 5.4 Preview Overlay Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 348 | Bounding Box | Pending audit | — | Pending | — |
| 349 | Transform Handles | Pending audit | — | Pending | — |
| 350 | Rotation Handle | Pending audit | — | Pending | — |
| 351 | Corner Handles | Pending audit | — | Pending | — |
| 352 | Edge Handles | Pending audit | — | Pending | — |
| 353 | Anchor Point Indicator | Pending audit | — | Pending | — |
| 354 | Crop Handles | Pending audit | — | Pending | — |
| 355 | Mask Outline | Pending audit | — | Pending | — |
| 356 | Motion Path | Pending audit | — | Pending | — |
| 357 | Keyframe Markers | Pending audit | — | Pending | — |
| 358 | Selection Outline | Pending audit | — | Pending | — |

### 6. Timeline Editor (Most Important Module)

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 368 | blackmagicdesign.com | Pending audit | — | Pending | — |
| 371 | Your timeline must support professional multitrack editing. It should be the central editing engine of the application. | Pending audit | — | Pending | — |

#### 6.1 Timeline Structure

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 373 | Video Track | Partial | lib/video_timeline.dart, lib/visual_layer.dart, lib/gallery_export_service.dart | Timeline and desktop FFmpeg filter tests | One sequential primary track and overlapping visual media. General track locking, reorder, and masking controls remain incomplete. |
| 374 | Audio Track | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart, EditorMediaChannel.kt | Audio-mix unit tests and desktop FFmpeg overlap test | Android playback sync and device-specific behavior pending. |
| 375 | Text Track | Partial | lib/srt_captions.dart, lib/timeline_editor_screen.dart | test/srt_captions_test.dart | UTF-8 SRT interchange and timed text. Android file picker and subtitle layout need phone verification. |
| 376 | Subtitle Track | Pending audit | — | Pending | — |
| 377 | Image Track | Pending audit | — | Pending | — |
| 378 | Overlay Track | Partial | lib/visual_layer.dart, lib/overlay_video_preview.dart, lib/gallery_export_service.dart | Desktop FFmpeg circular-mask compositor test | Static images, stickers and muted video layers with circular masks. Android texture timing pending. |
| 379 | Adjustment Layer Track | Pending audit | — | Pending | — |
| 380 | Effects Track | Pending audit | — | Pending | — |
| 381 | Nested Sequence | Pending audit | — | Pending | — |
| 382 | Compound Clip | Pending audit | — | Pending | — |
| 383 | Multicam Track | Pending audit | — | Pending | — |
| 384 | Track Groups | Pending audit | — | Pending | — |
| 385 | Track Headers | Pending audit | — | Pending | — |
| 386 | Timeline Ruler | Pending audit | — | Pending | — |
| 387 | Timecode Ruler | Pending audit | — | Pending | — |
| 388 | Playhead | Partial | lib/timeline_editor_screen.dart | Fixed center playhead and separate lane headers. 320-pixel widget test. | Physical scroll, pinch and timing acceptance pending. |
| 389 | Clip Blocks | Pending audit | — | Pending | — |
| 390 | Clip Thumbnails | Partial | lib/timeline_media.dart, lib/timeline_editor_screen.dart | Visible-window source thumbnails are sampled at their timeline locations. | Long-project cache behavior and scroll performance need device measurement. |
| 391 | Audio Waveforms | Pending audit | — | Pending | — |
| 392 | Track Separators | Pending audit | — | Pending | — |

#### 6.2 Timeline Navigation

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 394 | Timeline Zoom In | Partial | lib/timeline_editor_screen.dart, lib/video_timeline.dart | Clean analysis and Android engineering assembly | Two-finger and button zoom, a time ruler and centered playhead. Physical gesture acceptance pending. |
| 395 | Timeline Zoom Out | Partial | lib/timeline_editor_screen.dart, lib/video_timeline.dart | Clean analysis and Android engineering assembly | Two-finger and button zoom, a time ruler and centered playhead. Physical gesture acceptance pending. |
| 396 | Horizontal Scroll | Pending audit | — | Pending | — |
| 397 | Vertical Scroll | Pending audit | — | Pending | — |
| 398 | Zoom to Fit | Pending audit | — | Pending | — |
| 399 | Zoom to Selection | Pending audit | — | Pending | — |
| 400 | Zoom to Playhead | Pending audit | — | Pending | — |
| 401 | Timeline Overview | Pending audit | — | Pending | — |
| 402 | Mini Timeline Map | Pending audit | — | Pending | — |
| 403 | Scroll Wheel Navigation | Pending audit | — | Pending | — |
| 404 | Middle Mouse Pan | Pending audit | — | Pending | Desktop or interoperability requirement. Android applicability pending. |
| 405 | Playhead Scrubbing | Partial | lib/timeline_editor_screen.dart, lib/video_timeline.dart | Trim drag, undo and autosave exercised with the previous regressions. | Gesture latency and visible source position on Android still require verification. |
| 406 | Timecode Navigation | Pending audit | — | Pending | — |
| 407 | Go to Specific Timecode | Pending audit | — | Pending | — |

#### 6.3 Manual Clip Alignment

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 409 | This is especially important because you specifically want users to adjust everything manually. | Pending audit | — | Pending | — |
| 410 | Drag Clip Left | Pending audit | — | Pending | — |
| 411 | Drag Clip Right | Pending audit | — | Pending | — |
| 412 | Move Clip Up | Pending audit | — | Pending | — |
| 413 | Move Clip Down | Pending audit | — | Pending | — |
| 414 | Move Clip Between Tracks | Pending audit | — | Pending | — |
| 415 | Free Clip Positioning | Pending audit | — | Pending | — |
| 416 | Frame-Level Alignment | Pending audit | — | Pending | — |
| 417 | Precise Timecode Positioning | Pending audit | — | Pending | — |
| 418 | Clip Edge Alignment | Pending audit | — | Pending | — |
| 419 | Clip Center Alignment | Pending audit | — | Pending | — |
| 420 | Align to Playhead | Pending audit | — | Pending | — |
| 421 | Align to Previous Clip | Pending audit | — | Pending | — |
| 422 | Align to Next Clip | Pending audit | — | Pending | — |
| 423 | Align Audio to Video | Pending audit | — | Pending | — |
| 424 | Align Text to Video | Pending audit | — | Pending | — |
| 425 | Align Multiple Selected Clips | Pending audit | — | Pending | — |
| 426 | Snap to Playhead | Pending audit | — | Pending | — |
| 427 | Snap to Clip Edges | Pending audit | — | Pending | — |
| 428 | Snap to Markers | Pending audit | — | Pending | — |
| 429 | Snap to Timeline Grid | Pending audit | — | Pending | — |
| 430 | Disable Snapping | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/timeline_editor_screen.dart | Timeline cut snapping, lock and hide serialization tests | Track group locks, selected group visibility, primary clip order and overlay stacking. Arbitrary tracks and reorderable groups pending. |
| 431 | Magnetic Timeline Mode | Pending audit | — | Pending | — |
| 432 | Manual Timeline Mode | Pending audit | — | Pending | — |
| 433 | Ripple Timeline Mode | Pending audit | — | Pending | — |
| 434 | Overwrite Mode | Pending audit | — | Pending | — |
| 435 | Insert Mode | Pending audit | — | Pending | — |

#### 6.4 Timeline Editing Tools

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 437 | Selection Tool | Pending audit | — | Pending | — |
| 438 | Blade Tool | Pending audit | — | Pending | — |
| 439 | Razor Tool | Pending audit | — | Pending | — |
| 440 | Trim Tool | Pending audit | — | Pending | — |
| 441 | Ripple Trim Tool | Pending audit | — | Pending | — |
| 442 | Roll Edit Tool | Pending audit | — | Pending | — |
| 443 | Slip Edit Tool | Pending audit | — | Pending | — |
| 444 | Slide Edit Tool | Pending audit | — | Pending | — |
| 445 | Range Selection Tool | Pending audit | — | Pending | — |
| 446 | Hand Tool | Pending audit | — | Pending | — |
| 447 | Zoom Tool | Pending audit | — | Pending | — |
| 448 | Multicam Edit Tool | Pending audit | — | Pending | — |
| 449 | Track Select Forward | Pending audit | — | Pending | — |
| 450 | Track Select Backward | Pending audit | — | Pending | — |

#### 6.5 Clip Editing Operations

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 452 | Split Clip | Partial | lib/video_timeline.dart, lib/timeline_editor_screen.dart | test/video_timeline_test.dart | Per-source timing and half-open clip boundaries. Frame-level Android playback pending. |
| 453 | Split at Playhead | Pending audit | — | Pending | — |
| 454 | Trim Start | Pending audit | — | Pending | — |
| 455 | Trim End | Pending audit | — | Pending | — |
| 456 | Shorten Clip | Pending audit | — | Pending | — |
| 457 | Extend Clip | Pending audit | — | Pending | — |
| 458 | Delete Clip | Partial | lib/video_timeline.dart, lib/timeline_editor_screen.dart | test/video_timeline_test.dart | Per-source timing and half-open clip boundaries. Frame-level Android playback pending. |
| 459 | Ripple Delete | Pending audit | — | Pending | — |
| 460 | Lift Clip | Pending audit | — | Pending | — |
| 461 | Extract Clip | Pending audit | — | Pending | — |
| 462 | Duplicate Clip | Present in source | lib/timeline_editor_screen.dart, lib/gallery_export_service.dart | Static source inspection | Sequential segments share one source. Android playback and output parity pending. |
| 463 | Copy Clip | Pending audit | — | Pending | — |
| 464 | Paste Clip | Pending audit | — | Pending | — |
| 465 | Cut Clip | Pending audit | — | Pending | — |
| 466 | Replace Clip | Partial | lib/timeline_editor_screen.dart, lib/editor_models.dart | Source-window regression preserves timeline duration, transitions and keyframes | Android selection, undo and Gallery verification pending |
| 467 | Move Clip | Pending audit | — | Pending | — |
| 468 | Reverse Clip | Partial | lib/long_reverse.dart, lib/gallery_export_service.dart | Real demuxed reverse video and audio fixture and high-resolution staging guard | Up to 120 source seconds. Staging edge at most 1,440 pixels and temporary slices capped at 320 MiB. Full duration on device remains unmeasured. |
| 469 | Freeze Frame | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/clip_render_filters.dart | Freeze frame pixel test and duration persistence regression | Adjustable duration from 0.25 to 15 seconds. Native decoding pending. |
| 470 | Hold Frame | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/clip_render_filters.dart | Freeze frame pixel test and duration persistence regression | Adjustable duration from 0.25 to 15 seconds. Native decoding pending. |
| 471 | Group Clips | Pending audit | — | Pending | — |
| 472 | Ungroup Clips | Pending audit | — | Pending | — |
| 473 | Link Clips | Pending audit | — | Pending | — |
| 474 | Unlink Clips | Pending audit | — | Pending | — |
| 475 | Nest Clips | Pending audit | — | Pending | — |
| 476 | Unnest Clips | Pending audit | — | Pending | — |
| 477 | Compound Clip | Pending audit | — | Pending | — |
| 478 | Decompose Compound Clip | Pending audit | — | Pending | — |

#### 6.6 Track Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 480 | Add Video Track | Partial | lib/video_timeline.dart, lib/visual_layer.dart, lib/gallery_export_service.dart | Timeline and desktop FFmpeg filter tests | One sequential primary track and overlapping visual media. General track locking, reorder, and masking controls remain incomplete. |
| 481 | Add Audio Track | Pending audit | — | Pending | — |
| 482 | Add Text Track | Pending audit | — | Pending | — |
| 483 | Add Subtitle Track | Pending audit | — | Pending | — |
| 484 | Delete Track | Pending audit | — | Pending | — |
| 485 | Rename Track | Pending audit | — | Pending | — |
| 486 | Duplicate Track | Pending audit | — | Pending | — |
| 487 | Lock Track | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/timeline_editor_screen.dart | Timeline cut snapping, lock and hide serialization tests | Track group locks, selected group visibility, primary clip order and overlay stacking. Arbitrary tracks and reorderable groups pending. |
| 488 | Unlock Track | Pending audit | — | Pending | — |
| 489 | Hide Track | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/timeline_editor_screen.dart | Timeline cut snapping, lock and hide serialization tests | Track group locks, selected group visibility, primary clip order and overlay stacking. Arbitrary tracks and reorderable groups pending. |
| 490 | Show Track | Pending audit | — | Pending | — |
| 491 | Mute Track | Pending audit | — | Pending | — |
| 492 | Solo Track | Pending audit | — | Pending | — |
| 493 | Track Volume | Pending audit | — | Pending | — |
| 494 | Track Opacity | Pending audit | — | Pending | — |
| 495 | Track Color | Pending audit | — | Pending | — |
| 496 | Track Height | Pending audit | — | Pending | — |
| 497 | Track Reordering | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/timeline_editor_screen.dart | Timeline cut snapping, lock and hide serialization tests | Track group locks, selected group visibility, primary clip order and overlay stacking. Arbitrary tracks and reorderable groups pending. |
| 498 | Track Grouping | Pending audit | — | Pending | — |
| 499 | Track Selection | Pending audit | — | Pending | — |
| 500 | Track Targeting | Pending audit | — | Pending | — |
| 501 | Track Enable/Disable | Pending audit | — | Pending | — |

#### 6.7 Timeline Markers

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 503 | Add Marker | Pending audit | — | Pending | — |
| 504 | Delete Marker | Pending audit | — | Pending | — |
| 505 | Rename Marker | Pending audit | — | Pending | — |
| 506 | Marker Color | Pending audit | — | Pending | — |
| 507 | Marker Description | Pending audit | — | Pending | — |
| 508 | Marker Duration | Pending audit | — | Pending | — |
| 509 | Marker Comments | Pending audit | — | Pending | — |
| 510 | Marker Navigation | Pending audit | — | Pending | — |
| 511 | Clip Markers | Pending audit | — | Pending | — |
| 512 | Timeline Markers | Pending audit | — | Pending | — |
| 513 | Chapter Markers | Pending audit | — | Pending | — |
| 514 | Export Markers | Pending audit | — | Pending | — |

#### 6.8 Advanced Timeline Editing

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 516 | Multicam Editing | Pending audit | — | Pending | — |
| 517 | Multicam Synchronization | Pending audit | — | Pending | — |
| 518 | Proxy Timeline Editing | Pending audit | — | Pending | — |
| 519 | Nested Timelines | Pending audit | — | Pending | — |
| 520 | Multiple Sequences | Pending audit | — | Pending | — |
| 521 | Timeline Comparison | Pending audit | — | Pending | — |
| 522 | Source Timecode | Pending audit | — | Pending | — |
| 523 | Track Compositing | Pending audit | — | Pending | — |
| 524 | Track Blending | Pending audit | — | Pending | — |
| 525 | Adjustment Layers | Pending audit | — | Pending | — |
| 526 | Timeline Versioning | Pending audit | — | Pending | — |
| 527 | Timeline Locking | Pending audit | — | Pending | — |
| 528 | Timeline Backup | Pending audit | — | Pending | — |
| 529 | Timeline Render Cache | Pending audit | — | Pending | — |

### 7. Video Editing & Transform Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 539 | cromostudio.it | Pending audit | — | Pending | — |
| 542 | Every video, image and visual overlay should have its own independent transform controls. | Pending audit | — | Pending | — |

#### 7.1 Position Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 544 | Position X | Pending audit | — | Pending | — |
| 545 | Position Y | Pending audit | — | Pending | — |
| 546 | Position Z (3D-capable workflow) | Pending audit | — | Pending | — |
| 547 | Horizontal Position | Pending audit | — | Pending | — |
| 548 | Vertical Position | Pending audit | — | Pending | — |
| 549 | Manual Drag Positioning | Pending audit | — | Pending | — |
| 550 | Numeric Position Input | Pending audit | — | Pending | — |
| 551 | Position Reset | Pending audit | — | Pending | — |
| 552 | Position Keyframes | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 553 | Center Horizontally | Pending audit | — | Pending | — |
| 554 | Center Vertically | Pending audit | — | Pending | — |
| 555 | Align Left | Pending audit | — | Pending | — |
| 556 | Align Right | Pending audit | — | Pending | — |
| 557 | Align Top | Pending audit | — | Pending | — |
| 558 | Align Bottom | Pending audit | — | Pending | — |
| 559 | Align Center | Pending audit | — | Pending | — |

#### 7.2 Scale Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 561 | Scale X | Pending audit | — | Pending | — |
| 562 | Scale Y | Pending audit | — | Pending | — |
| 563 | Uniform Scale | Pending audit | — | Pending | — |
| 564 | Independent Horizontal Scale | Pending audit | — | Pending | — |
| 565 | Independent Vertical Scale | Pending audit | — | Pending | — |
| 566 | Scale Percentage | Pending audit | — | Pending | — |
| 567 | Width Adjustment | Pending audit | — | Pending | — |
| 568 | Height Adjustment | Pending audit | — | Pending | — |
| 569 | Lock Aspect Ratio | Pending audit | — | Pending | — |
| 570 | Unlock Aspect Ratio | Pending audit | — | Pending | — |
| 571 | Fit to Canvas | Pending audit | — | Pending | — |
| 572 | Fill Canvas | Pending audit | — | Pending | — |
| 573 | Original Size | Pending audit | — | Pending | — |
| 574 | Scale Reset | Pending audit | — | Pending | — |
| 575 | Scale Keyframes | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |

#### 7.3 Rotation Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 577 | Rotation Angle | Pending audit | — | Pending | — |
| 578 | Rotate 90° Clockwise | Pending audit | — | Pending | — |
| 579 | Rotate 90° Counterclockwise | Pending audit | — | Pending | — |
| 580 | Rotate 180° | Pending audit | — | Pending | — |
| 581 | Free Rotation | Pending audit | — | Pending | — |
| 582 | Horizontal Flip | Pending audit | — | Pending | — |
| 583 | Vertical Flip | Pending audit | — | Pending | — |
| 584 | Rotation Reset | Pending audit | — | Pending | — |
| 585 | Rotation Keyframes | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |

#### 7.4 Anchor Point Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 587 | Anchor Point X | Pending audit | — | Pending | — |
| 588 | Anchor Point Y | Pending audit | — | Pending | — |
| 589 | Move Anchor Point | Pending audit | — | Pending | — |
| 590 | Center Anchor Point | Pending audit | — | Pending | — |
| 591 | Custom Pivot Point | Pending audit | — | Pending | — |
| 592 | Anchor Point Reset | Pending audit | — | Pending | — |

#### 7.5 Crop Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 594 | Crop Left | Partial | lib/clip_render_filters.dart, lib/video_timeline.dart | Desktop crop, reverse and freeze pixel tests | Crop passed the desktop pixel fixture. Android decoding pending. |
| 595 | Crop Right | Partial | lib/clip_render_filters.dart, lib/video_timeline.dart | Desktop crop, reverse and freeze pixel tests | Crop passed the desktop pixel fixture. Android decoding pending. |
| 596 | Crop Top | Partial | lib/clip_render_filters.dart, lib/video_timeline.dart | Desktop crop, reverse and freeze pixel tests | Crop passed the desktop pixel fixture. Android decoding pending. |
| 597 | Crop Bottom | Partial | lib/clip_render_filters.dart, lib/video_timeline.dart | Desktop crop, reverse and freeze pixel tests | Crop passed the desktop pixel fixture. Android decoding pending. |
| 598 | Free Crop | Pending audit | — | Pending | — |
| 599 | Custom Crop | Pending audit | — | Pending | — |
| 600 | Aspect Ratio Crop | Pending audit | — | Pending | — |
| 601 | Crop Reset | Pending audit | — | Pending | — |
| 602 | Crop Preview | Pending audit | — | Pending | — |
| 603 | Crop Keyframes | Pending audit | — | Pending | — |

#### 7.6 Additional Transform Properties

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 605 | Opacity | Pending audit | — | Pending | — |
| 606 | Transparency | Pending audit | — | Pending | — |
| 607 | Horizontal Skew | Pending audit | — | Pending | — |
| 608 | Vertical Skew | Pending audit | — | Pending | — |
| 609 | Perspective | Pending audit | — | Pending | — |
| 610 | Corner Pin | Pending audit | — | Pending | — |
| 611 | Distortion | Pending audit | — | Pending | — |
| 612 | Position Interpolation | Pending audit | — | Pending | — |
| 613 | Scale Interpolation | Pending audit | — | Pending | — |
| 614 | Rotation Interpolation | Pending audit | — | Pending | — |
| 615 | Transform Presets | Pending audit | — | Pending | — |

### 8. Text & Typography Editor

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 625 | capcut.com | Pending audit | — | Pending | — |
| 628 | This module should be extremely detailed. Text editing is one of the most frequently used features in modern editing applications. | Pending audit | — | Pending | — |

#### 8.1 Text Creation

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 630 | Add Text | Pending audit | — | Pending | — |
| 631 | Add Default Text | Pending audit | — | Pending | — |
| 632 | Add Heading | Pending audit | — | Pending | — |
| 633 | Add Subheading | Pending audit | — | Pending | — |
| 634 | Add Body Text | Pending audit | — | Pending | — |
| 635 | Add Lower Third | Pending audit | — | Pending | — |
| 636 | Add End Credits | Pending audit | — | Pending | — |
| 637 | Add Opening Title | Pending audit | — | Pending | — |
| 638 | Add Animated Title | Pending audit | — | Pending | — |
| 639 | Add Text Overlay | Pending audit | — | Pending | — |
| 640 | Add Vertical Text | Pending audit | — | Pending | — |
| 641 | Add Curved Text | Pending audit | — | Pending | — |
| 642 | Add Text Box | Pending audit | — | Pending | — |
| 643 | Add Text from Clipboard | Pending audit | — | Pending | — |
| 644 | Edit Text Content | Pending audit | — | Pending | — |
| 645 | Duplicate Text | Pending audit | — | Pending | — |
| 646 | Delete Text | Pending audit | — | Pending | — |

#### 8.2 Font Family & Font Management

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 648 | Your app should support custom fonts and a searchable font library. | Pending audit | — | Pending | — |
| 650 | Professional font families to consider: | Pending audit | — | Pending | — |
| 651 | Font name · Style / usage | Pending audit | — | Pending | — |
| 652 | Inter · Modern UI and clean titles | Pending audit | — | Pending | — |
| 653 | Roboto · General-purpose typography | Pending audit | — | Pending | — |
| 654 | Arial · Standard text | Pending audit | — | Pending | — |
| 655 | Helvetica Neue · Professional clean design | Pending audit | — | Pending | — |
| 656 | Montserrat · Bold headings | Pending audit | — | Pending | — |
| 657 | Poppins · Modern social media content | Pending audit | — | Pending | — |
| 658 | Open Sans · Readable captions | Pending audit | — | Pending | — |
| 659 | Lato · General typography | Pending audit | — | Pending | — |
| 660 | Nunito Sans · Friendly titles | Pending audit | — | Pending | — |
| 661 | Manrope · Modern headings | Pending audit | — | Pending | — |
| 662 | Oswald · Strong cinematic titles | Pending audit | — | Pending | — |
| 663 | Bebas Neue · Bold uppercase titles | Pending audit | — | Pending | — |
| 664 | Anton · Heavy headlines | Pending audit | — | Pending | — |
| 665 | Impact · Strong short-form captions | Pending audit | — | Pending | — |
| 666 | Archivo Black · Bold display text | Pending audit | — | Pending | — |
| 667 | League Spartan · Headlines | Pending audit | — | Pending | — |
| 668 | Playfair Display · Elegant titles | Pending audit | — | Pending | — |
| 669 | Merriweather · Editorial text | Pending audit | — | Pending | — |
| 670 | Cormorant Garamond · Cinematic typography | Pending audit | — | Pending | — |
| 671 | Cinzel · Dramatic titles | Pending audit | — | Pending | — |
| 672 | Fira Code · Monospaced text | Pending audit | — | Pending | — |
| 673 | JetBrains Mono · Technical text | Pending audit | — | Pending | — |
| 674 | Source Sans 3 · General typography | Pending audit | — | Pending | — |
| 675 | Source Serif 4 · Serif typography | Pending audit | — | Pending | — |
| 676 | IBM Plex Sans · Professional typography | Pending audit | — | Pending | — |
| 677 | Raleway · Elegant modern text | Pending audit | — | Pending | — |
| 678 | DM Sans · Modern content | Pending audit | — | Pending | — |
| 679 | Space Grotesk · Contemporary titles | Pending audit | — | Pending | — |
| 680 | Bebas Neue · Sports and action titles | Pending audit | — | Pending | — |
| 681 | Anton · Short-form video headlines | Pending audit | — | Pending | — |
| 683 | Font management features: | Pending audit | — | Pending | — |
| 684 | Font Search | Pending audit | — | Pending | — |
| 685 | Font Preview | Pending audit | — | Pending | — |
| 686 | Font Categories | Pending audit | — | Pending | — |
| 687 | Font Favorites | Pending audit | — | Pending | — |
| 688 | Recently Used Fonts | Pending audit | — | Pending | — |
| 689 | Download Fonts | Pending audit | — | Pending | — |
| 690 | Import Custom Fonts | Partial | lib/cutpro_fonts.dart, lib/text_overlay_renderer.dart, lib/gallery_export_service.dart | Font-signature, persistence and slide timing tests | TTF/OTF import and a slide-up animation. Android font appearance and other presets pending. |
| 691 | Install Font | Pending audit | — | Pending | — |
| 692 | Remove Font | Pending audit | — | Pending | — |
| 693 | Font Family | Pending audit | — | Pending | — |
| 694 | Font Weight | Pending audit | — | Pending | — |
| 695 | Font Style | Pending audit | — | Pending | — |
| 696 | Font Size | Partial | lib/text_overlay_renderer.dart, lib/timeline_editor_screen.dart | Proportional text layout widget test | Individual style and rendered pixel checks pending. |
| 697 | Font Variants | Pending audit | — | Pending | — |
| 698 | Variable Font Axes | Pending audit | — | Pending | — |
| 699 | Font Fallback | Pending audit | — | Pending | — |
| 700 | Font Compatibility Check | Pending audit | — | Pending | — |

#### 8.3 Font Weight & Styles

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 702 | Thin (100) | Pending audit | — | Pending | — |
| 703 | Extra Light (200) | Pending audit | — | Pending | — |
| 704 | Light (300) | Pending audit | — | Pending | — |
| 705 | Regular (400) | Pending audit | — | Pending | — |
| 706 | Medium (500) | Pending audit | — | Pending | — |
| 707 | Semi Bold (600) | Pending audit | — | Pending | — |
| 708 | Bold (700) | Pending audit | — | Pending | — |
| 709 | Extra Bold (800) | Pending audit | — | Pending | — |
| 710 | Black (900) | Pending audit | — | Pending | — |
| 711 | Italic | Pending audit | — | Pending | — |
| 712 | Bold Italic | Pending audit | — | Pending | — |
| 713 | Underline | Pending audit | — | Pending | — |
| 714 | Strikethrough | Pending audit | — | Pending | — |
| 715 | Uppercase | Pending audit | — | Pending | — |
| 716 | Lowercase | Pending audit | — | Pending | — |
| 717 | Title Case | Pending audit | — | Pending | — |

#### 8.4 Text Position & Alignment

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 719 | Position X | Pending audit | — | Pending | — |
| 720 | Position Y | Pending audit | — | Pending | — |
| 721 | Horizontal Alignment | Pending audit | — | Pending | — |
| 722 | Vertical Alignment | Pending audit | — | Pending | — |
| 723 | Left Alignment | Pending audit | — | Pending | — |
| 724 | Center Alignment | Pending audit | — | Pending | — |
| 725 | Right Alignment | Pending audit | — | Pending | — |
| 726 | Top Alignment | Pending audit | — | Pending | — |
| 727 | Middle Alignment | Pending audit | — | Pending | — |
| 728 | Bottom Alignment | Pending audit | — | Pending | — |
| 729 | Text Rotation | Pending audit | — | Pending | — |
| 730 | Text Scale | Pending audit | — | Pending | — |
| 731 | Text Width | Pending audit | — | Pending | — |
| 732 | Text Height | Pending audit | — | Pending | — |
| 733 | Text Padding | Pending audit | — | Pending | — |
| 734 | Text Margins | Pending audit | — | Pending | — |
| 735 | Text Anchor Point | Pending audit | — | Pending | — |
| 736 | Manual Text Positioning | Pending audit | — | Pending | — |
| 737 | Snap to Center | Pending audit | — | Pending | — |
| 738 | Snap to Guides | Pending audit | — | Pending | — |
| 739 | Manual Dragging | Pending audit | — | Pending | — |
| 740 | Text Bounding Box | Pending audit | — | Pending | — |
| 741 | Text Resize Handles | Pending audit | — | Pending | — |

#### 8.5 Text Color & Appearance

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 743 | Font Color | Pending audit | — | Pending | — |
| 744 | Solid Color | Pending audit | — | Pending | — |
| 745 | Gradient Color | Pending audit | — | Pending | — |
| 746 | Linear Gradient | Pending audit | — | Pending | — |
| 747 | Radial Gradient | Pending audit | — | Pending | — |
| 748 | Gradient Angle | Pending audit | — | Pending | — |
| 749 | Gradient Stops | Pending audit | — | Pending | — |
| 750 | Gradient Opacity | Pending audit | — | Pending | — |
| 751 | Color Picker | Pending audit | — | Pending | — |
| 752 | Eyedropper Tool | Pending audit | — | Pending | — |
| 753 | Custom HEX Color | Pending audit | — | Pending | — |
| 754 | RGB Color | Pending audit | — | Pending | — |
| 755 | HSL Color | Pending audit | — | Pending | — |
| 756 | RGBA Color | Pending audit | — | Pending | — |
| 757 | Preset Colors | Pending audit | — | Pending | — |
| 758 | Recent Colors | Pending audit | — | Pending | — |
| 759 | Brand Colors | Pending audit | — | Pending | — |

#### 8.6 Text Stroke & Outline

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 761 | Stroke Enable/Disable | Pending audit | — | Pending | — |
| 762 | Stroke Color | Pending audit | — | Pending | — |
| 763 | Stroke Width | Pending audit | — | Pending | — |
| 764 | Stroke Position | Pending audit | — | Pending | — |
| 765 | Inner Stroke | Pending audit | — | Pending | — |
| 766 | Outer Stroke | Pending audit | — | Pending | — |
| 767 | Stroke Opacity | Pending audit | — | Pending | — |
| 768 | Stroke Blur | Pending audit | — | Pending | — |
| 769 | Multiple Outlines | Pending audit | — | Pending | — |

#### 8.7 Text Shadow

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 771 | Shadow Enable/Disable | Pending audit | — | Pending | — |
| 772 | Shadow Color | Pending audit | — | Pending | — |
| 773 | Shadow Opacity | Pending audit | — | Pending | — |
| 774 | Shadow Blur | Pending audit | — | Pending | — |
| 775 | Shadow Distance | Pending audit | — | Pending | — |
| 776 | Shadow Angle | Pending audit | — | Pending | — |
| 777 | Shadow X Offset | Pending audit | — | Pending | — |
| 778 | Shadow Y Offset | Pending audit | — | Pending | — |
| 779 | Shadow Spread | Pending audit | — | Pending | — |
| 780 | Shadow Presets | Pending audit | — | Pending | — |

#### 8.8 Text Background

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 782 | Background Enable/Disable | Pending audit | — | Pending | — |
| 783 | Background Color | Pending audit | — | Pending | — |
| 784 | Background Opacity | Pending audit | — | Pending | — |
| 785 | Background Padding | Pending audit | — | Pending | — |
| 786 | Background Width | Pending audit | — | Pending | — |
| 787 | Background Height | Pending audit | — | Pending | — |
| 788 | Background Corner Radius | Pending audit | — | Pending | — |
| 789 | Background Blur | Pending audit | — | Pending | — |
| 790 | Background Gradient | Pending audit | — | Pending | — |
| 791 | Background Position | Pending audit | — | Pending | — |

#### 8.9 Typography Spacing

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 793 | Letter Spacing | Partial | lib/text_overlay_renderer.dart, lib/video_timeline.dart, lib/editor_library.dart | Saved RTL direction and typography, frame-clock stepping and caption envelope tests | Frame stepping uses the output timeline clock and native seeks remain unverified. Full type shaping and presets are incomplete. |
| 794 | Character Spacing | Pending audit | — | Pending | — |
| 795 | Word Spacing | Pending audit | — | Pending | — |
| 796 | Line Spacing | Pending audit | — | Pending | — |
| 797 | Paragraph Spacing | Pending audit | — | Pending | — |
| 798 | Line Height | Partial | lib/text_overlay_renderer.dart, lib/video_timeline.dart, lib/editor_library.dart | Saved RTL direction and typography, frame-clock stepping and caption envelope tests | Frame stepping uses the output timeline clock and native seeks remain unverified. Full type shaping and presets are incomplete. |
| 799 | Text Wrapping | Pending audit | — | Pending | — |
| 800 | Auto Fit Text | Pending audit | — | Pending | — |
| 801 | Text Overflow | Pending audit | — | Pending | — |
| 802 | Manual Line Breaks | Pending audit | — | Pending | — |

#### 8.10 Text Animation

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 804 | Fade In | Partial | lib/text_overlay_renderer.dart, lib/video_timeline.dart, lib/editor_library.dart | Saved RTL direction and typography, frame-clock stepping and caption envelope tests | Frame stepping uses the output timeline clock and native seeks remain unverified. Full type shaping and presets are incomplete. |
| 805 | Fade Out | Partial | lib/text_overlay_renderer.dart, lib/video_timeline.dart, lib/editor_library.dart | Saved RTL direction and typography, frame-clock stepping and caption envelope tests | Frame stepping uses the output timeline clock and native seeks remain unverified. Full type shaping and presets are incomplete. |
| 806 | Slide In | Partial | lib/editor_library.dart, lib/text_overlay_renderer.dart, lib/timeline_editor_screen.dart | Directional animation shares preview and export values. Search UI and archive validation passed. | Directional entries and five caption styles. Complete in/out/loop catalogs and device appearance remain open. |
| 807 | Slide Out | Pending audit | — | Pending | — |
| 808 | Zoom In | Pending audit | — | Pending | — |
| 809 | Zoom Out | Pending audit | — | Pending | — |
| 810 | Pop Up | Pending audit | — | Pending | — |
| 811 | Typewriter | Pending audit | — | Pending | — |
| 812 | Word-by-Word | Partial | lib/offline_caption_data.dart, lib/offline_caption_dialog.dart, lib/gallery_export_service.dart | 120 valid animated cues persisted by decoder, FFmpeg timeline mix and prior English and Urdu model fixtures | Missing or uncertain word timestamps fall back to phrases. Large projects can need several compositing passes. Android runtime pending. |
| 813 | Letter-by-Letter | Pending audit | — | Pending | — |
| 814 | Bounce | Pending audit | — | Pending | — |
| 815 | Shake | Pending audit | — | Pending | — |
| 816 | Blur In | Pending audit | — | Pending | — |
| 817 | Blur Out | Pending audit | — | Pending | — |
| 818 | Rotate In | Pending audit | — | Pending | — |
| 819 | Rotate Out | Pending audit | — | Pending | — |
| 820 | Tracking Animation | Pending audit | — | Pending | — |
| 821 | Scale Animation | Pending audit | — | Pending | — |
| 822 | Position Animation | Pending audit | — | Pending | — |
| 823 | Opacity Animation | Pending audit | — | Pending | — |
| 824 | Custom Keyframe Animation | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |

#### 8.11 Text Effects

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 826 | Glow | Pending audit | — | Pending | — |
| 827 | Neon | Pending audit | — | Pending | — |
| 828 | 3D Text | Pending audit | — | Pending | — |
| 829 | Bevel | Pending audit | — | Pending | — |
| 830 | Emboss | Pending audit | — | Pending | — |
| 831 | Extrusion | Pending audit | — | Pending | — |
| 832 | Reflection | Pending audit | — | Pending | — |
| 833 | Gradient Fill | Pending audit | — | Pending | — |
| 834 | Glitch Text | Pending audit | — | Pending | — |
| 835 | RGB Split | Pending audit | — | Pending | — |
| 836 | Motion Blur | Pending audit | — | Pending | — |
| 837 | Distortion | Pending audit | — | Pending | — |
| 838 | Wave Text | Pending audit | — | Pending | — |
| 839 | Curved Text | Pending audit | — | Pending | — |
| 840 | Text Masking | Pending audit | — | Pending | — |
| 841 | Text Reveal | Pending audit | — | Pending | — |
| 842 | Text Behind Subject | Pending audit | — | Pending | — |
| 843 | Text Follow Motion | Pending audit | — | Pending | — |

#### 8.12 Text Presets & Templates

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 845 | Cinematic Titles | Pending audit | — | Pending | — |
| 846 | Minimal Titles | Pending audit | — | Pending | — |
| 847 | Modern Titles | Pending audit | — | Pending | — |
| 848 | Gaming Titles | Pending audit | — | Pending | — |
| 849 | Podcast Titles | Pending audit | — | Pending | — |
| 850 | News Titles | Pending audit | — | Pending | — |
| 851 | Documentary Titles | Pending audit | — | Pending | — |
| 852 | Sports Titles | Pending audit | — | Pending | — |
| 853 | Movie Titles | Pending audit | — | Pending | — |
| 854 | Lower Thirds | Pending audit | — | Pending | — |
| 855 | Social Media Captions | Pending audit | — | Pending | — |
| 856 | Animated Captions | Pending audit | — | Pending | — |
| 857 | End Credits | Pending audit | — | Pending | — |
| 858 | Opening Credits | Pending audit | — | Pending | — |
| 859 | Callout Text | Pending audit | — | Pending | — |
| 860 | Name Tags | Pending audit | — | Pending | — |
| 861 | Location Labels | Pending audit | — | Pending | — |
| 862 | Speech Bubbles | Pending audit | — | Pending | — |

### 9. Subtitle & Caption Editor

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 872 | app.offerratings.com | Pending audit | — | Pending | — |

#### 9.1 Subtitle Creation

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 876 | Manual Subtitles | Pending audit | — | Pending | — |
| 877 | Automatic Subtitles | Partial | speech_core.cpp, OfflineCaptionChannel.kt, lib/offline_caption_dialog.dart | Matched five-recording Urdu decoder comparison, Flutter caption timing tests, Android ABI assembly | Beam four depends on memory. Recognition varies with recording and model. Android runtime and memory measurements pending. |
| 878 | Speech-to-Text | Partial | speech_core.cpp, OfflineCaptionChannel.kt, lib/offline_caption_dialog.dart | Matched five-recording Urdu decoder comparison, Flutter caption timing tests, Android ABI assembly | Beam four depends on memory. Recognition varies with recording and model. Android runtime and memory measurements pending. |
| 879 | Auto Caption Generation | Partial | lib/offline_caption_dialog.dart, OfflineCaptionChannel.kt, speech_core.cpp | Actual Urdu review on Android. Isolated speed, caption accuracy, timing and cancellation retests on the handset. | Styled Gallery export and three cue times verified. Foreground Cancel and retry reached a new Urdu review with recorded progress on the optimized build. Tester confirmed overlap replacement. The synchronization build adds audio alignment and editable start/end times. Listening acceptance for the new preview and export remains open. |
| 880 | Multi-Language Recognition | Partial | speech_core.cpp, OfflineCaptionChannel.kt, lib/offline_caption_dialog.dart | Matched five-recording Urdu decoder comparison, Flutter caption timing tests, Android ABI assembly | Beam four depends on memory. Recognition varies with recording and model. Android runtime and memory measurements pending. |
| 881 | Subtitle Translation | Pending audit | — | Pending | — |
| 882 | Subtitle Import | Pending audit | — | Pending | — |
| 883 | Subtitle Export | Pending audit | — | Pending | — |
| 884 | SRT Support | Partial | lib/srt_captions.dart, lib/timeline_editor_screen.dart | test/srt_captions_test.dart | UTF-8 SRT interchange and timed text. Android file picker and subtitle layout need phone verification. |
| 885 | VTT Support | Pending audit | — | Pending | — |
| 886 | ASS Support | Pending audit | — | Pending | — |
| 887 | SSA Support | Pending audit | — | Pending | — |
| 888 | Subtitle Track | Pending audit | — | Pending | — |
| 889 | Subtitle Segmentation | Pending audit | — | Pending | — |

#### 9.2 Subtitle Editing

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 891 | Edit Subtitle Text | Pending audit | — | Pending | — |
| 892 | Subtitle Start Time | Pending audit | — | Pending | — |
| 893 | Subtitle End Time | Pending audit | — | Pending | — |
| 894 | Subtitle Duration | Pending audit | — | Pending | — |
| 895 | Split Subtitle | Pending audit | — | Pending | — |
| 896 | Merge Subtitles | Pending audit | — | Pending | — |
| 897 | Delete Subtitle | Pending audit | — | Pending | — |
| 898 | Duplicate Subtitle | Pending audit | — | Pending | — |
| 899 | Subtitle Alignment | Pending audit | — | Pending | — |
| 900 | Subtitle Position | Pending audit | — | Pending | — |
| 901 | Subtitle Timing Adjustment | Pending audit | — | Pending | — |
| 902 | Word-Level Timing | Partial | speech_core.cpp, OfflineCaptionChannel.kt, lib/offline_caption_dialog.dart | Matched five-recording Urdu decoder comparison, Flutter caption timing tests, Android ABI assembly | Beam four depends on memory. Recognition varies with recording and model. Android runtime and memory measurements pending. |
| 903 | Sentence-Level Timing | Pending audit | — | Pending | — |
| 904 | Subtitle Synchronization | Pending audit | — | Pending | — |

#### 9.3 Subtitle Styling

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 906 | Font Family | Pending audit | — | Pending | — |
| 907 | Font Size | Pending audit | — | Pending | — |
| 908 | Font Weight | Pending audit | — | Pending | — |
| 909 | Font Color | Pending audit | — | Pending | — |
| 910 | Text Stroke | Pending audit | — | Pending | — |
| 911 | Text Shadow | Pending audit | — | Pending | — |
| 912 | Background Color | Pending audit | — | Pending | — |
| 913 | Background Opacity | Pending audit | — | Pending | — |
| 914 | Highlight Active Word | Pending audit | — | Pending | — |
| 915 | Karaoke Captions | Pending audit | — | Pending | — |
| 916 | Word-by-Word Highlight | Partial | lib/offline_caption_data.dart, lib/offline_caption_dialog.dart, lib/gallery_export_service.dart | 120 valid animated cues persisted by decoder, FFmpeg timeline mix and prior English and Urdu model fixtures | Missing or uncertain word timestamps fall back to phrases. Large projects can need several compositing passes. Android runtime pending. |
| 917 | Subtitle Animation | Pending audit | — | Pending | — |
| 918 | Subtitle Presets | Partial | lib/text_overlay_renderer.dart, lib/video_timeline.dart, lib/editor_library.dart | Saved RTL direction and typography, frame-clock stepping and caption envelope tests | Frame stepping uses the output timeline clock and native seeks remain unverified. Full type shaping and presets are incomplete. |
| 919 | Safe Area Positioning | Pending audit | — | Pending | — |

### 10. Audio Editing & Sound Engineering

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 929 | tvtechnology.com | Pending audit | — | Pending | — |
| 932 | Audio quality is just as important as video quality. | Pending audit | — | Pending | — |

#### 10.1 Audio Import & Management

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 934 | Import Music | Pending audit | — | Pending | — |
| 935 | Import Sound Effects | Pending audit | — | Pending | — |
| 936 | Import Voiceover | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart, EditorMediaChannel.kt | Audio-mix unit tests and desktop FFmpeg overlap test | Android playback sync and device-specific behavior pending. |
| 937 | Import Podcast Audio | Pending audit | — | Pending | — |
| 938 | Import Recorded Audio | Pending audit | — | Pending | — |
| 939 | Import WAV | Pending audit | — | Pending | — |
| 940 | Import MP3 | Pending audit | — | Pending | — |
| 941 | Import AAC | Pending audit | — | Pending | — |
| 942 | Import FLAC | Pending audit | — | Pending | — |
| 943 | Import M4A | Pending audit | — | Pending | — |
| 944 | Audio Library | Pending audit | — | Pending | — |
| 945 | Sound Effects Library | Pending audit | — | Pending | — |
| 946 | Music Library | Pending audit | — | Pending | — |
| 947 | Voiceover Library | Pending audit | — | Pending | — |
| 948 | Audio Waveform Display | Partial | lib/timeline_editor_screen.dart, lib/timeline_media.dart | Shared timeline tests and real FFmpeg waveform fixture | Centered playhead, source images, and waveform panels. Android scroll and performance pending. |
| 949 | Audio Peak Display | Pending audit | — | Pending | — |

#### 10.2 Basic Audio Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 951 | Volume | Pending audit | — | Pending | — |
| 952 | Gain | Pending audit | — | Pending | — |
| 953 | Mute | Pending audit | — | Pending | — |
| 954 | Solo | Pending audit | — | Pending | — |
| 955 | Pan Left | Partial | lib/audio_mix.dart, lib/clip_render_filters.dart, lib/timeline_editor_screen.dart | Real stereo sample energy, easing and timing fixtures | Eased auxiliary volume and stereo balance and primary clip volume. Broader audio DSP automation pending. |
| 956 | Pan Right | Partial | lib/audio_mix.dart, lib/clip_render_filters.dart, lib/timeline_editor_screen.dart | Real stereo sample energy, easing and timing fixtures | Eased auxiliary volume and stereo balance and primary clip volume. Broader audio DSP automation pending. |
| 957 | Stereo Balance | Partial | lib/audio_mix.dart, lib/clip_render_filters.dart, lib/timeline_editor_screen.dart | Real stereo sample energy, easing and timing fixtures | Eased auxiliary volume and stereo balance and primary clip volume. Broader audio DSP automation pending. |
| 958 | Audio Fade In | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart, EditorMediaChannel.kt | Audio-mix unit tests and desktop FFmpeg overlap test | Android playback sync and device-specific behavior pending. |
| 959 | Audio Fade Out | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart, EditorMediaChannel.kt | Audio-mix unit tests and desktop FFmpeg overlap test | Android playback sync and device-specific behavior pending. |
| 960 | Audio Trim | Pending audit | — | Pending | — |
| 961 | Audio Split | Pending audit | — | Pending | — |
| 962 | Audio Reverse | Pending audit | — | Pending | — |
| 963 | Audio Speed | Pending audit | — | Pending | — |
| 964 | Audio Pitch | Pending audit | — | Pending | — |
| 965 | Audio Loop | Pending audit | — | Pending | — |
| 966 | Audio Duplicate | Pending audit | — | Pending | — |
| 967 | Audio Synchronization | Pending audit | — | Pending | — |
| 968 | Audio Replacement | Pending audit | — | Pending | — |

#### 10.3 Professional Audio Processing

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 970 | Equalizer (EQ) | Pending audit | — | Pending | — |
| 971 | Parametric EQ | Pending audit | — | Pending | — |
| 972 | Graphic EQ | Pending audit | — | Pending | — |
| 973 | High-Pass Filter | Pending audit | — | Pending | — |
| 974 | Low-Pass Filter | Pending audit | — | Pending | — |
| 975 | Band-Pass Filter | Pending audit | — | Pending | — |
| 976 | Low Shelf | Pending audit | — | Pending | — |
| 977 | High Shelf | Pending audit | — | Pending | — |
| 978 | Compressor | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart | Desktop FFmpeg DSP and sidechain ducking test | Additional audio processing and source-keyed ducking. Android output and full multiband tools pending. |
| 979 | Limiter | Pending audit | — | Pending | — |
| 980 | Noise Gate | Pending audit | — | Pending | — |
| 981 | Expander | Pending audit | — | Pending | — |
| 982 | De-Esser | Pending audit | — | Pending | — |
| 983 | De-Clipper | Pending audit | — | Pending | — |
| 984 | De-Reverb | Pending audit | — | Pending | — |
| 985 | Noise Reduction | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart | Desktop FFmpeg DSP and sidechain ducking test | Additional audio processing and source-keyed ducking. Android output and full multiband tools pending. |
| 986 | Hum Removal | Pending audit | — | Pending | — |
| 987 | Click Removal | Pending audit | — | Pending | — |
| 988 | Distortion | Pending audit | — | Pending | — |
| 989 | Saturation | Pending audit | — | Pending | — |
| 990 | Exciter | Pending audit | — | Pending | — |
| 991 | Stereo Enhancer | Pending audit | — | Pending | — |
| 992 | Loudness Normalization | Pending audit | — | Pending | — |
| 993 | Automatic Gain Control | Pending audit | — | Pending | — |

#### 10.4 Audio Effects

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 995 | Reverb | Pending audit | — | Pending | — |
| 996 | Echo | Pending audit | — | Pending | — |
| 997 | Delay | Pending audit | — | Pending | — |
| 998 | Chorus | Pending audit | — | Pending | — |
| 999 | Flanger | Pending audit | — | Pending | — |
| 1000 | Phaser | Pending audit | — | Pending | — |
| 1001 | Tremolo | Pending audit | — | Pending | — |
| 1002 | Vibrato | Pending audit | — | Pending | — |
| 1003 | Distortion | Pending audit | — | Pending | — |
| 1004 | Pitch Shift | Pending audit | — | Pending | — |
| 1005 | Time Stretch | Pending audit | — | Pending | — |
| 1006 | Voice Changer | Pending audit | — | Pending | — |
| 1007 | Telephone Effect | Pending audit | — | Pending | — |
| 1008 | Radio Effect | Pending audit | — | Pending | — |
| 1009 | Underwater Effect | Pending audit | — | Pending | — |
| 1010 | Robot Voice | Pending audit | — | Pending | — |
| 1011 | Reverse Reverb | Pending audit | — | Pending | — |

#### 10.5 Advanced Audio Features

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1013 | Multi-Track Audio Mixing | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart, EditorMediaChannel.kt | Audio-mix unit tests and desktop FFmpeg overlap test | Android playback sync and device-specific behavior pending. |
| 1014 | Audio Bus | Pending audit | — | Pending | — |
| 1015 | Audio Routing | Pending audit | — | Pending | — |
| 1016 | Send Effects | Pending audit | — | Pending | — |
| 1017 | Return Effects | Pending audit | — | Pending | — |
| 1018 | Sidechain Compression | Pending audit | — | Pending | — |
| 1019 | Automation | Pending audit | — | Pending | — |
| 1020 | Volume Keyframes | Partial | lib/audio_mix.dart, lib/clip_render_filters.dart, lib/timeline_editor_screen.dart | Real stereo sample energy, easing and timing fixtures | Eased auxiliary volume and stereo balance and primary clip volume. Broader audio DSP automation pending. |
| 1021 | Pan Automation | Partial | lib/audio_mix.dart, lib/clip_render_filters.dart, lib/timeline_editor_screen.dart | Real stereo sample energy, easing and timing fixtures | Eased auxiliary volume and stereo balance and primary clip volume. Broader audio DSP automation pending. |
| 1022 | EQ Automation | Pending audit | — | Pending | — |
| 1023 | Audio Ducking | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart | Desktop FFmpeg DSP and sidechain ducking test | Additional audio processing and source-keyed ducking. Android output and full multiband tools pending. |
| 1024 | Dialogue Isolation | Pending audit | — | Pending | — |
| 1025 | Background Noise Removal | Pending audit | — | Pending | — |
| 1026 | Voice Isolation | Pending audit | — | Pending | — |
| 1027 | Stereo to Mono | Pending audit | — | Pending | — |
| 1028 | Mono to Stereo | Pending audit | — | Pending | — |
| 1029 | Channel Mapping | Pending audit | — | Pending | — |
| 1030 | Audio Sync | Pending audit | — | Pending | — |
| 1031 | Phase Correction | Pending audit | — | Pending | — |
| 1032 | Audio Metering | Pending audit | — | Pending | — |
| 1033 | Peak Meter | Pending audit | — | Pending | — |
| 1034 | RMS Meter | Pending audit | — | Pending | — |
| 1035 | LUFS Meter | Pending audit | — | Pending | — |
| 1036 | True Peak Meter | Pending audit | — | Pending | — |
| 1037 | Clipping Detection | Pending audit | — | Pending | — |
| 1038 | Audio Monitoring | Pending audit | — | Pending | — |

#### 10.6 Audio Recording

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1040 | Voiceover Recording | Partial | lib/timeline_editor_screen.dart, EditorMediaChannel.kt | Offline Android build and audio-mix tests | Native recording and microphone permissions need phone verification. |
| 1041 | Microphone Selection | Pending audit | — | Pending | — |
| 1042 | Input Device Selection | Pending audit | — | Pending | — |
| 1043 | Input Monitoring | Pending audit | — | Pending | — |
| 1044 | Recording Level | Pending audit | — | Pending | — |
| 1045 | Record Button | Pending audit | — | Pending | — |
| 1046 | Punch-In Recording | Pending audit | — | Pending | — |
| 1047 | Recording Countdown | Pending audit | — | Pending | — |
| 1048 | Multiple Takes | Pending audit | — | Pending | — |
| 1049 | Take Selection | Pending audit | — | Pending | — |
| 1050 | Audio Recording Waveform | Pending audit | — | Pending | — |

### 11. Transitions Library

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1060 | capcut.com | Pending audit | — | Pending | — |

#### 11.1 Basic Transitions

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1064 | Cross Dissolve | Partial | lib/transition_overlap.dart, lib/video_timeline.dart, lib/gallery_export_service.dart | Real FFmpeg tests for five overlap filters and joined audio/video | One preset per supported family. Overlap bounded by adjacent clip durations. Android runtime pending. |
| 1065 | Dip to Black | Partial | lib/clip_render_filters.dart, lib/gallery_export_service.dart | Desktop FFmpeg dip pixel test | Black and white dips preserve cut timing. Overlapping crossfades and Android timing are pending. |
| 1066 | Dip to White | Partial | lib/clip_render_filters.dart, lib/gallery_export_service.dart | Desktop FFmpeg dip pixel test | Black and white dips preserve cut timing. Overlapping crossfades and Android timing are pending. |
| 1067 | Fade | Pending audit | — | Pending | — |
| 1068 | Fade Through Color | Pending audit | — | Pending | — |
| 1069 | Wipe | Partial | lib/transition_overlap.dart, lib/video_timeline.dart, lib/gallery_export_service.dart | Real FFmpeg tests for five overlap filters and joined audio/video | One preset per supported family. Overlap bounded by adjacent clip durations. Android runtime pending. |
| 1070 | Slide | Partial | lib/transition_overlap.dart, lib/gallery_export_service.dart | Real FFmpeg tests encoded all 12 overlap presets | Preset-based overlap. Device performance and additional transition types remain open. |
| 1071 | Push | Pending audit | — | Pending | — |
| 1072 | Split | Pending audit | — | Pending | — |
| 1073 | Iris | Pending audit | — | Pending | — |
| 1074 | Zoom | Partial | lib/transition_overlap.dart, lib/video_timeline.dart, lib/gallery_export_service.dart | Real FFmpeg tests for five overlap filters and joined audio/video | One preset per supported family. Overlap bounded by adjacent clip durations. Android runtime pending. |
| 1075 | Blur | Partial | lib/transition_overlap.dart, lib/editor_library.dart, lib/gallery_export_service.dart | FFmpeg encoded all nine overlap presets and the assembled transition sequence | Local searchable presets and rendered preview. More sources, variants and mobile timing tests remain open. |
| 1076 | Cross Zoom | Pending audit | — | Pending | — |
| 1077 | Film Dissolve | Pending audit | — | Pending | — |

#### 11.2 Advanced Transitions

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1079 | Glitch Transition | Pending audit | — | Pending | — |
| 1080 | RGB Split Transition | Pending audit | — | Pending | — |
| 1081 | Whip Pan | Pending audit | — | Pending | — |
| 1082 | Motion Blur Transition | Pending audit | — | Pending | — |
| 1083 | Spin Transition | Pending audit | — | Pending | — |
| 1084 | Flash Transition | Pending audit | — | Pending | — |
| 1085 | Light Leak Transition | Pending audit | — | Pending | — |
| 1086 | Film Burn Transition | Pending audit | — | Pending | — |
| 1087 | Zoom Blur | Pending audit | — | Pending | — |
| 1088 | Radial Wipe | Pending audit | — | Pending | — |
| 1089 | Luma Wipe | Pending audit | — | Pending | — |
| 1090 | Mask Transition | Pending audit | — | Pending | — |
| 1091 | Shape Transition | Pending audit | — | Pending | — |
| 1092 | Distortion Transition | Pending audit | — | Pending | — |
| 1093 | Liquid Transition | Pending audit | — | Pending | — |
| 1094 | Morph Transition | Pending audit | — | Pending | — |
| 1095 | Camera Shake Transition | Pending audit | — | Pending | — |
| 1096 | 3D Cube Transition | Pending audit | — | Pending | — |
| 1097 | Page Turn Transition | Pending audit | — | Pending | — |

#### 11.3 Transition Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1099 | Transition Duration | Partial | lib/transition_overlap.dart, lib/video_timeline.dart, lib/gallery_export_service.dart | Real FFmpeg tests for five overlap filters and joined audio/video | One preset per supported family. Overlap bounded by adjacent clip durations. Android runtime pending. |
| 1100 | Transition Position | Pending audit | — | Pending | — |
| 1101 | Transition Direction | Pending audit | — | Pending | — |
| 1102 | Transition Intensity | Pending audit | — | Pending | — |
| 1103 | Transition Speed | Pending audit | — | Pending | — |
| 1104 | Transition Alignment | Pending audit | — | Pending | — |
| 1105 | Transition Preview | Pending audit | — | Pending | — |
| 1106 | Transition Presets | Partial | lib/transition_overlap.dart, lib/gallery_export_service.dart | Real FFmpeg tests encoded all 12 overlap presets | Preset-based overlap. Device performance and additional transition types remain open. |
| 1107 | Custom Transition | Pending audit | — | Pending | — |
| 1108 | Transition Keyframes | Pending audit | — | Pending | — |

### 12. Video Effects & VFX Library

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1118 | autocad123.vn | Pending audit | — | Pending | — |

#### 12.1 Blur Effects

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1122 | Gaussian Blur | Partial | lib/render_look.dart, lib/clip_render_filters.dart | Desktop FFmpeg LUT, hue, channel curve, lightness and sharpen render test | Global HSL, master/RGB midpoint curves, .cube 3D LUT import, Gaussian blur, sharpen and vignette. Per-range controls pending. |
| 1123 | Box Blur | Pending audit | — | Pending | — |
| 1124 | Motion Blur | Pending audit | — | Pending | — |
| 1125 | Directional Blur | Pending audit | — | Pending | — |
| 1126 | Radial Blur | Pending audit | — | Pending | — |
| 1127 | Lens Blur | Pending audit | — | Pending | — |
| 1128 | Zoom Blur | Pending audit | — | Pending | — |
| 1129 | Background Blur | Pending audit | — | Pending | — |
| 1130 | Surface Blur | Pending audit | — | Pending | — |

#### 12.2 Distortion Effects

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1132 | Glitch | Pending audit | — | Pending | — |
| 1133 | RGB Split | Pending audit | — | Pending | — |
| 1134 | Chromatic Aberration | Pending audit | — | Pending | — |
| 1135 | Lens Distortion | Pending audit | — | Pending | — |
| 1136 | Wave Distortion | Pending audit | — | Pending | — |
| 1137 | Ripple | Pending audit | — | Pending | — |
| 1138 | Displacement | Pending audit | — | Pending | — |
| 1139 | Pixelate | Pending audit | — | Pending | — |
| 1140 | Fisheye | Pending audit | — | Pending | — |
| 1141 | Warp | Pending audit | — | Pending | — |
| 1142 | Turbulence | Pending audit | — | Pending | — |
| 1143 | Noise Distortion | Pending audit | — | Pending | — |

#### 12.3 Lighting Effects

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1145 | Glow | Pending audit | — | Pending | — |
| 1146 | Bloom | Pending audit | — | Pending | — |
| 1147 | Lens Flare | Pending audit | — | Pending | — |
| 1148 | Light Rays | Pending audit | — | Pending | — |
| 1149 | Light Leaks | Pending audit | — | Pending | — |
| 1150 | Flash | Pending audit | — | Pending | — |
| 1151 | Exposure Flicker | Pending audit | — | Pending | — |
| 1152 | Spotlight | Pending audit | — | Pending | — |
| 1153 | God Rays | Pending audit | — | Pending | — |
| 1154 | Neon Glow | Pending audit | — | Pending | — |

#### 12.4 Stylized Effects

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1156 | VHS | Pending audit | — | Pending | — |
| 1157 | Retro Film | Pending audit | — | Pending | — |
| 1158 | Film Grain | Partial | lib/render_look.dart, lib/editor_library.dart | Real FFmpeg pixel differences for Film Grain, Warm Highlights, Chroma Offset and Monochrome | Local effect library and intensity. Layer stacks and wider asset collections remain open. |
| 1159 | Old Film | Pending audit | — | Pending | — |
| 1160 | Vintage | Pending audit | — | Pending | — |
| 1161 | Black and White | Pending audit | — | Pending | — |
| 1162 | Sepia | Pending audit | — | Pending | — |
| 1163 | Cartoon | Pending audit | — | Pending | — |
| 1164 | Sketch | Pending audit | — | Pending | — |
| 1165 | Posterize | Pending audit | — | Pending | — |
| 1166 | Duotone | Pending audit | — | Pending | — |
| 1167 | Halftone | Pending audit | — | Pending | — |
| 1168 | Comic Book | Pending audit | — | Pending | — |
| 1169 | Cyberpunk | Pending audit | — | Pending | — |
| 1170 | Cinematic | Pending audit | — | Pending | — |

#### 12.5 Camera Effects

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1172 | Camera Shake | Pending audit | — | Pending | — |
| 1173 | Handheld Camera | Pending audit | — | Pending | — |
| 1174 | Camera Zoom | Pending audit | — | Pending | — |
| 1175 | Camera Pan | Pending audit | — | Pending | — |
| 1176 | Camera Tilt | Pending audit | — | Pending | — |
| 1177 | Camera Roll | Pending audit | — | Pending | — |
| 1178 | Dolly Zoom | Pending audit | — | Pending | — |
| 1179 | Motion Trails | Pending audit | — | Pending | — |
| 1180 | Rolling Shutter Simulation | Pending audit | — | Pending | — |

#### 12.6 Effect Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1182 | Effect Enable/Disable | Pending audit | — | Pending | — |
| 1183 | Effect Intensity | Partial | lib/render_look.dart, lib/clip_render_filters.dart | Desktop FFmpeg LUT, hue, channel curve, lightness and sharpen render test | Global HSL, master/RGB midpoint curves, .cube 3D LUT import, Gaussian blur, sharpen and vignette. Per-range controls pending. |
| 1184 | Effect Opacity | Pending audit | — | Pending | — |
| 1185 | Effect Blend Mode | Pending audit | — | Pending | — |
| 1186 | Effect Duration | Pending audit | — | Pending | — |
| 1187 | Effect Mask | Pending audit | — | Pending | — |
| 1188 | Effect Position | Pending audit | — | Pending | — |
| 1189 | Effect Scale | Pending audit | — | Pending | — |
| 1190 | Effect Rotation | Pending audit | — | Pending | — |
| 1191 | Effect Keyframes | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 1192 | Effect Stacking | Pending audit | — | Pending | — |
| 1193 | Effect Reordering | Pending audit | — | Pending | — |
| 1194 | Effect Copy/Paste | Pending audit | — | Pending | — |
| 1195 | Effect Presets | Pending audit | — | Pending | — |
| 1196 | Effect Reset | Pending audit | — | Pending | — |

### 13. Filters & Color Correction

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1206 | media.io | Pending audit | — | Pending | — |

#### 13.1 Basic Color Adjustment

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1210 | Brightness | Pending audit | — | Pending | — |
| 1211 | Contrast | Pending audit | — | Pending | — |
| 1212 | Exposure | Pending audit | — | Pending | — |
| 1213 | Saturation | Pending audit | — | Pending | — |
| 1214 | Vibrance | Pending audit | — | Pending | — |
| 1215 | Temperature | Pending audit | — | Pending | — |
| 1216 | Tint | Pending audit | — | Pending | — |
| 1217 | Highlights | Pending audit | — | Pending | — |
| 1218 | Shadows | Pending audit | — | Pending | — |
| 1219 | Whites | Pending audit | — | Pending | — |
| 1220 | Blacks | Pending audit | — | Pending | — |
| 1221 | Gamma | Pending audit | — | Pending | — |
| 1222 | Gain | Pending audit | — | Pending | — |
| 1223 | Lift | Pending audit | — | Pending | — |
| 1224 | Midtones | Pending audit | — | Pending | — |
| 1225 | Color Balance | Pending audit | — | Pending | — |

#### 13.2 Advanced Color Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1227 | RGB Color Wheels | Pending audit | — | Pending | — |
| 1228 | Lift Wheel | Pending audit | — | Pending | — |
| 1229 | Gamma Wheel | Pending audit | — | Pending | — |
| 1230 | Gain Wheel | Pending audit | — | Pending | — |
| 1231 | Offset Wheel | Pending audit | — | Pending | — |
| 1232 | Log Wheels | Pending audit | — | Pending | — |
| 1233 | Temperature Control | Pending audit | — | Pending | — |
| 1234 | Tint Control | Pending audit | — | Pending | — |
| 1235 | Hue Adjustment | Pending audit | — | Pending | — |
| 1236 | Saturation Adjustment | Pending audit | — | Pending | — |
| 1237 | Luminance Adjustment | Pending audit | — | Pending | — |
| 1238 | Color Curves | Pending audit | — | Pending | — |
| 1239 | RGB Curves | Partial | lib/render_look.dart, lib/clip_render_filters.dart | Desktop FFmpeg LUT, hue, channel curve, lightness and sharpen render test | Global HSL, master/RGB midpoint curves, .cube 3D LUT import, Gaussian blur, sharpen and vignette. Per-range controls pending. |
| 1240 | Hue vs Hue | Pending audit | — | Pending | — |
| 1241 | Hue vs Saturation | Pending audit | — | Pending | — |
| 1242 | Hue vs Luminance | Pending audit | — | Pending | — |
| 1243 | Luminance vs Saturation | Pending audit | — | Pending | — |
| 1244 | Custom Curves | Pending audit | — | Pending | — |

#### 13.3 HSL Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1246 | Hue | Partial | lib/render_look.dart, lib/clip_render_filters.dart | Desktop FFmpeg LUT, hue, channel curve, lightness and sharpen render test | Global HSL, master/RGB midpoint curves, .cube 3D LUT import, Gaussian blur, sharpen and vignette. Per-range controls pending. |
| 1247 | Saturation | Pending audit | — | Pending | — |
| 1248 | Lightness | Partial | lib/render_look.dart, lib/clip_render_filters.dart | Desktop FFmpeg LUT, hue, channel curve, lightness and sharpen render test | Global HSL, master/RGB midpoint curves, .cube 3D LUT import, Gaussian blur, sharpen and vignette. Per-range controls pending. |
| 1249 | Red Channel | Pending audit | — | Pending | — |
| 1250 | Orange Channel | Pending audit | — | Pending | — |
| 1251 | Yellow Channel | Pending audit | — | Pending | — |
| 1252 | Green Channel | Pending audit | — | Pending | — |
| 1253 | Cyan Channel | Pending audit | — | Pending | — |
| 1254 | Blue Channel | Pending audit | — | Pending | — |
| 1255 | Purple Channel | Pending audit | — | Pending | — |
| 1256 | Magenta Channel | Pending audit | — | Pending | — |
| 1257 | Color Range Selection | Pending audit | — | Pending | — |
| 1258 | Color Isolation | Pending audit | — | Pending | — |

#### 13.4 Professional Color Tools

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1260 | Color Match | Pending audit | — | Pending | — |
| 1261 | White Balance | Pending audit | — | Pending | — |
| 1262 | Auto Color Correction | Pending audit | — | Pending | — |
| 1263 | Color Space Transform | Pending audit | — | Pending | — |
| 1264 | LUT Import | Partial | lib/render_look.dart, lib/clip_render_filters.dart | Desktop FFmpeg LUT, hue, channel curve, lightness and sharpen render test | Global HSL, master/RGB midpoint curves, .cube 3D LUT import, Gaussian blur, sharpen and vignette. Per-range controls pending. |
| 1265 | LUT Export | Pending audit | — | Pending | — |
| 1266 | 3D LUT Support | Pending audit | — | Pending | — |
| 1267 | LUT Preview | Pending audit | — | Pending | — |
| 1268 | LUT Intensity | Pending audit | — | Pending | — |
| 1269 | Film Emulation | Pending audit | — | Pending | — |
| 1270 | Film Grain | Partial | lib/render_look.dart, lib/editor_library.dart | Real FFmpeg pixel differences for Film Grain, Warm Highlights, Chroma Offset and Monochrome | Local effect library and intensity. Layer stacks and wider asset collections remain open. |
| 1271 | Highlight Recovery | Pending audit | — | Pending | — |
| 1272 | Shadow Recovery | Pending audit | — | Pending | — |
| 1273 | Skin Tone Correction | Pending audit | — | Pending | — |
| 1274 | Skin Tone Isolation | Pending audit | — | Pending | — |
| 1275 | Color Warper | Pending audit | — | Pending | — |
| 1276 | HDR Wheels | Pending audit | — | Pending | — |
| 1277 | Color Management | Pending audit | — | Pending | — |

#### 13.5 Color Scopes

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1279 | Waveform Monitor | Pending audit | — | Pending | — |
| 1280 | RGB Parade | Pending audit | — | Pending | — |
| 1281 | Vectorscope | Pending audit | — | Pending | — |
| 1282 | Histogram | Pending audit | — | Pending | — |
| 1283 | CIE Chromaticity | Pending audit | — | Pending | — |
| 1284 | False Color | Pending audit | — | Pending | — |
| 1285 | Skin Tone Indicator | Pending audit | — | Pending | — |
| 1286 | Clipping Warnings | Pending audit | — | Pending | — |

#### 13.6 Filter Library

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1288 | Cinematic | Pending audit | — | Pending | — |
| 1289 | Vintage | Pending audit | — | Pending | — |
| 1290 | Retro | Pending audit | — | Pending | — |
| 1291 | Warm | Pending audit | — | Pending | — |
| 1292 | Cool | Pending audit | — | Pending | — |
| 1293 | Moody | Pending audit | — | Pending | — |
| 1294 | Film | Pending audit | — | Pending | — |
| 1295 | Black and White | Pending audit | — | Pending | — |
| 1296 | Portrait | Pending audit | — | Pending | — |
| 1297 | Landscape | Pending audit | — | Pending | — |
| 1298 | Night | Pending audit | — | Pending | — |
| 1299 | Documentary | Pending audit | — | Pending | — |
| 1300 | Wedding | Pending audit | — | Pending | — |
| 1301 | Fashion | Pending audit | — | Pending | — |
| 1302 | Gaming | Pending audit | — | Pending | — |
| 1303 | Custom Filters | Pending audit | — | Pending | — |

### 14. Animation & Keyframe System

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1313 | videoproc.com | Pending audit | — | Pending | — |
| 1316 | This should be a universal animation engine. Users should be able to animate almost every supported property. | Pending audit | — | Pending | — |

#### 14.1 Keyframe Properties

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1318 | Position X | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1319 | Position Y | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1320 | Position Z | Pending audit | — | Pending | — |
| 1321 | Scale X | Pending audit | — | Pending | — |
| 1322 | Scale Y | Pending audit | — | Pending | — |
| 1323 | Rotation | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1324 | Opacity | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1325 | Anchor Point | Pending audit | — | Pending | — |
| 1326 | Crop | Pending audit | — | Pending | — |
| 1327 | Volume | Pending audit | — | Pending | — |
| 1328 | Pitch | Pending audit | — | Pending | — |
| 1329 | Color | Pending audit | — | Pending | — |
| 1330 | Brightness | Pending audit | — | Pending | — |
| 1331 | Contrast | Pending audit | — | Pending | — |
| 1332 | Saturation | Pending audit | — | Pending | — |
| 1333 | Blur | Pending audit | — | Pending | — |
| 1334 | Effect Intensity | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1335 | Text Position | Pending audit | — | Pending | — |
| 1336 | Text Scale | Pending audit | — | Pending | — |
| 1337 | Text Rotation | Pending audit | — | Pending | — |
| 1338 | Mask Position | Pending audit | — | Pending | — |
| 1339 | Mask Size | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 1340 | Mask Feather | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |

#### 14.2 Keyframe Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1342 | Add Keyframe | Pending audit | — | Pending | — |
| 1343 | Delete Keyframe | Pending audit | — | Pending | — |
| 1344 | Previous Keyframe | Pending audit | — | Pending | — |
| 1345 | Next Keyframe | Pending audit | — | Pending | — |
| 1346 | Move Keyframe | Pending audit | — | Pending | — |
| 1347 | Duplicate Keyframe | Pending audit | — | Pending | — |
| 1348 | Copy Keyframe | Pending audit | — | Pending | — |
| 1349 | Paste Keyframe | Pending audit | — | Pending | — |
| 1350 | Select Multiple Keyframes | Pending audit | — | Pending | — |
| 1351 | Keyframe Interpolation | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 1352 | Keyframe Timing | Pending audit | — | Pending | — |
| 1353 | Keyframe Easing | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 1354 | Keyframe Reset | Pending audit | — | Pending | — |

#### 14.3 Animation Interpolation

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1356 | Linear | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1357 | Ease In | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1358 | Ease Out | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1359 | Ease In Out | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1360 | Hold | Partial | lib/clip_animation.dart, lib/clip_render_filters.dart | Actual FFmpeg eased motion, opacity, saturation and serialization tests | Clip position, uniform scale, rotation, opacity and saturation. Other layer types and the graph editor remain open. |
| 1361 | Bezier | Pending audit | — | Pending | — |
| 1362 | Cubic Bezier | Pending audit | — | Pending | — |
| 1363 | Custom Curve | Pending audit | — | Pending | — |
| 1364 | Smooth | Pending audit | — | Pending | — |
| 1365 | Step | Pending audit | — | Pending | — |
| 1366 | Bounce | Pending audit | — | Pending | — |
| 1367 | Elastic | Pending audit | — | Pending | — |

#### 14.4 Graph Editor

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1369 | Speed Graph | Pending audit | — | Pending | — |
| 1370 | Value Graph | Pending audit | — | Pending | — |
| 1371 | Position Graph | Pending audit | — | Pending | — |
| 1372 | Scale Graph | Pending audit | — | Pending | — |
| 1373 | Rotation Graph | Pending audit | — | Pending | — |
| 1374 | Opacity Graph | Pending audit | — | Pending | — |
| 1375 | Audio Volume Graph | Pending audit | — | Pending | — |
| 1376 | Bezier Handles | Pending audit | — | Pending | — |
| 1377 | Tangent Adjustment | Pending audit | — | Pending | — |
| 1378 | Curve Presets | Pending audit | — | Pending | — |
| 1379 | Graph Zoom | Pending audit | — | Pending | — |
| 1380 | Graph Pan | Pending audit | — | Pending | — |

### 15. Speed Controls & Time Remapping

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1382 | Normal Speed | Pending audit | — | Pending | — |
| 1383 | Slow Motion | Pending audit | — | Pending | — |
| 1384 | Fast Motion | Pending audit | — | Pending | — |
| 1385 | Reverse Playback | Partial | lib/long_reverse.dart, lib/gallery_export_service.dart | Real demuxed reverse video and audio fixture and high-resolution staging guard | Up to 120 source seconds. Staging edge at most 1,440 pixels and temporary slices capped at 320 MiB. Full duration on device remains unmeasured. |
| 1386 | Freeze Frame | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/clip_render_filters.dart | Freeze frame pixel test and duration persistence regression | Adjustable duration from 0.25 to 15 seconds. Native decoding pending. |
| 1387 | Frame Hold | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/clip_render_filters.dart | Freeze frame pixel test and duration persistence regression | Adjustable duration from 0.25 to 15 seconds. Native decoding pending. |
| 1388 | Speed Percentage | Pending audit | — | Pending | — |
| 1389 | Speed Curve | Partial | lib/speed_curve.dart, lib/video_timeline.dart | Real three- and 24-second A/V tempo fixtures and pitch checks | Time-aligned interval tempo updates. Sample accuracy, audio detachment, extreme ramps and long Android renders remain open. |
| 1390 | Speed Ramp | Partial | lib/speed_steps.dart, lib/video_timeline.dart | Five-step continuity and reload regression test | Preset stepped speed changes. Continuous speed curves and Android A/V cut checks pending. |
| 1391 | Custom Speed Points | Pending audit | — | Pending | — |
| 1392 | Smooth Speed Transition | Pending audit | — | Pending | — |
| 1393 | Optical Flow | Pending audit | — | Pending | — |
| 1394 | Frame Blending | Pending audit | — | Pending | — |
| 1395 | Frame Interpolation | Pending audit | — | Pending | — |
| 1396 | Motion Estimation | Pending audit | — | Pending | — |
| 1397 | Variable Frame Rate Handling | Pending audit | — | Pending | — |
| 1398 | Time Remapping | Pending audit | — | Pending | — |
| 1399 | Time Stretch | Pending audit | — | Pending | — |
| 1400 | Duration Adjustment | Pending audit | — | Pending | — |
| 1401 | Preserve Audio Pitch | Pending audit | — | Pending | — |
| 1402 | Speed Curve Presets: | Partial | lib/speed_curve.dart, lib/video_timeline.dart | Real three- and 24-second A/V tempo fixtures and pitch checks | Time-aligned interval tempo updates. Sample accuracy, audio detachment, extreme ramps and long Android renders remain open. |
| 1403 | Montage | Pending audit | — | Pending | — |
| 1404 | Hero | Pending audit | — | Pending | — |
| 1405 | Bullet | Pending audit | — | Pending | — |
| 1406 | Jump Cut | Pending audit | — | Pending | — |
| 1407 | Flash In | Pending audit | — | Pending | — |
| 1408 | Flash Out | Pending audit | — | Pending | — |
| 1409 | Slow In | Pending audit | — | Pending | — |
| 1410 | Slow Out | Pending audit | — | Pending | — |
| 1411 | Custom Curve | Pending audit | — | Pending | — |

### 16. Masking & Compositing

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1421 | tutkit.com | Pending audit | — | Pending | — |

#### 16.1 Mask Types

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1425 | Rectangle Mask | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Desktop FFmpeg diamond feather and green-key pixel test | Circle, diamond and rounded rectangle masks, plus green keying on video overlays. Arbitrary masks and blend modes pending. |
| 1426 | Ellipse Mask | Pending audit | — | Pending | — |
| 1427 | Circle Mask | Pending audit | — | Pending | — |
| 1428 | Polygon Mask | Pending audit | — | Pending | — |
| 1429 | Pen Mask | Pending audit | — | Pending | — |
| 1430 | Freehand Mask | Pending audit | — | Pending | — |
| 1431 | Bezier Mask | Pending audit | — | Pending | — |
| 1432 | Linear Mask | Pending audit | — | Pending | — |
| 1433 | Radial Mask | Pending audit | — | Pending | — |
| 1434 | Gradient Mask | Pending audit | — | Pending | — |
| 1435 | Luma Mask | Pending audit | — | Pending | — |
| 1436 | Alpha Mask | Pending audit | — | Pending | — |
| 1437 | Image Mask | Pending audit | — | Pending | — |
| 1438 | Text Mask | Pending audit | — | Pending | — |
| 1439 | Custom Shape Mask | Pending audit | — | Pending | — |

#### 16.2 Mask Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1441 | Mask Position | Pending audit | — | Pending | — |
| 1442 | Mask Scale | Pending audit | — | Pending | — |
| 1443 | Mask Rotation | Pending audit | — | Pending | — |
| 1444 | Mask Width | Pending audit | — | Pending | — |
| 1445 | Mask Height | Pending audit | — | Pending | — |
| 1446 | Mask Feather | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 1447 | Mask Expansion | Pending audit | — | Pending | — |
| 1448 | Mask Opacity | Pending audit | — | Pending | — |
| 1449 | Mask Invert | Pending audit | — | Pending | — |
| 1450 | Mask Tracking | Pending audit | — | Pending | — |
| 1451 | Mask Animation | Pending audit | — | Pending | — |
| 1452 | Mask Keyframes | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 1453 | Mask Path Editing | Pending audit | — | Pending | — |
| 1454 | Add Mask Points | Pending audit | — | Pending | — |
| 1455 | Remove Mask Points | Pending audit | — | Pending | — |
| 1456 | Move Mask Points | Pending audit | — | Pending | — |

#### 16.3 Compositing Features

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1458 | Alpha Compositing | Pending audit | — | Pending | — |
| 1459 | Layer Compositing | Pending audit | — | Pending | — |
| 1460 | Blend Modes | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Real FFmpeg output tested for all six modes including alpha, active duration and unaffected surrounding pixels | Multiply, Screen, Overlay, Darken, Lighten and Difference on visual layers. Additional blend modes and phone verification open. |
| 1461 | Track Matte | Pending audit | — | Pending | — |
| 1462 | Alpha Matte | Pending audit | — | Pending | — |
| 1463 | Luma Matte | Pending audit | — | Pending | — |
| 1464 | Chroma Key | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Desktop FFmpeg diamond feather and green-key pixel test | Circle, diamond and rounded rectangle masks, plus green keying on video overlays. Arbitrary masks and blend modes pending. |
| 1465 | Green Screen Removal | Pending audit | — | Pending | — |
| 1466 | Blue Screen Removal | Pending audit | — | Pending | — |
| 1467 | Background Removal | Partial | TemporalMask.kt, OfflineImageChannel.kt, lib/person_sequence.dart | Two native mask unit tests plus Flutter persistence and desktop alpha rendering | People only. 6/12/24 fps modes up to 60/30/20 seconds. Device quality, RAM and heat pending. |
| 1468 | Rotoscoping | Pending audit | — | Pending | — |
| 1469 | Edge Refinement | Pending audit | — | Pending | — |
| 1470 | Spill Suppression | Pending audit | — | Pending | — |
| 1471 | Foreground Isolation | Pending audit | — | Pending | — |
| 1472 | Background Replacement | Pending audit | — | Pending | — |
| 1473 | Picture in Picture | Pending audit | — | Pending | — |

#### 16.4 Blend Modes

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1475 | Normal | Pending audit | — | Pending | — |
| 1476 | Multiply | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Real FFmpeg output tested for all six modes including alpha, active duration and unaffected surrounding pixels | Multiply, Screen, Overlay, Darken, Lighten and Difference on visual layers. Additional blend modes and phone verification open. |
| 1477 | Screen | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Real FFmpeg output tested for all six modes including alpha, active duration and unaffected surrounding pixels | Multiply, Screen, Overlay, Darken, Lighten and Difference on visual layers. Additional blend modes and phone verification open. |
| 1478 | Overlay | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Real FFmpeg output tested for all six modes including alpha, active duration and unaffected surrounding pixels | Multiply, Screen, Overlay, Darken, Lighten and Difference on visual layers. Additional blend modes and phone verification open. |
| 1479 | Soft Light | Pending audit | — | Pending | — |
| 1480 | Hard Light | Pending audit | — | Pending | — |
| 1481 | Darken | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Real FFmpeg output tested for all six modes including alpha, active duration and unaffected surrounding pixels | Multiply, Screen, Overlay, Darken, Lighten and Difference on visual layers. Additional blend modes and phone verification open. |
| 1482 | Lighten | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Real FFmpeg output tested for all six modes including alpha, active duration and unaffected surrounding pixels | Multiply, Screen, Overlay, Darken, Lighten and Difference on visual layers. Additional blend modes and phone verification open. |
| 1483 | Color Dodge | Pending audit | — | Pending | — |
| 1484 | Color Burn | Pending audit | — | Pending | — |
| 1485 | Difference | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Real FFmpeg output tested for all six modes including alpha, active duration and unaffected surrounding pixels | Multiply, Screen, Overlay, Darken, Lighten and Difference on visual layers. Additional blend modes and phone verification open. |
| 1486 | Exclusion | Pending audit | — | Pending | — |
| 1487 | Add | Pending audit | — | Pending | — |
| 1488 | Subtract | Pending audit | — | Pending | — |
| 1489 | Divide | Pending audit | — | Pending | — |
| 1490 | Hue | Pending audit | — | Pending | — |
| 1491 | Saturation | Pending audit | — | Pending | — |
| 1492 | Color | Pending audit | — | Pending | — |
| 1493 | Luminosity | Pending audit | — | Pending | — |

### 17. Motion Tracking & Stabilization

#### 17.1 Motion Tracking

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1496 | Point Tracking | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 1497 | Planar Tracking | Pending audit | — | Pending | — |
| 1498 | Object Tracking | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 1499 | Face Tracking | Pending audit | — | Pending | — |
| 1500 | Camera Tracking | Pending audit | — | Pending | — |
| 1501 | Text Tracking | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 1502 | Sticker Tracking | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 1503 | Mask Tracking | Pending audit | — | Pending | — |
| 1504 | Motion Path | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 1505 | Tracking Points | Pending audit | — | Pending | — |
| 1506 | Tracking Accuracy | Pending audit | — | Pending | — |
| 1507 | Forward Tracking | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 1508 | Backward Tracking | Pending audit | — | Pending | — |
| 1509 | Track All Frames | Pending audit | — | Pending | — |
| 1510 | Track Selected Range | Pending audit | — | Pending | — |
| 1511 | Manual Tracking Correction | Pending audit | — | Pending | — |

#### 17.2 Stabilization

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1513 | Video Stabilization | Pending audit | — | Pending | — |
| 1514 | Camera Shake Reduction | Pending audit | — | Pending | — |
| 1515 | Smooth Motion | Pending audit | — | Pending | — |
| 1516 | Perspective Stabilization | Pending audit | — | Pending | — |
| 1517 | Translation Stabilization | Pending audit | — | Pending | — |
| 1518 | Rotation Stabilization | Pending audit | — | Pending | — |
| 1519 | Zoom Stabilization | Pending audit | — | Pending | — |
| 1520 | Rolling Shutter Correction | Pending audit | — | Pending | — |
| 1521 | Stabilization Strength | Pending audit | — | Pending | — |
| 1522 | Crop Ratio | Pending audit | — | Pending | — |
| 1523 | Stabilization Preview | Pending audit | — | Pending | — |

### 18. Image, Sticker & Graphic Editing

#### 18.1 Image Editing

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1526 | Import Image | Pending audit | — | Pending | — |
| 1527 | Image Cropping | Pending audit | — | Pending | — |
| 1528 | Image Resizing | Pending audit | — | Pending | — |
| 1529 | Image Rotation | Pending audit | — | Pending | — |
| 1530 | Image Position | Pending audit | — | Pending | — |
| 1531 | Image Opacity | Pending audit | — | Pending | — |
| 1532 | Image Masking | Pending audit | — | Pending | — |
| 1533 | Image Background Removal | Partial | TemporalMask.kt, OfflineImageChannel.kt, lib/person_sequence.dart | Two native mask unit tests plus Flutter persistence and desktop alpha rendering | People only. 6/12/24 fps modes up to 60/30/20 seconds. Device quality, RAM and heat pending. |
| 1534 | Image Color Correction | Pending audit | — | Pending | — |
| 1535 | Image Filters | Pending audit | — | Pending | — |
| 1536 | Image Animation | Pending audit | — | Pending | — |
| 1537 | Image Keyframes | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 1538 | Image Border | Pending audit | — | Pending | — |
| 1539 | Image Shadow | Pending audit | — | Pending | — |
| 1540 | Image Glow | Pending audit | — | Pending | — |
| 1541 | Image Blend Modes | Pending audit | — | Pending | — |

#### 18.2 Sticker Library

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1543 | Static Stickers | Pending audit | — | Pending | — |
| 1544 | Animated Stickers | Pending audit | — | Pending | — |
| 1545 | Emoji Stickers | Pending audit | — | Pending | — |
| 1546 | 3D Stickers | Pending audit | — | Pending | — |
| 1547 | Social Media Stickers | Pending audit | — | Pending | — |
| 1548 | Arrow Stickers | Pending audit | — | Pending | — |
| 1549 | Shape Stickers | Pending audit | — | Pending | — |
| 1550 | Speech Bubbles | Pending audit | — | Pending | — |
| 1551 | Decorative Elements | Pending audit | — | Pending | — |
| 1552 | Custom Sticker Import | Pending audit | — | Pending | — |
| 1553 | Sticker Search | Pending audit | — | Pending | — |
| 1554 | Sticker Favorites | Pending audit | — | Pending | — |
| 1555 | Sticker Categories | Pending audit | — | Pending | — |

#### 18.3 Shape Tools

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1557 | Rectangle | Pending audit | — | Pending | — |
| 1558 | Rounded Rectangle | Pending audit | — | Pending | — |
| 1559 | Circle | Pending audit | — | Pending | — |
| 1560 | Ellipse | Pending audit | — | Pending | — |
| 1561 | Triangle | Pending audit | — | Pending | — |
| 1562 | Polygon | Pending audit | — | Pending | — |
| 1563 | Star | Pending audit | — | Pending | — |
| 1564 | Line | Pending audit | — | Pending | — |
| 1565 | Arrow | Pending audit | — | Pending | — |
| 1566 | Freehand Shape | Pending audit | — | Pending | — |
| 1567 | Custom SVG Shape | Pending audit | — | Pending | — |

#### 18.4 Shape Styling

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1569 | Fill Color | Pending audit | — | Pending | — |
| 1570 | Gradient Fill | Pending audit | — | Pending | — |
| 1571 | Stroke Color | Pending audit | — | Pending | — |
| 1572 | Stroke Width | Pending audit | — | Pending | — |
| 1573 | Border Radius | Pending audit | — | Pending | — |
| 1574 | Opacity | Pending audit | — | Pending | — |
| 1575 | Shadow | Pending audit | — | Pending | — |
| 1576 | Glow | Pending audit | — | Pending | — |
| 1577 | Rotation | Pending audit | — | Pending | — |
| 1578 | Position | Pending audit | — | Pending | — |
| 1579 | Scale | Pending audit | — | Pending | — |
| 1580 | Animation | Pending audit | — | Pending | — |
| 1581 | Keyframes | Pending audit | — | Pending | — |

### 19. AI-Powered Editing Tools

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1583 | These are optional advanced features, but they can make your application much more competitive. | Pending audit | — | Pending | — |
| 1584 | AI Auto Captions | Partial | lib/offline_caption_dialog.dart, OfflineCaptionChannel.kt, speech_core.cpp | Actual Urdu review on Android. Isolated speed, caption accuracy, timing and cancellation retests on the handset. | Styled Gallery export and three cue times verified. Foreground Cancel and retry reached a new Urdu review with recorded progress on the optimized build. Tester confirmed overlap replacement. The synchronization build adds audio alignment and editable start/end times. Listening acceptance for the new preview and export remains open. |
| 1585 | AI Subtitle Translation | Pending audit | — | Pending | — |
| 1586 | AI Voice Transcription | Partial | speech_core.cpp, OfflineCaptionChannel.kt, lib/offline_caption_dialog.dart | Matched five-recording Urdu decoder comparison, Flutter caption timing tests, Android ABI assembly | Beam four depends on memory. Recognition varies with recording and model. Android runtime and memory measurements pending. |
| 1587 | AI Text-to-Speech | Pending audit | — | Pending | — |
| 1588 | AI Voice Cloning (with consent) | Pending audit | — | Pending | — |
| 1589 | AI Noise Removal | Pending audit | — | Pending | — |
| 1590 | AI Voice Enhancement | Partial | lib/neural_denoise.dart, lib/audio_mix.dart, lib/gallery_export_service.dart | Weights matched Xiph originals, actual FFmpeg strength and noise-attenuation test | Speech noise reduction on a separate audio track. Device execution and real-room quality pending. |
| 1591 | AI Background Removal | Partial | TemporalMask.kt, OfflineImageChannel.kt, lib/person_sequence.dart | Two native mask unit tests plus Flutter persistence and desktop alpha rendering | People only. 6/12/24 fps modes up to 60/30/20 seconds. Device quality, RAM and heat pending. |
| 1592 | AI Object Removal | Pending audit | — | Pending | — |
| 1593 | AI Object Tracking | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 1594 | AI Face Tracking | Pending audit | — | Pending | — |
| 1595 | AI Scene Detection | Partial | lib/scene_detection.dart, lib/timeline_editor_screen.dart | Synthetic hard-cut FFmpeg test | Offline FFmpeg scene scoring. Neural scene understanding and other model-based tools remain pending. |
| 1596 | AI Silence Detection | Partial | lib/scene_detection.dart, lib/silence_ranges.dart, lib/timeline_editor_screen.dart | Real FFmpeg boundary detection and range retention tests | Signal-based quiet-range review. Media layers keep their timeline positions. |
| 1597 | AI Jump Cut Detection | Pending audit | — | Pending | — |
| 1598 | AI Auto Reframe | Partial | OfflineImageChannel.kt, lib/motion_path.dart, lib/clip_render_filters.dart | FFmpeg crop pixel positions measured across the rendered clip | One prominent person in a forward clip up to 30 seconds. Multiple subjects and scene cuts pending. |
| 1599 | AI Smart Crop | Pending audit | — | Pending | — |
| 1600 | AI Video Upscaling | Pending audit | — | Pending | — |
| 1601 | AI Frame Interpolation | Pending audit | — | Pending | — |
| 1602 | AI Motion Tracking | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 1603 | AI Color Enhancement | Pending audit | — | Pending | — |
| 1604 | AI Relighting | Pending audit | — | Pending | — |
| 1605 | AI Eye Contact Correction | Pending audit | — | Pending | — |
| 1606 | AI Audio Separation | Pending audit | — | Pending | — |
| 1607 | AI Vocal Isolation | Pending audit | — | Pending | — |
| 1608 | AI Music Generation | Pending audit | — | Pending | — |
| 1609 | AI Sound Effects | Pending audit | — | Pending | — |
| 1610 | AI Script Generation | Pending audit | — | Pending | — |
| 1611 | AI Video Summarization | Pending audit | — | Pending | — |
| 1612 | AI Highlight Detection | Pending audit | — | Pending | — |
| 1613 | AI Clip Suggestions | Pending audit | — | Pending | — |
| 1614 | AI Smart Editing | Pending audit | — | Pending | — |
| 1615 | AI Template Generation | Pending audit | — | Pending | — |
| 1616 | AI Search by Dialogue | Pending audit | — | Pending | — |
| 1617 | AI Search by Object | Pending audit | — | Pending | — |
| 1618 | AI Search by Scene | Pending audit | — | Pending | — |
| 1619 | AI Search by Person | Pending audit | — | Pending | — |

### 20. Professional Video Tools

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1621 | Proxy Workflow | Pending audit | — | Pending | — |
| 1622 | Optimized Media | Pending audit | — | Pending | — |
| 1623 | Render Cache | Pending audit | — | Pending | — |
| 1624 | Background Rendering | Pending audit | — | Pending | — |
| 1625 | Video Scopes | Pending audit | — | Pending | — |
| 1626 | Multicam Editing | Pending audit | — | Pending | — |
| 1627 | Multicam Synchronization | Pending audit | — | Pending | — |
| 1628 | Scene Cut Detection | Pending audit | — | Pending | — |
| 1629 | Shot Comparison | Pending audit | — | Pending | — |
| 1630 | Reference Viewer | Pending audit | — | Pending | — |
| 1631 | Frame Comparison | Pending audit | — | Pending | — |
| 1632 | Color Match | Pending audit | — | Pending | — |
| 1633 | Lens Correction | Pending audit | — | Pending | — |
| 1634 | Lens Distortion Removal | Pending audit | — | Pending | — |
| 1635 | Rolling Shutter Correction | Pending audit | — | Pending | — |
| 1636 | Deflicker | Pending audit | — | Pending | — |
| 1637 | Dead Pixel Removal | Pending audit | — | Pending | — |
| 1638 | Highlight Recovery | Pending audit | — | Pending | — |
| 1639 | Video Noise Reduction | Pending audit | — | Pending | — |
| 1640 | Film Grain | Partial | lib/render_look.dart, lib/editor_library.dart | Real FFmpeg pixel differences for Film Grain, Warm Highlights, Chroma Offset and Monochrome | Local effect library and intensity. Layer stacks and wider asset collections remain open. |
| 1641 | Broadcast Safe Levels | Pending audit | — | Pending | — |
| 1642 | Video Monitoring | Pending audit | — | Pending | — |
| 1643 | HDR Workflow | Pending audit | — | Pending | — |
| 1644 | SDR Workflow | Pending audit | — | Pending | — |
| 1645 | Log Footage Support | Pending audit | — | Pending | — |
| 1646 | RAW Footage Support | Pending audit | — | Pending | — |
| 1647 | Camera Metadata | Pending audit | — | Pending | — |
| 1648 | Timecode Synchronization | Pending audit | — | Pending | — |
| 1649 | Proxy Relinking | Pending audit | — | Pending | — |
| 1650 | Media Conform | Pending audit | — | Pending | — |

### 21. Export & Rendering System

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1660 | filmora.wondershare.jp | Pending audit | — | Pending | — |
| 1663 | This module must be reliable because users expect the exported video to match their preview. | Pending audit | — | Pending | — |

#### 21.1 Export Formats

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1665 | MP4 | Partial | lib/gallery_export_service.dart, lib/rendered_video_verifier.dart | Encoded stream verifier tests | MP4 with H.264 video and AAC audio. Android export pending. |
| 1666 | MOV | Pending audit | — | Pending | — |
| 1667 | MKV | Pending audit | — | Pending | — |
| 1668 | WebM | Pending audit | — | Pending | — |
| 1669 | AVI | Pending audit | — | Pending | — |
| 1670 | GIF | Pending audit | — | Pending | — |
| 1671 | Image Sequence | Pending audit | — | Pending | — |
| 1672 | Audio Only Export | Pending audit | — | Pending | — |

#### 21.2 Video Codecs

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1674 | H.264 / AVC | Partial | lib/gallery_export_service.dart, lib/rendered_video_verifier.dart | Encoded stream verifier tests | MP4 with H.264 video and AAC audio. Android export pending. |
| 1675 | H.265 / HEVC | Pending audit | — | Pending | — |
| 1676 | AV1 | Pending audit | — | Pending | — |
| 1677 | ProRes | Pending audit | — | Pending | — |
| 1678 | DNxHR | Pending audit | — | Pending | — |
| 1679 | VP9 | Pending audit | — | Pending | — |
| 1680 | MPEG-4 | Pending audit | — | Pending | — |
| 1681 | Codec availability should depend on the operating system, encoder and installed components. | Pending audit | — | Pending | — |

#### 21.3 Resolution Settings

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1683 | 360p | Pending audit | — | Pending | — |
| 1684 | 480p | Pending audit | — | Pending | — |
| 1685 | 720p HD | Pending audit | — | Pending | — |
| 1686 | 1080p Full HD | Pending audit | — | Pending | — |
| 1687 | 1440p QHD | Pending audit | — | Pending | — |
| 1688 | 2160p 4K | Pending audit | — | Pending | — |
| 1689 | 4320p 8K | Pending audit | — | Pending | — |
| 1690 | Custom Resolution | Pending audit | — | Pending | — |

#### 21.4 Frame Rate Settings

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1692 | 23.976 FPS | Pending audit | — | Pending | — |
| 1693 | 24 FPS | Partial | lib/editor_models.dart, lib/gallery_export_service.dart, lib/timeline_editor_screen.dart | Encoded stream validation and offline Android build | Integer 24/25/30/50/60 fps, resolution presets and H.264 target or automatic bitrate. Native settings matrix pending. |
| 1694 | 25 FPS | Partial | lib/editor_models.dart, lib/gallery_export_service.dart, lib/timeline_editor_screen.dart | Encoded stream validation and offline Android build | Integer 24/25/30/50/60 fps, resolution presets and H.264 target or automatic bitrate. Native settings matrix pending. |
| 1695 | 29.97 FPS | Pending audit | — | Pending | — |
| 1696 | 30 FPS | Partial | lib/editor_models.dart, lib/gallery_export_service.dart, lib/timeline_editor_screen.dart | Encoded stream validation and offline Android build | Integer 24/25/30/50/60 fps, resolution presets and H.264 target or automatic bitrate. Native settings matrix pending. |
| 1697 | 50 FPS | Partial | lib/editor_models.dart, lib/gallery_export_service.dart, lib/timeline_editor_screen.dart | Encoded stream validation and offline Android build | Integer 24/25/30/50/60 fps, resolution presets and H.264 target or automatic bitrate. Native settings matrix pending. |
| 1698 | 59.94 FPS | Pending audit | — | Pending | — |
| 1699 | 60 FPS | Partial | lib/editor_models.dart, lib/gallery_export_service.dart, lib/timeline_editor_screen.dart | Encoded stream validation and offline Android build | Integer 24/25/30/50/60 fps, resolution presets and H.264 target or automatic bitrate. Native settings matrix pending. |
| 1700 | 120 FPS | Pending audit | — | Pending | — |
| 1701 | 240 FPS (where supported) | Pending audit | — | Pending | — |
| 1702 | Custom Frame Rate | Pending audit | — | Pending | — |

#### 21.5 Export Quality Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1704 | Bitrate | Partial | lib/editor_models.dart, lib/gallery_export_service.dart, lib/timeline_editor_screen.dart | Encoded stream validation and offline Android build | Integer 24/25/30/50/60 fps, resolution presets and H.264 target or automatic bitrate. Native settings matrix pending. |
| 1705 | Constant Bitrate (CBR) | Pending audit | — | Pending | — |
| 1706 | Variable Bitrate (VBR) | Partial | lib/editor_models.dart, lib/gallery_export_service.dart, lib/timeline_editor_screen.dart | Encoded stream validation and offline Android build | Integer 24/25/30/50/60 fps, resolution presets and H.264 target or automatic bitrate. Native settings matrix pending. |
| 1707 | Quality Preset | Pending audit | — | Pending | — |
| 1708 | Encoding Profile | Pending audit | — | Pending | — |
| 1709 | Encoding Level | Pending audit | — | Pending | — |
| 1710 | Keyframe Interval | Pending audit | — | Pending | — |
| 1711 | B-Frames | Pending audit | — | Pending | — |
| 1712 | Hardware Encoding | Pending audit | — | Pending | — |
| 1713 | Software Encoding | Pending audit | — | Pending | — |
| 1714 | Two-Pass Encoding | Pending audit | — | Pending | — |
| 1715 | Fast Encoding | Pending audit | — | Pending | — |
| 1716 | High Quality Encoding | Pending audit | — | Pending | — |

#### 21.6 Audio Export Settings

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1718 | Audio Codec | Pending audit | — | Pending | — |
| 1719 | Audio Bitrate | Pending audit | — | Pending | — |
| 1720 | Sample Rate | Pending audit | — | Pending | — |
| 1721 | Channel Configuration | Pending audit | — | Pending | — |
| 1722 | Stereo | Pending audit | — | Pending | — |
| 1723 | Mono | Pending audit | — | Pending | — |
| 1724 | 5.1 Surround | Pending audit | — | Pending | — |
| 1725 | Audio Loudness | Pending audit | — | Pending | — |
| 1726 | Audio Normalization | Pending audit | — | Pending | — |

#### 21.7 Advanced Export Controls

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1728 | Export Full Timeline | Pending audit | — | Pending | — |
| 1729 | Export Selected Clips | Pending audit | — | Pending | — |
| 1730 | Export In/Out Range | Pending audit | — | Pending | — |
| 1731 | Export Individual Clips | Pending audit | — | Pending | — |
| 1732 | Export Audio Only | Pending audit | — | Pending | — |
| 1733 | Export Video Only | Pending audit | — | Pending | — |
| 1734 | Include Subtitles | Pending audit | — | Pending | — |
| 1735 | Burn-In Subtitles | Pending audit | — | Pending | — |
| 1736 | Export Separate Subtitle File | Pending audit | — | Pending | — |
| 1737 | Include Metadata | Pending audit | — | Pending | — |
| 1738 | Color Space Tagging | Pending audit | — | Pending | — |
| 1739 | HDR Metadata | Pending audit | — | Pending | — |
| 1740 | File Naming | Pending audit | — | Pending | — |
| 1741 | Output Directory | Pending audit | — | Pending | — |
| 1742 | Render Queue | Pending audit | — | Pending | — |
| 1743 | Render Progress | Pending audit | — | Pending | — |
| 1744 | Render Percentage | Pending audit | — | Pending | — |
| 1745 | Estimated File Size | Pending audit | — | Pending | — |
| 1746 | Estimated Remaining Time | Pending audit | — | Pending | — |
| 1747 | Pause Rendering | Pending audit | — | Pending | — |
| 1748 | Resume Rendering | Pending audit | — | Pending | — |
| 1749 | Cancel Rendering | Pending audit | — | Pending | — |
| 1750 | Render Error Logs | Pending audit | — | Pending | — |
| 1751 | Automatic Export Verification | Unit verified | lib/rendered_video_verifier.dart | test/rendered_video_verifier_test.dart | Native end-to-end export pending. |

### 22. Keyboard Shortcuts & Editing Workflow

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1753 | A professional desktop editor should provide customizable keyboard shortcuts. | Pending audit | — | Pending | — |
| 1754 | Shortcut · Action | Pending audit | — | Pending | — |
| 1755 | Ctrl + N · New Project | Pending audit | — | Pending | — |
| 1756 | Ctrl + O · Open Project | Pending audit | — | Pending | — |
| 1757 | Ctrl + S · Save Project | Pending audit | — | Pending | — |
| 1758 | Ctrl + Shift + S · Save As | Pending audit | — | Pending | — |
| 1759 | Ctrl + Z · Undo | Pending audit | — | Pending | — |
| 1760 | Ctrl + Y · Redo | Pending audit | — | Pending | — |
| 1761 | Ctrl + C · Copy | Pending audit | — | Pending | — |
| 1762 | Ctrl + V · Paste | Pending audit | — | Pending | — |
| 1763 | Ctrl + X · Cut | Pending audit | — | Pending | — |
| 1764 | Ctrl + A · Select All | Pending audit | — | Pending | — |
| 1765 | Delete · Delete Selected | Pending audit | — | Pending | — |
| 1766 | Space · Play / Pause | Pending audit | — | Pending | — |
| 1767 | S · Split at Playhead | Pending audit | — | Pending | — |
| 1768 | B · Blade Tool | Pending audit | — | Pending | — |
| 1769 | V · Selection Tool | Pending audit | — | Pending | — |
| 1770 | I · Mark In | Pending audit | — | Pending | — |
| 1771 | O · Mark Out | Pending audit | — | Pending | — |
| 1772 | Home · Go to Timeline Start | Pending audit | — | Pending | — |
| 1773 | End · Go to Timeline End | Pending audit | — | Pending | — |
| 1774 | Left Arrow · Previous Frame | Pending audit | — | Pending | — |
| 1775 | Right Arrow · Next Frame | Pending audit | — | Pending | — |
| 1776 | Ctrl + + · Zoom In | Pending audit | — | Pending | — |
| 1777 | Ctrl + - · Zoom Out | Pending audit | — | Pending | — |
| 1778 | F · Full Screen Preview | Pending audit | — | Pending | — |
| 1779 | M · Add Marker | Pending audit | — | Pending | — |
| 1780 | G · Group Clips | Pending audit | — | Pending | — |
| 1781 | Ctrl + D · Duplicate | Pending audit | — | Pending | — |
| 1782 | Esc · Deselect / Cancel | Pending audit | — | Pending | — |
| 1784 | All shortcuts should be customizable, and conflicting shortcuts should be detected. | Pending audit | — | Pending | — |

### 23. Advanced Workspace Customization

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1786 | Dark Theme | Pending audit | — | Pending | — |
| 1787 | Light Theme | Pending audit | — | Pending | — |
| 1788 | Custom Theme | Pending audit | — | Pending | — |
| 1789 | Accent Color | Pending audit | — | Pending | — |
| 1790 | Panel Layout Customization | Pending audit | — | Pending | — |
| 1791 | Timeline Layout Customization | Pending audit | — | Pending | — |
| 1792 | Custom Toolbar | Pending audit | — | Pending | — |
| 1793 | Custom Workspace | Pending audit | — | Pending | — |
| 1794 | Save Workspace Preset | Pending audit | — | Pending | — |
| 1795 | Restore Default Workspace | Pending audit | — | Pending | — |
| 1796 | Adjustable Panel Sizes | Pending audit | — | Pending | — |
| 1797 | Adjustable Timeline Height | Pending audit | — | Pending | — |
| 1798 | Adjustable Preview Size | Pending audit | — | Pending | — |
| 1799 | Dockable Windows | Pending audit | — | Pending | — |
| 1800 | Floating Windows | Pending audit | — | Pending | Desktop or interoperability requirement. Android applicability pending. |
| 1801 | Multi-Monitor Support | Pending audit | — | Pending | Desktop or interoperability requirement. Android applicability pending. |
| 1802 | Full Screen Editing | Pending audit | — | Pending | — |
| 1803 | Compact Workspace | Pending audit | — | Pending | — |
| 1804 | Beginner Workspace | Pending audit | — | Pending | — |
| 1805 | Professional Workspace | Pending audit | — | Pending | — |

### 24. Templates, Presets & Asset Library

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1807 | Video Templates | Pending audit | — | Pending | — |
| 1808 | Intro Templates | Pending audit | — | Pending | — |
| 1809 | Outro Templates | Pending audit | — | Pending | — |
| 1810 | Text Templates | Pending audit | — | Pending | — |
| 1811 | Caption Templates | Pending audit | — | Pending | — |
| 1812 | Transition Presets | Partial | lib/transition_overlap.dart, lib/gallery_export_service.dart | Real FFmpeg tests encoded all 12 overlap presets | Preset-based overlap. Device performance and additional transition types remain open. |
| 1813 | Effect Presets | Pending audit | — | Pending | — |
| 1814 | Filter Presets | Pending audit | — | Pending | — |
| 1815 | Color LUTs | Pending audit | — | Pending | — |
| 1816 | Audio Presets | Pending audit | — | Pending | — |
| 1817 | Animation Presets | Pending audit | — | Pending | — |
| 1818 | Motion Graphics | Pending audit | — | Pending | — |
| 1819 | Lower Third Templates | Pending audit | — | Pending | — |
| 1820 | Social Media Templates | Pending audit | — | Pending | — |
| 1821 | Logo Animation Templates | Pending audit | — | Pending | — |
| 1822 | Brand Kits | Pending audit | — | Pending | — |
| 1823 | Custom Preset Creation | Pending audit | — | Pending | — |
| 1824 | Preset Import | Pending audit | — | Pending | — |
| 1825 | Preset Export | Pending audit | — | Pending | — |
| 1826 | Preset Search | Pending audit | — | Pending | — |
| 1827 | Preset Categories | Pending audit | — | Pending | — |
| 1828 | Favorites | Pending audit | — | Pending | — |
| 1829 | Recently Used Assets | Pending audit | — | Pending | — |

### 25. Settings & Preferences

#### 25.1 General Settings

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1832 | Application Language | Pending audit | — | Pending | — |
| 1833 | Theme | Pending audit | — | Pending | — |
| 1834 | Default Project Location | Pending audit | — | Pending | — |
| 1835 | Auto Save Interval | Pending audit | — | Pending | — |
| 1836 | Startup Behavior | Pending audit | — | Pending | — |
| 1837 | Default Workspace | Pending audit | — | Pending | — |
| 1838 | Notifications | Pending audit | — | Pending | — |
| 1839 | Update Preferences | Pending audit | — | Pending | — |

#### 25.2 Performance Settings

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1841 | GPU Acceleration | Pending audit | — | Pending | — |
| 1842 | Hardware Decoding | Pending audit | — | Pending | — |
| 1843 | Hardware Encoding | Pending audit | — | Pending | — |
| 1844 | CPU Usage | Pending audit | — | Pending | — |
| 1845 | RAM Usage | Pending audit | — | Pending | — |
| 1846 | GPU Memory Usage | Pending audit | — | Pending | — |
| 1847 | Proxy Quality | Pending audit | — | Pending | — |
| 1848 | Preview Quality | Pending audit | — | Pending | — |
| 1849 | Render Cache | Pending audit | — | Pending | — |
| 1850 | Background Rendering | Pending audit | — | Pending | — |
| 1851 | Disk Cache | Pending audit | — | Pending | — |
| 1852 | Cache Location | Pending audit | — | Pending | — |
| 1853 | Playback Performance | Pending audit | — | Pending | — |
| 1854 | Performance Monitoring | Pending audit | — | Pending | — |

#### 25.3 Playback Settings

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1856 | Default Playback Resolution | Pending audit | — | Pending | — |
| 1857 | Playback Frame Rate | Pending audit | — | Pending | — |
| 1858 | Loop Playback | Pending audit | — | Pending | — |
| 1859 | Audio Scrubbing | Pending audit | — | Pending | — |
| 1860 | Real-Time Playback | Pending audit | — | Pending | — |
| 1861 | Dropped Frame Indicator | Pending audit | — | Pending | — |
| 1862 | Preview Quality | Pending audit | — | Pending | — |
| 1863 | Proxy Playback | Pending audit | — | Pending | — |

#### 25.4 Timeline Settings

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1865 | Default Track Height | Pending audit | — | Pending | — |
| 1866 | Default Clip Duration | Pending audit | — | Pending | — |
| 1867 | Timeline Zoom Behavior | Pending audit | — | Pending | — |
| 1868 | Snapping | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/timeline_editor_screen.dart | Timeline cut snapping, lock and hide serialization tests | Track group locks, selected group visibility, primary clip order and overlay stacking. Arbitrary tracks and reorderable groups pending. |
| 1869 | Ripple Editing | Pending audit | — | Pending | — |
| 1870 | Default Transition Duration | Pending audit | — | Pending | — |
| 1871 | Thumbnail Display | Pending audit | — | Pending | — |
| 1872 | Waveform Display | Partial | lib/timeline_editor_screen.dart, lib/timeline_media.dart | Shared timeline tests and real FFmpeg waveform fixture | Centered playhead, source images, and waveform panels. Android scroll and performance pending. |
| 1873 | Timecode Format | Pending audit | — | Pending | — |

#### 25.5 Audio Settings

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1875 | Default Audio Device | Pending audit | — | Pending | — |
| 1876 | Input Device | Pending audit | — | Pending | — |
| 1877 | Output Device | Pending audit | — | Pending | — |
| 1878 | Sample Rate | Pending audit | — | Pending | — |
| 1879 | Audio Buffer Size | Pending audit | — | Pending | — |
| 1880 | Audio Channel Mapping | Pending audit | — | Pending | — |
| 1881 | Monitoring Device | Pending audit | — | Pending | — |

### 26. Professional User Experience Features

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1883 | These features improve the overall reliability and usability of your application. | Pending audit | — | Pending | — |
| 1884 | Undo History | Partial | lib/main.dart, lib/project_store.dart, lib/timeline_editor_screen.dart | Autosave, recovery and undo/redo automated tests | Local project dashboard and recovery. Phone filesystem and lifecycle acceptance remain open. |
| 1885 | Redo History | Partial | lib/main.dart, lib/project_store.dart, lib/timeline_editor_screen.dart | Autosave, recovery and undo/redo automated tests | Local project dashboard and recovery. Phone filesystem and lifecycle acceptance remain open. |
| 1886 | Unlimited Undo (subject to resource limits) | Pending audit | — | Pending | — |
| 1887 | Autosave Recovery | Partial | lib/project_store.dart, lib/render_job.dart, tool/verify_windows.ps1, test/support/ffmpeg_fixture.dart | Valid save journal recovery, render progress regression, unbounded PCM and process timeout regression | Desktop resource controls and Android storage preflight. Handset cancellation, unexpected termination and Gallery publication remain to be tested. |
| 1888 | Crash Recovery | Pending audit | — | Pending | — |
| 1889 | Project Version History | Pending audit | — | Pending | — |
| 1890 | Automatic Backups | Pending audit | — | Pending | — |
| 1891 | Error Reporting | Pending audit | — | Pending | — |
| 1892 | Missing Media Warnings | Pending audit | — | Pending | — |
| 1893 | Unsupported Format Warnings | Pending audit | — | Pending | — |
| 1894 | Render Failure Recovery | Pending audit | — | Pending | — |
| 1895 | Media Relinking | Pending audit | — | Pending | — |
| 1896 | Disk Space Warnings | Pending audit | — | Pending | — |
| 1897 | Project Integrity Check | Pending audit | — | Pending | — |
| 1898 | Keyboard Shortcut Search | Pending audit | — | Pending | — |
| 1899 | Command Palette | Pending audit | — | Pending | — |
| 1900 | Context Menus | Pending audit | — | Pending | — |
| 1901 | Right-Click Actions | Pending audit | — | Pending | — |
| 1902 | Tooltips | Pending audit | — | Pending | — |
| 1903 | Interactive Tutorials | Pending audit | — | Pending | — |
| 1904 | Feature Search | Pending audit | — | Pending | — |
| 1905 | In-App Documentation | Pending audit | — | Pending | — |
| 1906 | Onboarding Guide | Pending audit | — | Pending | — |
| 1907 | Editing Tips | Pending audit | — | Pending | — |
| 1908 | Welcome Screen | Pending audit | — | Pending | — |
| 1909 | Recently Used Tools | Pending audit | — | Pending | — |
| 1910 | Favorites | Pending audit | — | Pending | — |
| 1911 | Customizable Notifications | Pending audit | — | Pending | — |

### 27. Collaboration & Cloud Features

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1913 | User Accounts | Pending audit | — | Pending | — |
| 1914 | User Profiles | Pending audit | — | Pending | — |
| 1915 | Cloud Projects | Pending audit | — | Pending | — |
| 1916 | Cloud Media Storage | Pending audit | — | Pending | — |
| 1917 | Project Sharing | Pending audit | — | Pending | — |
| 1918 | Shared Asset Libraries | Pending audit | — | Pending | — |
| 1919 | Collaborative Editing | Pending audit | — | Pending | — |
| 1920 | Team Workspaces | Pending audit | — | Pending | — |
| 1921 | Editor Permissions | Pending audit | — | Pending | — |
| 1922 | Viewer Permissions | Pending audit | — | Pending | — |
| 1923 | Project Comments | Pending audit | — | Pending | — |
| 1924 | Timeline Comments | Pending audit | — | Pending | — |
| 1925 | Review Links | Pending audit | — | Pending | — |
| 1926 | Version Comparison | Pending audit | — | Pending | — |
| 1927 | Cloud Backup | Pending audit | — | Pending | — |
| 1928 | Project Synchronization | Pending audit | — | Pending | — |
| 1929 | Conflict Resolution | Pending audit | — | Pending | — |
| 1930 | Upload Progress | Pending audit | — | Pending | — |
| 1931 | Download Progress | Pending audit | — | Pending | — |
| 1932 | Offline Editing | Pending audit | — | Pending | — |
| 1933 | Cloud Recovery | Pending audit | — | Pending | — |

### 28. Accessibility Features

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1935 | Adjustable UI Scaling | Pending audit | — | Pending | — |
| 1936 | High Contrast Mode | Pending audit | — | Pending | — |
| 1937 | Keyboard Navigation | Pending audit | — | Pending | — |
| 1938 | Screen Reader Support | Pending audit | — | Pending | — |
| 1939 | Color Blind Friendly Indicators | Pending audit | — | Pending | — |
| 1940 | Customizable Text Size | Pending audit | — | Pending | — |
| 1941 | Caption Accessibility | Pending audit | — | Pending | — |
| 1942 | Audio Visualizers | Pending audit | — | Pending | — |
| 1943 | Reduced Motion UI | Pending audit | — | Pending | — |
| 1944 | Tooltips and Descriptions | Pending audit | — | Pending | — |
| 1945 | Shortcut Accessibility | Pending audit | — | Pending | — |

### 29. Advanced 2D & 3D Motion Graphics

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1948 | For a DaVinci-level application, you should eventually build a dedicated compositing and motion graphics workspace. | Pending audit | — | Pending | — |
| 1957 | digitalcameraworld.com | Pending audit | — | Pending | — |

#### 29.1 2D Graphics

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1961 | 2D Transform | Pending audit | — | Pending | — |
| 1962 | 2D Rotation | Pending audit | — | Pending | — |
| 1963 | 2D Scaling | Pending audit | — | Pending | — |
| 1964 | 2D Positioning | Pending audit | — | Pending | — |
| 1965 | 2D Distortion | Pending audit | — | Pending | — |
| 1966 | Vector Graphics | Pending audit | — | Pending | — |
| 1967 | Shape Animation | Pending audit | — | Pending | — |
| 1968 | Path Animation | Pending audit | — | Pending | — |
| 1969 | Motion Paths | Pending audit | — | Pending | — |
| 1970 | Particle Systems | Pending audit | — | Pending | — |
| 1971 | Motion Graphics Templates | Pending audit | — | Pending | — |
| 1972 | Procedural Animation | Pending audit | — | Pending | — |

#### 29.2 3D Graphics

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1974 | 3D Workspace | Pending audit | — | Pending | — |
| 1975 | 3D Camera | Pending audit | — | Pending | — |
| 1976 | 3D Text | Pending audit | — | Pending | — |
| 1977 | 3D Shapes | Pending audit | — | Pending | — |
| 1978 | 3D Objects | Pending audit | — | Pending | — |
| 1979 | 3D Transform | Pending audit | — | Pending | — |
| 1980 | 3D Rotation | Pending audit | — | Pending | — |
| 1981 | 3D Lighting | Pending audit | — | Pending | — |
| 1982 | 3D Materials | Pending audit | — | Pending | — |
| 1983 | 3D Shadows | Pending audit | — | Pending | — |
| 1984 | 3D Reflections | Pending audit | — | Pending | — |
| 1985 | 3D Environment | Pending audit | — | Pending | — |
| 1986 | Camera Animation | Pending audit | — | Pending | — |
| 1987 | Depth of Field | Pending audit | — | Pending | — |
| 1988 | Perspective Control | Pending audit | — | Pending | — |
| 1989 | 3D Compositing | Pending audit | — | Pending | — |

#### 29.3 Node-Based Compositing

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 1991 | Node Editor | Pending audit | — | Pending | — |
| 1992 | Media Input Node | Pending audit | — | Pending | — |
| 1993 | Media Output Node | Pending audit | — | Pending | — |
| 1994 | Transform Node | Pending audit | — | Pending | — |
| 1995 | Merge Node | Pending audit | — | Pending | — |
| 1996 | Blur Node | Pending audit | — | Pending | — |
| 1997 | Color Correction Node | Pending audit | — | Pending | — |
| 1998 | Mask Node | Pending audit | — | Pending | — |
| 1999 | Text Node | Pending audit | — | Pending | — |
| 2000 | Background Node | Pending audit | — | Pending | — |
| 2001 | Keyer Node | Pending audit | — | Pending | — |
| 2002 | Tracker Node | Pending audit | — | Pending | — |
| 2003 | Merge Compositing | Pending audit | — | Pending | — |
| 2004 | Node Connections | Pending audit | — | Pending | — |
| 2005 | Node Groups | Pending audit | — | Pending | — |
| 2006 | Node Search | Pending audit | — | Pending | — |
| 2007 | Node Bypass | Pending audit | — | Pending | — |
| 2008 | Node Preview | Pending audit | — | Pending | — |
| 2009 | Node Graph Navigation | Pending audit | — | Pending | — |

### 30. Advanced Media & Camera Support

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2011 | MP4 Metadata | Pending audit | — | Pending | — |
| 2012 | MOV Metadata | Pending audit | — | Pending | — |
| 2013 | MKV Metadata | Pending audit | — | Pending | — |
| 2014 | AVI Metadata | Pending audit | — | Pending | — |
| 2015 | Camera RAW Support | Pending audit | — | Pending | — |
| 2016 | ProRes Support | Pending audit | — | Pending | — |
| 2017 | DNxHR Support | Pending audit | — | Pending | — |
| 2018 | Cinema Camera Formats | Pending audit | — | Pending | — |
| 2019 | Image Sequence Import | Pending audit | — | Pending | — |
| 2020 | EXIF Metadata | Pending audit | — | Pending | — |
| 2021 | Embedded Timecode | Pending audit | — | Pending | — |
| 2022 | Variable Frame Rate Support | Pending audit | — | Pending | — |
| 2023 | Constant Frame Rate Conversion | Pending audit | — | Pending | — |
| 2024 | HDR10 Support | Pending audit | — | Pending | — |
| 2025 | HLG Support | Pending audit | — | Pending | — |
| 2026 | Dolby Vision Workflow (where licensed and supported) | Pending audit | — | Pending | — |
| 2027 | 10-bit Video Support | Pending audit | — | Pending | — |
| 2028 | 12-bit Video Support | Pending audit | — | Pending | — |
| 2029 | Alpha Channel Support | Pending audit | — | Pending | — |
| 2030 | Transparency Support | Pending audit | — | Pending | — |
| 2031 | Multi-Channel Audio | Pending audit | — | Pending | — |
| 2032 | Proxy Media | Pending audit | — | Pending | — |
| 2033 | Media Relinking | Pending audit | — | Pending | — |
| 2034 | External Media Management | Pending audit | — | Pending | — |

### 31. Advanced Editing Commands

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2036 | These are professional workflow tools that should be included in your command system. | Pending audit | — | Pending | — |
| 2037 | Insert Edit | Pending audit | — | Pending | — |
| 2038 | Overwrite Edit | Pending audit | — | Pending | — |
| 2039 | Replace Edit | Pending audit | — | Pending | — |
| 2040 | Fit to Fill | Pending audit | — | Pending | — |
| 2041 | Append to End | Pending audit | — | Pending | — |
| 2042 | Ripple Delete | Pending audit | — | Pending | — |
| 2043 | Ripple Insert | Pending audit | — | Pending | — |
| 2044 | Lift Edit | Pending audit | — | Pending | — |
| 2045 | Extract Edit | Pending audit | — | Pending | — |
| 2046 | Match Frame | Pending audit | — | Pending | — |
| 2047 | Find in Media Pool | Pending audit | — | Pending | — |
| 2048 | Reveal in Explorer | Pending audit | — | Pending | — |
| 2049 | Replace Footage | Pending audit | — | Pending | — |
| 2050 | Enable Clip | Pending audit | — | Pending | — |
| 2051 | Disable Clip | Pending audit | — | Pending | — |
| 2052 | Render In Place | Pending audit | — | Pending | — |
| 2053 | Render Selection | Pending audit | — | Pending | — |
| 2054 | Consolidate Media | Pending audit | — | Pending | — |
| 2055 | Flatten Timeline | Pending audit | — | Pending | — |
| 2056 | Decompose Timeline | Pending audit | — | Pending | — |
| 2057 | Synchronize Clips | Pending audit | — | Pending | — |
| 2058 | Group Selection | Pending audit | — | Pending | — |
| 2059 | Link Selection | Pending audit | — | Pending | — |
| 2060 | Select All on Track | Pending audit | — | Pending | — |
| 2061 | Select Similar Clips | Pending audit | — | Pending | — |
| 2062 | Copy Attributes | Pending audit | — | Pending | — |
| 2063 | Paste Attributes | Pending audit | — | Pending | — |
| 2064 | Remove Attributes | Pending audit | — | Pending | — |
| 2065 | Reset Clip Transform | Pending audit | — | Pending | — |
| 2066 | Reset Clip Effects | Pending audit | — | Pending | — |

### 32. Project File & Data Management

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2068 | Native Project Format | Pending audit | — | Pending | — |
| 2069 | Project Database | Pending audit | — | Pending | — |
| 2070 | Project Serialization | Pending audit | — | Pending | — |
| 2071 | Project Import | Pending audit | — | Pending | — |
| 2072 | Project Export | Pending audit | — | Pending | — |
| 2073 | Project Archive | Pending audit | — | Pending | — |
| 2074 | Project Restore | Pending audit | — | Pending | — |
| 2075 | Project Versioning | Pending audit | — | Pending | — |
| 2076 | Timeline Data Storage | Pending audit | — | Pending | — |
| 2077 | Clip Metadata Storage | Pending audit | — | Pending | — |
| 2078 | Effect Parameter Storage | Pending audit | — | Pending | — |
| 2079 | Keyframe Data Storage | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 2080 | Font Reference Storage | Pending audit | — | Pending | — |
| 2081 | LUT Reference Storage | Pending audit | — | Pending | — |
| 2082 | Media Path Management | Pending audit | — | Pending | — |
| 2083 | Missing Asset Detection | Pending audit | — | Pending | — |
| 2084 | Project Validation | Pending audit | — | Pending | — |
| 2085 | Project Migration | Pending audit | — | Pending | — |
| 2086 | Automatic Project Backup | Pending audit | — | Pending | — |
| 2087 | Recommended project interchange formats | Pending audit | — | Pending | — |
| 2088 | XML | Pending audit | — | Pending | — |
| 2089 | FCPXML | Pending audit | — | Pending | — |
| 2090 | AAF | Pending audit | — | Pending | — |
| 2091 | EDL | Pending audit | — | Pending | — |
| 2092 | OTIO | Pending audit | — | Pending | — |
| 2093 | SRT | Partial | lib/srt_captions.dart, lib/timeline_editor_screen.dart | test/srt_captions_test.dart | UTF-8 SRT interchange and timed text. Android file picker and subtitle layout need phone verification. |
| 2094 | VTT | Pending audit | — | Pending | — |
| 2095 | ASS | Pending audit | — | Pending | — |
| 2096 | JSON-based Native Project Format | Pending audit | — | Pending | — |
| 2097 | Support should be implemented according to the actual specifications of each format. | Pending audit | — | Pending | — |

### 33. Recommended Application Architecture

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2099 | This is where you move from designing an editing application to actually engineering one. | Pending audit | — | Pending | — |
| 2101 | Your application should have independent internal systems instead of putting every feature inside one large editor file. | Pending audit | — | Pending | — |
| 2102 | Suggested application architecture | Pending audit | — | Pending | — |
| 2103 | Presentation Layer | Pending audit | — | Pending | — |
| 2105 | Home • Timeline • Preview • Inspector • Panels | Pending audit | — | Pending | — |
| 2108 | Application Logic Layer | Pending audit | — | Pending | — |
| 2110 | Project Manager • Timeline Controller • Undo/Redo • State Management | Pending audit | — | Pending | — |
| 2113 | Editing Engine | Pending audit | — | Pending | — |
| 2115 | Video Engine • Audio Engine • Animation Engine • Compositing Engine | Pending audit | — | Pending | — |
| 2118 | Media Processing Layer | Pending audit | — | Pending | — |
| 2120 | Decoder • Encoder • Renderer • GPU Processing • Audio Processing | Pending audit | — | Pending | — |
| 2123 | Storage & System Layer | Pending audit | — | Pending | — |
| 2125 | File System • Database • Cache • Media Storage • Hardware | Pending audit | — | Pending | — |

#### 33.1 Core Software Components

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2129 | Component · Responsibility | Pending audit | — | Pending | — |
| 2130 | UI Engine · Application interface | Pending audit | — | Pending | — |
| 2131 | Project Engine · Project creation and management | Pending audit | — | Pending | — |
| 2132 | Media Engine · Import and media decoding | Pending audit | — | Pending | — |
| 2133 | Timeline Engine · Track and clip management | Pending audit | — | Pending | — |
| 2134 | Video Engine · Video processing | Pending audit | — | Pending | — |
| 2135 | Audio Engine · Audio processing | Pending audit | — | Pending | — |
| 2136 | Rendering Engine · Final video rendering | Pending audit | — | Pending | — |
| 2137 | Animation Engine · Keyframes and interpolation | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 2138 | Effects Engine · Visual effects | Pending audit | — | Pending | — |
| 2139 | Compositing Engine · Layer composition | Pending audit | — | Pending | — |
| 2140 | Color Engine · Color correction and grading | Pending audit | — | Pending | — |
| 2141 | Text Engine · Typography and text rendering | Pending audit | — | Pending | — |
| 2142 | Subtitle Engine · Caption management | Pending audit | — | Pending | — |
| 2143 | Export Engine · Encoding and output | Pending audit | — | Pending | — |
| 2144 | Cache Engine · Performance and caching | Pending audit | — | Pending | — |
| 2145 | GPU Engine · Hardware acceleration | Pending audit | — | Pending | — |

#### 33.2 Technologies Worth Exploring

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2148 | Since you're building a desktop editing application, these are worth investigating: | Pending audit | — | Pending | — |
| 2149 | Technology · Usage | Pending audit | — | Pending | — |
| 2150 | Flutter · Desktop application UI | Pending audit | — | Pending | — |
| 2151 | C++ · High-performance editing engine | Pending audit | — | Pending | — |
| 2152 | FFmpeg · Media decoding, encoding and processing | Pending audit | — | Pending | — |
| 2153 | Qt · Native desktop UI or C++ tooling | Pending audit | — | Pending | — |
| 2154 | OpenGL · GPU graphics rendering | Pending audit | — | Pending | — |
| 2155 | Vulkan · Advanced GPU processing | Pending audit | — | Pending | — |
| 2156 | Metal · Apple GPU acceleration | Pending audit | — | Pending | — |
| 2157 | Direct3D · Windows GPU acceleration | Pending audit | — | Pending | — |
| 2158 | OpenCL · Parallel computing | Pending audit | — | Pending | — |
| 2159 | SQLite · Project and metadata database | Pending audit | — | Pending | — |
| 2160 | JSON · Project configuration and serialization | Pending audit | — | Pending | — |
| 2161 | FreeType · Font rendering | Pending audit | — | Pending | — |
| 2162 | HarfBuzz · Text shaping | Pending audit | — | Pending | — |
| 2163 | libass · Subtitle rendering | Pending audit | — | Pending | — |
| 2164 | Rubber Band · Audio time stretching | Pending audit | — | Pending | — |
| 2165 | PortAudio · Audio input/output | Pending audit | — | Pending | — |
| 2167 | My recommendation: Keep Flutter responsible for the interface and interaction, while a separate native C++ engine handles demanding media processing. FFmpeg is a strong starting point, but it will not automatically provide a complete professional editing engine. | Pending audit | — | Pending | — |

### 34. Essential Editing Engine Requirements

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2169 | These are not visible features, but they determine whether your application actually works professionally. | Pending audit | — | Pending | — |

#### 34.1 Timeline Engine

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2171 | Frame-Accurate Time Representation | Pending audit | — | Pending | — |
| 2172 | Frame Rate Conversion | Pending audit | — | Pending | — |
| 2173 | Timecode Management | Pending audit | — | Pending | — |
| 2174 | Track Scheduling | Pending audit | — | Pending | — |
| 2175 | Clip Scheduling | Pending audit | — | Pending | — |
| 2176 | Overlapping Clip Management | Pending audit | — | Pending | — |
| 2177 | Timeline Composition | Pending audit | — | Pending | — |
| 2178 | Audio/Video Synchronization | Pending audit | — | Pending | — |
| 2179 | Multi-Track Composition | Pending audit | — | Pending | — |
| 2180 | Clip Boundary Validation | Pending audit | — | Pending | — |
| 2181 | Ripple Calculation | Pending audit | — | Pending | — |
| 2182 | Timeline State Management | Pending audit | — | Pending | — |

#### 34.2 Preview Engine

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2184 | Real-Time Preview | Pending audit | — | Pending | — |
| 2185 | Frame Rendering | Pending audit | — | Pending | — |
| 2186 | Video Decoding | Pending audit | — | Pending | — |
| 2187 | Frame Buffer Management | Pending audit | — | Pending | — |
| 2188 | GPU Texture Management | Pending audit | — | Pending | — |
| 2189 | Preview Caching | Pending audit | — | Pending | — |
| 2190 | Playback Synchronization | Pending audit | — | Pending | — |
| 2191 | Preview Quality Scaling | Pending audit | — | Pending | — |
| 2192 | Dropped Frame Detection | Pending audit | — | Pending | — |
| 2193 | Asynchronous Frame Decoding | Pending audit | — | Pending | — |

#### 34.3 Rendering Engine

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2195 | Frame Composition | Pending audit | — | Pending | — |
| 2196 | Layer Rendering | Pending audit | — | Pending | — |
| 2197 | Transform Rendering | Pending audit | — | Pending | — |
| 2198 | Text Rendering | Pending audit | — | Pending | — |
| 2199 | Effect Processing | Pending audit | — | Pending | — |
| 2200 | Color Processing | Pending audit | — | Pending | — |
| 2201 | Mask Processing | Pending audit | — | Pending | — |
| 2202 | Audio Mixing | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart, EditorMediaChannel.kt | Audio-mix unit tests and desktop FFmpeg overlap test | Android playback sync and device-specific behavior pending. |
| 2203 | Frame Scheduling | Pending audit | — | Pending | — |
| 2204 | Render Queue | Pending audit | — | Pending | — |
| 2205 | Hardware Encoding | Pending audit | — | Pending | — |
| 2206 | Software Encoding | Pending audit | — | Pending | — |
| 2207 | Render Error Handling | Pending audit | — | Pending | — |

#### 34.4 Editing Reliability

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2209 | Non-Destructive Editing | Pending audit | — | Pending | — |
| 2210 | Undo/Redo Command System | Partial | lib/main.dart, lib/project_store.dart, lib/timeline_editor_screen.dart | Autosave, recovery and undo/redo automated tests | Local project dashboard and recovery. Phone filesystem and lifecycle acceptance remain open. |
| 2211 | Automatic Saving | Pending audit | — | Pending | — |
| 2212 | Crash Recovery | Pending audit | — | Pending | — |
| 2213 | Background Processing | Pending audit | — | Pending | — |
| 2214 | Thread Management | Pending audit | — | Pending | — |
| 2215 | Memory Management | Pending audit | — | Pending | — |
| 2216 | GPU Memory Management | Pending audit | — | Pending | — |
| 2217 | Cache Invalidation | Pending audit | — | Pending | — |
| 2218 | File Locking | Pending audit | — | Pending | — |
| 2219 | Project Integrity Validation | Pending audit | — | Pending | — |
| 2220 | Export Consistency | Pending audit | — | Pending | — |

### 35. Complete Development Roadmap – Build It Step by Step

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2222 | Do not attempt to develop all 35 modules simultaneously. Build the editing engine first, then connect the interface to it. | Pending audit | — | Pending | — |
| 2224 | Here is the order I recommend. | Pending audit | — | Pending | — |
| 2225 | Development phases | Pending audit | — | Pending | — |

#### 1. Phase 1 – Application Foundation

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2227 | Start here | Pending audit | — | Pending | — |
| 2228 | Application structure | Pending audit | — | Pending | — |
| 2229 | Home dashboard | Pending audit | — | Pending | — |
| 2230 | Project creation | Pending audit | — | Pending | — |
| 2231 | Project settings | Pending audit | — | Pending | — |
| 2232 | Project saving | Pending audit | — | Pending | — |
| 2233 | Project loading | Pending audit | — | Pending | — |
| 2234 | Basic UI layout | Pending audit | — | Pending | — |

#### 2. Phase 2 – Media Management

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2236 | Media importing | Pending audit | — | Pending | — |
| 2237 | File browser | Pending audit | — | Pending | — |
| 2238 | Media library | Pending audit | — | Pending | — |
| 2239 | Thumbnail generation | Pending audit | — | Pending | — |
| 2240 | Video metadata | Pending audit | — | Pending | — |
| 2241 | Audio waveform generation | Partial | lib/timeline_editor_screen.dart | FFmpeg PNG waveform output test | On-demand source waveform. Scrolling waveform lane and live recording waveform pending. |
| 2242 | Media preview | Pending audit | — | Pending | — |

#### 3. Phase 3 – Timeline Engine

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2244 | Video tracks | Pending audit | — | Pending | — |
| 2245 | Audio tracks | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart, EditorMediaChannel.kt | Audio-mix unit tests and desktop FFmpeg overlap test | Android playback sync and device-specific behavior pending. |
| 2246 | Timeline ruler | Pending audit | — | Pending | — |
| 2247 | Playhead | Partial | lib/timeline_editor_screen.dart, lib/timeline_media.dart | Shared timeline tests and real FFmpeg waveform fixture | Centered playhead, source images, and waveform panels. Android scroll and performance pending. |
| 2248 | Clip positioning | Pending audit | — | Pending | — |
| 2249 | Drag and drop | Pending audit | — | Pending | — |
| 2250 | Timeline zoom | Partial | lib/timeline_editor_screen.dart, lib/video_timeline.dart | Clean analysis and Android engineering assembly | Two-finger and button zoom, a time ruler and centered playhead. Physical gesture acceptance pending. |
| 2251 | Track management | Pending audit | — | Pending | — |

#### 4. Phase 4 – Basic Video Editing

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2253 | Split | Pending audit | — | Pending | — |
| 2254 | Trim | Pending audit | — | Pending | — |
| 2255 | Crop | Pending audit | — | Pending | — |
| 2256 | Rotate | Pending audit | — | Pending | — |
| 2257 | Flip | Pending audit | — | Pending | — |
| 2258 | Delete | Pending audit | — | Pending | — |
| 2259 | Duplicate | Pending audit | — | Pending | — |
| 2260 | Freeze frame | Partial | lib/editor_models.dart, lib/video_timeline.dart, lib/clip_render_filters.dart | Freeze frame pixel test and duration persistence regression | Adjustable duration from 0.25 to 15 seconds. Native decoding pending. |
| 2261 | Reverse | Partial | lib/long_reverse.dart, lib/gallery_export_service.dart | Real demuxed reverse video and audio fixture and high-resolution staging guard | Up to 120 source seconds. Staging edge at most 1,440 pixels and temporary slices capped at 320 MiB. Full duration on device remains unmeasured. |

#### 5. Phase 5 – Transform Engine

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2263 | Position X/Y | Pending audit | — | Pending | — |
| 2264 | Scale X/Y | Pending audit | — | Pending | — |
| 2265 | Rotation | Pending audit | — | Pending | — |
| 2266 | Anchor point | Pending audit | — | Pending | — |
| 2267 | Opacity | Pending audit | — | Pending | — |
| 2268 | Manual preview dragging | Partial | lib/canvas_item_gesture.dart, lib/timeline_editor_screen.dart | Flutter regression verifies the item moves before release and commits on release | Android frame timing and preview-to-export comparison pending |
| 2269 | Alignment guides | Pending audit | — | Pending | — |
| 2270 | Numeric controls | Pending audit | — | Pending | — |

#### 6. Phase 6 – Text & Typography

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2272 | Text creation | Pending audit | — | Pending | — |
| 2273 | Font management | Pending audit | — | Pending | — |
| 2274 | Font size | Pending audit | — | Pending | — |
| 2275 | Text alignment | Pending audit | — | Pending | — |
| 2276 | Stroke | Pending audit | — | Pending | — |
| 2277 | Shadow | Pending audit | — | Pending | — |
| 2278 | Background | Pending audit | — | Pending | — |
| 2279 | Text animations | Pending audit | — | Pending | — |

#### 7. Phase 7 – Audio Engine

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2281 | Audio tracks | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart, EditorMediaChannel.kt | Audio-mix unit tests and desktop FFmpeg overlap test | Android playback sync and device-specific behavior pending. |
| 2282 | Waveforms | Pending audit | — | Pending | — |
| 2283 | Volume | Pending audit | — | Pending | — |
| 2284 | Fade | Pending audit | — | Pending | — |
| 2285 | EQ | Pending audit | — | Pending | — |
| 2286 | Audio effects | Pending audit | — | Pending | — |
| 2287 | Noise reduction | Partial | lib/audio_mix.dart, lib/gallery_export_service.dart | Desktop FFmpeg DSP and sidechain ducking test | Additional audio processing and source-keyed ducking. Android output and full multiband tools pending. |
| 2288 | Audio mixing | Pending audit | — | Pending | — |

#### 8. Phase 8 – Transitions & Effects

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2290 | Transition library | Pending audit | — | Pending | — |
| 2291 | Effect library | Pending audit | — | Pending | — |
| 2292 | Effect inspector | Pending audit | — | Pending | — |
| 2293 | Effect stacking | Pending audit | — | Pending | — |
| 2294 | Effect presets | Pending audit | — | Pending | — |
| 2295 | Filters | Pending audit | — | Pending | — |

#### 9. Phase 9 – Animation System

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2297 | Keyframes | Partial | lib/keyframe_curve.dart, lib/clip_render_filters.dart, lib/visual_layer.dart, lib/layer_transform_filters.dart | Saved properties and real rendered layer transforms, masks, hue and vignette | Selected effects and existing shapes. General crop, masks and arbitrary effect controls remain open. Android playback pending. |
| 2298 | Interpolation | Pending audit | — | Pending | — |
| 2299 | Easing | Pending audit | — | Pending | — |
| 2300 | Graph editor | Pending audit | — | Pending | — |
| 2301 | Motion paths | Pending audit | — | Pending | — |
| 2302 | Property animation | Pending audit | — | Pending | — |

#### 10. Phase 10 – Color Grading

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2304 | Color wheels | Pending audit | — | Pending | — |
| 2305 | RGB curves | Partial | lib/render_look.dart, lib/clip_render_filters.dart | Desktop FFmpeg LUT, hue, channel curve, lightness and sharpen render test | Global HSL, master/RGB midpoint curves, .cube 3D LUT import, Gaussian blur, sharpen and vignette. Per-range controls pending. |
| 2306 | HSL | Pending audit | — | Pending | — |
| 2307 | LUTs | Partial | lib/render_look.dart, lib/clip_render_filters.dart | Desktop FFmpeg LUT, hue, channel curve, lightness and sharpen render test | Global HSL, master/RGB midpoint curves, .cube 3D LUT import, Gaussian blur, sharpen and vignette. Per-range controls pending. |
| 2308 | Scopes | Pending audit | — | Pending | — |
| 2309 | Color management | Pending audit | — | Pending | — |

#### 11. Phase 11 – Advanced Editing

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2311 | Speed ramping | Partial | lib/speed_curve.dart, lib/video_timeline.dart | Real three- and 24-second A/V tempo fixtures and pitch checks | Time-aligned interval tempo updates. Sample accuracy, audio detachment, extreme ramps and long Android renders remain open. |
| 2312 | Masking | Partial | lib/visual_layer.dart, lib/overlay_video_preview.dart, lib/gallery_export_service.dart | Desktop FFmpeg circular-mask compositor test | Static images, stickers and muted video layers with circular masks. Android texture timing pending. |
| 2313 | Compositing | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Real FFmpeg output tested for all six modes including alpha, active duration and unaffected surrounding pixels | Multiply, Screen, Overlay, Darken, Lighten and Difference on visual layers. Additional blend modes and phone verification open. |
| 2314 | Chroma key | Partial | lib/visual_layer.dart, lib/gallery_export_service.dart | Desktop FFmpeg diamond feather and green-key pixel test | Circle, diamond and rounded rectangle masks, plus green keying on video overlays. Arbitrary masks and blend modes pending. |
| 2315 | Motion tracking | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 2316 | Stabilization | Pending audit | — | Pending | — |
| 2317 | Multicam editing | Pending audit | — | Pending | — |

#### 12. Phase 12 – AI Tools

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2319 | Automatic captions | Partial | speech_core.cpp, OfflineCaptionChannel.kt, lib/offline_caption_dialog.dart | Matched five-recording Urdu decoder comparison, Flutter caption timing tests, Android ABI assembly | Beam four depends on memory. Recognition varies with recording and model. Android runtime and memory measurements pending. |
| 2320 | Voice enhancement | Partial | lib/neural_denoise.dart, lib/audio_mix.dart, lib/gallery_export_service.dart | Weights matched Xiph originals, actual FFmpeg strength and noise-attenuation test | Speech noise reduction on a separate audio track. Device execution and real-room quality pending. |
| 2321 | Background removal | Partial | TemporalMask.kt, OfflineImageChannel.kt, lib/person_sequence.dart | Two native mask unit tests plus Flutter persistence and desktop alpha rendering | People only. 6/12/24 fps modes up to 60/30/20 seconds. Device quality, RAM and heat pending. |
| 2322 | Object tracking | Partial | lib/object_tracker.dart, lib/motion_path.dart, lib/layer_transform_filters.dart | Synthetic pose and brightness tests, reacquisition after two occluded frames, rendered transforms | One manually seeded textured region in a forward clip up to 30 seconds. Perspective, lookalikes and long occlusions remain open. |
| 2323 | Scene detection | Pending audit | — | Pending | — |
| 2324 | AI reframing | Partial | OfflineImageChannel.kt, lib/motion_path.dart, lib/clip_render_filters.dart | FFmpeg crop pixel positions measured across the rendered clip | One prominent person in a forward clip up to 30 seconds. Multiple subjects and scene cuts pending. |

#### 13. Phase 13 – Export Engine

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2326 | Resolution settings | Pending audit | — | Pending | — |
| 2327 | FPS settings | Pending audit | — | Pending | — |
| 2328 | Codec selection | Pending audit | — | Pending | — |
| 2329 | Bitrate | Partial | lib/editor_models.dart, lib/gallery_export_service.dart, lib/timeline_editor_screen.dart | Encoded stream validation and offline Android build | Integer 24/25/30/50/60 fps, resolution presets and H.264 target or automatic bitrate. Native settings matrix pending. |
| 2330 | Audio settings | Pending audit | — | Pending | — |
| 2331 | Rendering queue | Pending audit | — | Pending | — |
| 2332 | Export verification | Pending audit | — | Pending | — |

#### 14. Phase 14 – Professional Features

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2334 | Proxy workflow | Pending audit | — | Pending | — |
| 2335 | GPU acceleration | Pending audit | — | Pending | — |
| 2336 | Node compositing | Pending audit | — | Pending | — |
| 2337 | 3D graphics | Pending audit | — | Pending | — |
| 2338 | Advanced audio mixing | Pending audit | — | Pending | — |
| 2339 | Professional media formats | Pending audit | — | Pending | — |

#### 15. Phase 15 – Final Optimization

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2341 | Performance testing | Pending audit | — | Pending | — |
| 2342 | Memory optimization | Pending audit | — | Pending | — |
| 2343 | Crash testing | Pending audit | — | Pending | — |
| 2344 | Large project testing | Pending audit | — | Pending | — |
| 2345 | Export quality testing | Pending audit | — | Pending | — |
| 2346 | UI polishing | Pending audit | — | Pending | — |
| 2347 | Installer and deployment | Pending audit | — | Pending | — |

### 36. Testing Checklist – Every Feature Must Actually Work

| Roadmap line | Requirement | Status | Source | Test evidence | Limits |
|---:|---|---|---|---|---|
| 2350 | A professional editing application should be tested against real editing scenarios, not just whether buttons respond. | Pending audit | — | Pending | — |
| 2351 | Test · Expected result | Pending audit | — | Pending | — |
| 2352 | Import 4K video · Correctly imports and previews | Pending audit | — | Pending | — |
| 2353 | Drag video to timeline · Clip appears at the correct position | Pending audit | — | Pending | — |
| 2354 | Move clip manually · Accurate frame-level movement | Pending audit | — | Pending | — |
| 2355 | Resize video · Correct proportions | Pending audit | — | Pending | — |
| 2356 | Change position X/Y · Preview updates immediately | Pending audit | — | Pending | — |
| 2357 | Change rotation · Correct visual rotation | Pending audit | — | Pending | — |
| 2358 | Add text overlay · Text appears at correct coordinates | Pending audit | — | Pending | — |
| 2359 | Change font · Correct font is rendered | Pending audit | — | Pending | — |
| 2360 | Add keyframe · Property changes over time | Pending audit | — | Pending | — |
| 2361 | Split clip · Both resulting clips play correctly | Pending audit | — | Pending | — |
| 2362 | Add transition · Transition renders correctly | Pending audit | — | Pending | — |
| 2363 | Change audio volume · Actual output volume changes | Pending audit | — | Pending | — |
| 2364 | Add multiple tracks · Layers composite correctly | Pending audit | — | Pending | — |
| 2365 | Save project · All edits are preserved | Pending audit | — | Pending | — |
| 2366 | Reopen project · Project restores accurately | Pending audit | — | Pending | — |
| 2367 | Export 1080p · Correct resolution and timing | Pending audit | — | Pending | — |
| 2368 | Export 4K · Correct resolution and frame rate | Pending audit | — | Pending | — |
| 2369 | Cancel export · Rendering stops safely | Partial | lib/project_store.dart, lib/render_job.dart, tool/verify_windows.ps1, test/support/ffmpeg_fixture.dart | Valid save journal recovery, render progress regression, unbounded PCM and process timeout regression | Desktop resource controls and Android storage preflight. Handset cancellation, unexpected termination and Gallery publication remain to be tested. |
| 2370 | Crash recovery · Recoverable work is restored | Pending audit | — | Pending | — |
| 2372 | Additional testing should cover variable frame rates, missing media, corrupted files, unsupported codecs, long timelines, multiple audio channels, Unicode fonts, and projects with hundreds of clips. | Pending audit | — | Pending | — |
