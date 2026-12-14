package com.example.cutpro

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private var editorMedia: EditorMediaChannel? = null
    private var offlineCaptions: OfflineCaptionChannel? = null
    private var offlineImages: OfflineImageChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        editorMedia = EditorMediaChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        offlineCaptions = OfflineCaptionChannel(this, flutterEngine.dartExecutor.binaryMessenger)
        offlineImages = OfflineImageChannel(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        offlineImages?.close()
        offlineImages = null
        offlineCaptions?.close()
        offlineCaptions = null
        editorMedia?.close()
        editorMedia = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
