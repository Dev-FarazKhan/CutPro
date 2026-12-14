# Dependencies and license evidence

## December 9 dependency and model changes

The existing pinned Whisper, LiteRT, person segmentation and RNNoise artifacts remain in use. Urdu beam search and batched decoding use the existing MIT whisper.cpp runtime. Temporal smoothing, pose tracking, and speed scheduling are implemented in CutPro and use the existing Android stack. The audio tempo graph uses the Rubber Band filter already present in the packaged FFmpeg binaries. Public distribution of the APK requires verifying the exact native binary configuration and its applicable source and notice obligations.

JUnit 4.13.2 is used for Android JVM-only mask tests under Eclipse Public License 1.0. The cached JAR SHA-256 is 8e495b634469d64fb8acfa3495a065cbacc8a0fff55ce1e31007be4c16dc57d3. JUnit and its Hamcrest test dependency are excluded from the app's runtime dependency configuration. [JUnit license](https://github.com/junit-team/junit4/blob/r4.13.2/LICENSE-junit.txt)

Package versions and dependency roles come from pubspec.lock. License labels are inferred from the license file shipped with the matching local package. Review the original license and notice files for redistribution.

The existing Android export depends on the native FFmpeg build provided by the FFmpegKit package. The code requests libx264 and AAC. Confirm the licensing and notices of the exact bundled binaries, encoders, and app assets before distribution. The package table documents Flutter package files and does not establish native binary or asset licensing.

The project retains its existing Firebase integration. Inference runs locally. The optional speech model download uses the pinned upstream artifact.

| Native AI dependency | License | Pinned artifact |
|---|---|---|
| whisper.cpp v1.9.6 runtime | MIT | Vendored runtime source at android/app/src/main/cpp/vendor/whisper.cpp |
| Whisper Tiny multilingual Q5_1 | MIT | 32,152,673 bytes, SHA-256 818710568da3ca15689e31a743197b520007872ff9576237bda97bd1b469c3d7 |
| LiteRT 1.4.2 and its Java API | Apache-2.0 | Vendored Google Maven AARs at android/app/libs/ai |
| MediaPipe Selfie Segmentation | Apache-2.0 | 249,537 bytes, SHA-256 191ac9529ae506ee0beefa6b2c945a172dab9d07d1e802a290a4e4038226658b |
| Whisper Base multilingual Q5_1 | MIT | 59,707,625 bytes, SHA-256 422f1ae452ade6f30a004d7e5c6a43195e4433bc370bf23fac9cc591f01a8898 |
| Whisper Small multilingual Q5_1 | MIT | 190,085,487 bytes, SHA-256 ae85e4a935d7a567bd102fe55afc16bb595bdb618e11b2fc7591bc08120411bb |
| Xiph RNNoise v0.1 model | BSD-3-Clause | 302,903 bytes, SHA-256 6b8943dc4a9b6b24425873992a44f29c0577503276456af46a8854774faeb294 |

