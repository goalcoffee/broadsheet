package io.github.goalcoffee.broadsheet

import android.annotation.SuppressLint
import android.content.Context
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.webkit.CookieManager
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebStorage
import android.webkit.WebView
import android.webkit.WebViewClient
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.util.Locale
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference

/**
 * Privacy-hardened, on-device headless WebView extractor (Tier 2).
 *
 * Loads a single article URL in an ephemeral off-screen Android System WebView:
 * - Blocks 100% of third-party subresource requests (ads, analytics, social pixels)
 * - Blocks images, fonts, video, audio, and stylesheets to minimize bandwidth
 * - Disables third-party cookies and clears session storage/cache on teardown
 * - Executes Mozilla's locally bundled Readability.js on a cloned DOM
 * - Destroys the WebView immediately after extraction or timeout
 */
class HeadlessReaderExtractor(private val context: Context) {

    data class ExtractionOutput(
        val html: String?,
        val finalUrl: String?,
        val error: String? = null,
    )

    companion object {
        private const val USER_AGENT =
            "Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 " +
                "(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36"

        private val BLOCKED_EXTENSIONS = setOf(
            ".png", ".jpg", ".jpeg", ".gif", ".webp", ".avif", ".svg", ".ico",
            ".bmp", ".mp4", ".webm", ".m3u8", ".mp3", ".wav", ".ogg",
            ".woff", ".woff2", ".ttf", ".otf", ".eot", ".css", ".map",
        )

        private val TWO_PART_SUFFIXES = setOf(
            "co.uk", "org.uk", "ac.uk", "gov.uk",
            "com.au", "net.au", "org.au",
            "co.nz", "co.jp", "ne.jp", "or.jp",
            "com.br", "com.mx", "co.in", "co.za", "com.sg", "com.hk",
        )

        internal fun registrableDomain(host: String?): String {
            if (host.isNullOrBlank()) return ""
            val clean = host.lowercase(Locale.US).trimEnd('.')
            val parts = clean.split('.')
            if (parts.size <= 2) return clean
            val lastTwo = "${parts[parts.size - 2]}.${parts[parts.size - 1]}"
            return if (TWO_PART_SUFFIXES.contains(lastTwo) && parts.size >= 3) {
                "${parts[parts.size - 3]}.$lastTwo"
            } else {
                lastTwo
            }
        }

        internal fun isSameSite(hostA: String?, hostB: String?): Boolean {
            val domainA = registrableDomain(hostA)
            val domainB = registrableDomain(hostB)
            return domainA.isNotEmpty() && domainA == domainB
        }

        private fun emptyBlockedResponse(): WebResourceResponse {
            return WebResourceResponse(
                "text/plain",
                "utf-8",
                ByteArrayInputStream(ByteArray(0)),
            )
        }
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    @SuppressLint("SetJavaScriptEnabled")
    fun extract(
        url: String,
        readabilityScript: String,
        timeoutMs: Long,
        onComplete: (ExtractionOutput) -> Unit,
    ) {
        mainHandler.post {
            val parsedInitial = Uri.parse(url)
            val scheme = parsedInitial.scheme?.lowercase(Locale.US)
            if ((scheme != "http" && scheme != "https") || parsedInitial.host.isNullOrBlank()) {
                onComplete(ExtractionOutput(null, null, "Invalid article URL"))
                return@post
            }

            val completed = AtomicBoolean(false)
            val allowedHost = AtomicReference<String?>(parsedInitial.host)
            var extractionScheduled = false
            var retryAttempted = false

            val webView: WebView = try {
                WebView(context.applicationContext)
            } catch (e: Throwable) {
                onComplete(ExtractionOutput(null, null, "WebView unavailable: ${e.message}"))
                return@post
            }

            var timeoutRunnable: Runnable? = null
            var extractRunnable: Runnable? = null

            fun finish(output: ExtractionOutput) {
                if (!completed.compareAndSet(false, true)) return
                timeoutRunnable?.let { mainHandler.removeCallbacks(it) }
                extractRunnable?.let { mainHandler.removeCallbacks(it) }
                try {
                    webView.stopLoading()
                    webView.webViewClient = WebViewClient()
                    webView.loadUrl("about:blank")
                    webView.clearHistory()
                    webView.clearCache(true)
                    WebStorage.getInstance().deleteAllData()
                    CookieManager.getInstance().removeSessionCookies(null)
                    webView.destroy()
                } catch (_: Throwable) {
                    // Best-effort cleanup.
                }
                onComplete(output)
            }

            fun runReadabilityPass() {
                if (completed.get()) return
                val runnerJs = buildReadabilityInvocation(readabilityScript)
                webView.evaluateJavascript(runnerJs) { rawResult ->
                    if (completed.get()) return@evaluateJavascript
                    val parsed = decodeJsResult(rawResult)
                    val html = parsed?.optString("html", "")?.trim() ?: ""
                    val textLength = parsed?.optInt("textLength", 0) ?: 0
                    val finalUrl = parsed?.optString("finalUrl", url)?.ifBlank { url } ?: url

                    if (html.isNotEmpty() && textLength >= 180) {
                        finish(ExtractionOutput(html = html, finalUrl = finalUrl))
                    } else if (!retryAttempted) {
                        retryAttempted = true
                        val retry = Runnable { runReadabilityPass() }
                        extractRunnable = retry
                        mainHandler.postDelayed(retry, 900L)
                    } else {
                        finish(
                            ExtractionOutput(
                                html = html.ifEmpty { null },
                                finalUrl = finalUrl,
                            ),
                        )
                    }
                }
            }

            // Configure hardened, ephemeral WebView settings.
            val settings = webView.settings
            settings.javaScriptEnabled = true
            settings.domStorageEnabled = true
            settings.loadsImagesAutomatically = false
            settings.blockNetworkImage = true
            settings.cacheMode = WebSettings.LOAD_NO_CACHE
            settings.allowFileAccess = false
            settings.allowContentAccess = false
            settings.javaScriptCanOpenWindowsAutomatically = false
            settings.mediaPlaybackRequiresUserGesture = true
            settings.setGeolocationEnabled(false)
            settings.databaseEnabled = false
            settings.userAgentString = USER_AGENT

            try {
                val cookieManager = CookieManager.getInstance()
                cookieManager.setAcceptCookie(true)
                cookieManager.setAcceptThirdPartyCookies(webView, false)
            } catch (_: Throwable) {
                // Ignore if CookieManager is unavailable on minimal builds.
            }

            // Give responsive JS frameworks a realistic mobile viewport width.
            webView.layout(0, 0, 1080, 1920)

            webView.webViewClient = object : WebViewClient() {
                override fun shouldOverrideUrlLoading(
                    view: WebView?,
                    request: WebResourceRequest?,
                ): Boolean {
                    val target = request?.url ?: return true
                    val targetScheme = target.scheme?.lowercase(Locale.US)
                    if (targetScheme != "http" && targetScheme != "https") {
                        return true
                    }
                    if (request.isForMainFrame) {
                        allowedHost.set(target.host)
                        return false
                    }
                    // Block non-main-frame navigations (ads/iframes).
                    return true
                }

                override fun shouldInterceptRequest(
                    view: WebView?,
                    request: WebResourceRequest?,
                ): WebResourceResponse? {
                    val reqUri = request?.url ?: return emptyBlockedResponse()
                    val reqScheme = reqUri.scheme?.lowercase(Locale.US)
                    if (reqScheme != "http" && reqScheme != "https") {
                        return emptyBlockedResponse()
                    }

                    if (request.isForMainFrame) {
                        allowedHost.set(reqUri.host)
                        return null
                    }

                    // Strict first-party enforcement: block ALL third-party subresources.
                    if (!isSameSite(reqUri.host, allowedHost.get())) {
                        return emptyBlockedResponse()
                    }

                    // Block non-essential heavy asset types even on first-party hosts.
                    val accept = request.requestHeaders?.entries
                        ?.firstOrNull { it.key.equals("Accept", ignoreCase = true) }
                        ?.value
                        ?.lowercase(Locale.US)
                        ?: ""
                    if (accept.startsWith("image/") ||
                        accept.startsWith("video/") ||
                        accept.startsWith("audio/") ||
                        accept.startsWith("font/") ||
                        accept.startsWith("text/css")
                    ) {
                        return emptyBlockedResponse()
                    }

                    val path = (reqUri.path ?: "").lowercase(Locale.US)
                    for (ext in BLOCKED_EXTENSIONS) {
                        if (path.endsWith(ext)) {
                            return emptyBlockedResponse()
                        }
                    }

                    return null
                }

                override fun onPageFinished(view: WebView?, finishedUrl: String?) {
                    if (completed.get()) return
                    if (finishedUrl == null || finishedUrl == "about:blank") return
                    if (!extractionScheduled) {
                        extractionScheduled = true
                        val task = Runnable { runReadabilityPass() }
                        extractRunnable = task
                        mainHandler.postDelayed(task, 650L)
                    }
                }

                override fun onReceivedError(
                    view: WebView?,
                    request: WebResourceRequest?,
                    error: WebResourceError?,
                ) {
                    if (request?.isForMainFrame == true) {
                        finish(
                            ExtractionOutput(
                                html = null,
                                finalUrl = request.url?.toString(),
                                error = error?.description?.toString() ?: "Page failed to load",
                            ),
                        )
                    }
                }
            }

            val timeout = Runnable {
                finish(ExtractionOutput(null, webView.url, "Timed out waiting for page content"))
            }
            timeoutRunnable = timeout
            mainHandler.postDelayed(timeout, timeoutMs.coerceIn(4000L, 20000L))

            webView.loadUrl(url)
        }
    }

    private fun buildReadabilityInvocation(readabilityScript: String): String {
        return """
            (function() {
              try {
                $readabilityScript
                var clone = document.cloneNode(true);
                var article = new Readability(clone).parse();
                if (!article || !article.content) {
                  return JSON.stringify({ html: '', textLength: 0, finalUrl: window.location.href });
                }
                var textLen = article.textContent ? article.textContent.trim().length : 0;
                return JSON.stringify({
                  html: article.content,
                  textLength: textLen,
                  finalUrl: window.location.href
                });
              } catch (e) {
                return JSON.stringify({ html: '', textLength: 0, error: String(e) });
              }
            })();
        """.trimIndent()
    }

    private fun decodeJsResult(rawResult: String?): JSONObject? {
        if (rawResult.isNullOrBlank() || rawResult == "null") return null
        return try {
            // evaluateJavascript returns a JSON-encoded string literal for JS string results.
            val unwrapped = JSONObject("{\"v\":$rawResult}").optString("v", "")
            if (unwrapped.isBlank()) null else JSONObject(unwrapped)
        } catch (_: Throwable) {
            null
        }
    }
}
