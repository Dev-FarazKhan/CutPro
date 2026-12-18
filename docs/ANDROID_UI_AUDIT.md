# Android UI audit — 2026-12-14

Source: 42 screenshots supplied by the developer from the current Android application. Screenshots are visual evidence, not proof of all tool behavior. The developer also reported a clean local Flutter analysis and a successful debug APK build (Gradle assembleDebug, 360.6 seconds). The build was not independently reproduced during this audit.

## Screen inventory

| Area | Screenshots | Observation and proposed improvement |
| --- | ---: | --- |
| Sign in and home | 2 | Email/password, Google and guest entry are visible; harmonize the scissors sign-in mark with the CP app mark and localize mixed-language copy. Verify all auth routes. |
| Templates | 2 | Search, favorites, categories, preview and two-video templates visible. Review clipped title artwork and thumbnail aspect handling. |
| Projects and account | 2 | Search, saved count, menu and account sign-out visible. Repeated names/thumbnails warrant investigation; they do not prove duplicate records. Review default naming and optional metadata display. |
| Editor tools and tracks | 9 | Multiple scroll positions show edit tools, transport, tracks and motion categories. Improve discoverability, label truncation and timeline vertical space; avoid duplicate commands where unnecessary. |
| Feature guide | 2 | Guide and suggestions visible. Verify answers against implemented operations and ensure scrolling and keyboard access. |
| Export | 4 | MP4/H.264 settings, 360p–2160p, 24–60 fps and automatic or manual bitrate options displayed. Device support, final metadata and Gallery playback remain unverified. |
| Text and captions | 7 | Add Text, font import, typography controls, visible text overlay, on-device transcription, review screen with 338 timed captions, and applied caption preview shown. Check overlapping baked-in source captions versus generated captions before classifying duplicate text as a bug. |
| Effects and filters | 2 | Effects have generic icons; filters show thumbnails. Evaluate previews, strength and application scope. |
| Adjustments | 5 | Brightness, contrast, exposure, hue, curve sliders, LUT import and reset shown. Group controls and verify preview/export parity. |
| Aspect, speed, volume, transform, transitions, keyframes, background | 7 | Menus and controls visible. Transition browser appears disabled in the shown context; verify whether a second adjacent clip is required and explain the unavailable state. |

Total: 42 supplied screenshots. Screen visibility does not establish that every operation works.

## Priority order

1. P0: physical-device export and Gallery playback, project persistence, and caption timing/parity.
2. P1: small-screen editor layout, toolbar navigation, track labels and clear disabled states.
3. P1: project naming and identity, authentication flows, template preview fitting.
4. P2: typography hierarchy, visual previews, adjustment grouping and onboarding consistency.

## Evidence handling

The screenshot pack was reviewed privately. Account details and third-party footage or template assets must not be published without appropriate clearance. A separate selection of five sign-in/export screenshots was prepared locally; no image is asserted to be stored in this repository yet. Capture future public examples using owned or appropriately licensed media. Label mockups separately from runtime evidence.

Related existing issues: caption synchronization, timeline/canvas gestures, template/Gallery acceptance and redistribution audit.
