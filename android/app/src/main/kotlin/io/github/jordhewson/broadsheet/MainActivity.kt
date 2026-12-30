package io.github.jordhewson.broadsheet

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val READER_CHANNEL =
            "io.github.jordhewson.broadsheet/reader_extractor"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        val extractor = HeadlessReaderExtractor(applicationContext)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            READER_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "extractWithWebView" -> {
                    val url = call.argument<String>("url")
                    val script = call.argument<String>("readabilityScript")
                    val timeoutMs =
                        (call.argument<Number>("timeoutMs")?.toLong()) ?: 12000L

                    if (url.isNullOrBlank() || script.isNullOrBlank()) {
                        result.success(null)
                        return@setMethodCallHandler
                    }

                    extractor.extract(
                        url = url,
                        readabilityScript = script,
                        timeoutMs = timeoutMs,
                    ) { output ->
                        result.success(
                            mapOf(
                                "html" to output.html,
                                "finalUrl" to output.finalUrl,
                                "error" to output.error,
                            ),
                        )
                    }
                }

                else -> result.notImplemented()
            }
        }
    }
}