The original [Xiph model and license](https://github.com/xiph/rnnoise/tree/v0.1) apply to the bundled RNNoise weights. Every numeric weight in the [FFmpeg-format conversion](https://github.com/richardpl/arnndn-models/blob/c670d8220c9db2667f0879541f9dd80bc5abfbdc/std.rnnn) was compared to the tagged Xiph v0.1 source. The Android APK packages the model and the original BSD notice in the Flutter asset bundle.

CutPro uses the vendored Whisper runtime’s dynamic time warping to align recognized text with the project audio. It uses the existing multilingual Tiny, Base and Small weights. Android requires 160 MiB of additional free memory above the selected model’s existing threshold to enable this alignment. If the extra memory is unavailable, CutPro retains the existing heuristic timing route. The synchronized mode required no additional model, SDK or package.

Offline AI notices ship in android/app/src/main/assets/offline_ai. The optional Whisper weights are downloaded by the user from the pinned source and are excluded from the APK and source archive. Desktop fixtures were used for verification and are excluded from delivery.

| Dependency | Version | Role | Installed license evidence |
|---|---|---|---|
| android_file_picker | 2.2.2 | transitive | MIT text in LICENSE |
| args | 2.7.0 | transitive | BSD-family text in LICENSE |
| async | 2.13.1 | transitive | BSD-family text in LICENSE |
| boolean_selector | 2.1.2 | transitive | BSD-family text in LICENSE |
| characters | 1.4.1 | transitive | BSD-family text in LICENSE |
| clock | 1.1.3 | transitive | Apache-2.0 text in LICENSE |
| cloud_firestore | 5.6.12 | direct main | BSD-family text in LICENSE |
| cloud_firestore_platform_interface | 6.6.12 | transitive | BSD-family text in LICENSE |
| cloud_firestore_web | 4.4.12 | transitive | BSD-family text in LICENSE |
| code_assets | 1.2.1 | transitive | BSD-family text in LICENSE |
| collection | 1.19.1 | transitive | BSD-family text in LICENSE |
| cross_file | 0.3.5+5 | transitive | BSD-family text in LICENSE |
| crypto | 3.0.8 | transitive | BSD-family text in LICENSE |
| csslib | 1.0.2 | transitive | BSD-family text in LICENSE |
| cupertino_icons | 1.0.9 | direct main | MIT text in LICENSE |
| dbus | 0.8.1 | transitive | GPL text in LICENSE |
| fake_async | 1.3.3 | transitive | Apache-2.0 text in LICENSE |
| ffi | 2.2.0 | transitive | BSD-family text in LICENSE |
| ffi_leak_tracker | 0.1.2 | transitive | BSD-family text in LICENSE |
| ffmpeg_kit_flutter_new | 5.0.0 | direct main | LGPL text in LICENSE |
| ffmpeg_kit_flutter_platform_interface | 0.2.1 | transitive | MIT text in LICENSE |
| file_picker | 13.4.1 | direct main | MIT text in LICENSE |
| file_picker_darwin | 2.5.2 | transitive | MIT text in LICENSE |
| file_picker_linux | 2.0.5 | transitive | MIT text in LICENSE |
| file_picker_platform_interface | 4.3.0 | transitive | MIT text in LICENSE |
| file_picker_web | 4.2.2 | transitive | MIT text in LICENSE |
| file_selector_linux | 0.9.4+1 | transitive | BSD-family text in LICENSE |
| file_selector_macos | 0.9.5+2 | transitive | BSD-family text in LICENSE |
| file_selector_platform_interface | 2.7.0 | transitive | BSD-family text in LICENSE |
| file_selector_windows | 0.9.3+6 | transitive | BSD-family text in LICENSE |
| firebase_auth | 5.7.0 | direct main | BSD-family text in LICENSE |
| firebase_auth_platform_interface | 7.7.3 | transitive | BSD-family text in LICENSE |
| firebase_auth_web | 5.15.3 | transitive | BSD-family text in LICENSE |
| firebase_core | 3.15.2 | direct main | BSD-family text in LICENSE |
| firebase_core_platform_interface | 6.0.3 | transitive | BSD-family text in LICENSE |
| firebase_core_web | 2.24.1 | transitive | BSD-family text in LICENSE |
| flutter | 0.0.0 | direct main | BSD-family text in LICENSE |
| flutter_lints | 6.0.0 | direct dev | BSD-family text in LICENSE |
| flutter_plugin_android_lifecycle | 2.0.35 | transitive | BSD-family text in LICENSE |
| flutter_test | 0.0.0 | direct dev | License file not identified |
| flutter_web_plugins | 0.0.0 | transitive | License file not identified |
| gal | 2.3.3 | direct main | BSD-family text in LICENSE |
| google_identity_services_web | 0.3.3+1 | transitive | BSD-family text in LICENSE |
| google_sign_in | 6.3.0 | direct main | BSD-family text in LICENSE |
| google_sign_in_android | 6.2.1 | transitive | BSD-family text in LICENSE |
| google_sign_in_ios | 5.9.0 | transitive | BSD-family text in LICENSE |
| google_sign_in_platform_interface | 2.5.0 | transitive | BSD-family text in LICENSE |
| google_sign_in_web | 0.12.4+4 | transitive | BSD-family text in LICENSE |
| hooks | 2.0.2 | transitive | BSD-family text in LICENSE |
| html | 0.15.7 | transitive | MIT text in LICENSE |
| http | 1.6.0 | transitive | BSD-family text in LICENSE |
| http_parser | 4.1.2 | transitive | BSD-family text in LICENSE |
| image_picker | 1.2.4 | direct main | Apache-2.0 text in LICENSE |
| image_picker_android | 0.8.13+25 | transitive | Apache-2.0 text in LICENSE |
| image_picker_for_web | 3.1.1 | transitive | BSD-family text in LICENSE |
| image_picker_ios | 0.8.13+16 | transitive | Apache-2.0 text in LICENSE |
| image_picker_linux | 0.2.2 | transitive | BSD-family text in LICENSE |
| image_picker_macos | 0.2.2+1 | transitive | BSD-family text in LICENSE |
| image_picker_platform_interface | 2.11.2 | transitive | BSD-family text in LICENSE |
| image_picker_windows | 0.2.2 | transitive | BSD-family text in LICENSE |
| jni | 1.2.1 | transitive | BSD-family text in LICENSE |
| jni_flutter | 1.1.0 | transitive | BSD-family text in LICENSE |
| jni_util | 1.0.0 | transitive | BSD-family text in LICENSE |
| json_annotation | 4.12.0 | transitive | BSD-family text in LICENSE |
| leak_tracker | 11.0.2 | transitive | BSD-family text in LICENSE |
| leak_tracker_flutter_testing | 3.0.10 | transitive | BSD-family text in LICENSE |
| leak_tracker_testing | 3.0.2 | transitive | BSD-family text in LICENSE |
| lints | 6.1.0 | transitive | BSD-family text in LICENSE |
| logging | 1.3.0 | transitive | BSD-family text in LICENSE |
| matcher | 0.12.20 | transitive | BSD-family text in LICENSE |
| material_color_utilities | 0.13.0 | transitive | Apache-2.0 text in LICENSE |
| meta | 1.18.3 | transitive | BSD-family text in LICENSE |
| mime | 2.1.0 | transitive | BSD-family text in LICENSE |
| objective_c | 9.5.0 | transitive | BSD-family text in LICENSE |
| package_config | 3.0.0 | transitive | BSD-family text in LICENSE |
| path | 1.9.1 | direct main | BSD-family text in LICENSE |
| path_provider | 2.1.6 | direct main | BSD-family text in LICENSE |
| path_provider_android | 2.3.1 | transitive | BSD-family text in LICENSE |
| path_provider_foundation | 2.6.0 | transitive | BSD-family text in LICENSE |
| path_provider_linux | 2.2.2 | transitive | BSD-family text in LICENSE |
| path_provider_platform_interface | 2.1.3 | transitive | BSD-family text in LICENSE |
| path_provider_windows | 2.3.0 | transitive | BSD-family text in LICENSE |
| permission_handler | 11.4.0 | direct main | MIT text in LICENSE |
| permission_handler_android | 12.1.0 | transitive | MIT text in LICENSE |
| permission_handler_apple | 9.6.5 | transitive | MIT text in LICENSE |
| permission_handler_html | 0.1.4+1 | transitive | MIT text in LICENSE |
| permission_handler_platform_interface | 4.5.0 | transitive | MIT text in LICENSE |
| permission_handler_windows | 0.2.6 | transitive | MIT text in LICENSE |
| petitparser | 7.0.2 | transitive | MIT text in LICENSE |
| platform | 3.2.0 | transitive | BSD-family text in LICENSE |
| plugin_platform_interface | 2.1.8 | transitive | BSD-family text in LICENSE |
| pub_semver | 2.2.1 | transitive | BSD-family text in LICENSE |
| record_use | 0.6.0 | transitive | BSD-family text in LICENSE |
| sky_engine | 0.0.0 | transitive | Apache-2.0 text in license |
| source_span | 1.10.2 | transitive | BSD-family text in LICENSE |
| speech_to_text | 7.5.0 | direct main | BSD-family text in LICENSE |
| speech_to_text_platform_interface | 2.5.0 | transitive | BSD-family text in LICENSE |
| speech_to_text_windows | 1.0.1 | transitive | BSD-family text in LICENSE |
| stack_trace | 1.12.2 | transitive | BSD-family text in LICENSE |
| stream_channel | 2.1.4 | transitive | BSD-family text in LICENSE |
| string_scanner | 1.4.1 | transitive | BSD-family text in LICENSE |
| term_glyph | 1.2.2 | transitive | BSD-family text in LICENSE |
| test_api | 0.7.12 | transitive | BSD-family text in LICENSE |
| typed_data | 1.4.0 | transitive | BSD-family text in LICENSE |
| vector_math | 2.4.0 | transitive | BSD-family text in LICENSE |
| video_player | 2.14.1 | direct main | BSD-family text in LICENSE |
| video_player_android | 2.13.0 | transitive | BSD-family text in LICENSE |
| video_player_avfoundation | 2.12.5 | transitive | BSD-family text in LICENSE |
| video_player_platform_interface | 6.9.0 | transitive | BSD-family text in LICENSE |
| video_player_web | 2.4.0 | transitive | BSD-family text in LICENSE |
| vm_service | 15.4.0 | transitive | BSD-family text in LICENSE |
| web | 1.1.2 | transitive | BSD-family text in LICENSE |
| win32 | 6.4.0 | transitive | BSD-family text in LICENSE |
| windows_file_picker | 2.0.2 | transitive | MIT text in LICENSE |
| xdg_directories | 1.1.0 | transitive | BSD-family text in LICENSE |
| xml | 7.0.1 | transitive | MIT text in LICENSE |
| yaml | 3.1.4 | transitive | MIT text in LICENSE |
