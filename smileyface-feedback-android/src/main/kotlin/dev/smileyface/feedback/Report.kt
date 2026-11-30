package dev.smileyface.feedback

import android.content.Context
import android.os.Build
import androidx.core.content.pm.PackageInfoCompat
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.time.Instant
import java.time.ZoneOffset
import java.time.format.DateTimeFormatter
import java.util.UUID
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

/** The signed-in user the feedback names. */
public data class SmileyfaceFeedbackUser(val id: String? = null, val email: String? = null)

/** What a feedback says about the app besides the message and the screenshot. */
internal data class FeedbackReport(
    val message: String,
    val appVersion: String,
    val buildNumber: String,
    val stage: String,
    val osVersion: String,
    val locale: String,
    val route: String,
    val user: SmileyfaceFeedbackUser?,
    val sentAt: Instant,
    val platform: String = "android",
) {
    /** The fields of the form, in the order they are sent; the user's only with one. */
    val fields: List<Pair<String, String>>
        get() = buildList {
            add("message" to message)
            add("appVersion" to appVersion)
            add("buildNumber" to buildNumber)
            add("stage" to stage)
            add("platform" to platform)
            add("osVersion" to osVersion)
            add("locale" to locale)
            add("route" to route)
            user?.id?.let { add("userId" to it) }
            user?.email?.let { add("email" to it) }
            add("sentAt" to TIME.format(sentAt))
        }

    companion object {
        private val TIME = DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'").withZone(ZoneOffset.UTC)

        /** The report of the app of [context], its version and its language, as it is now. */
        fun now(context: Context, message: String, stage: String, route: String, user: SmileyfaceFeedbackUser?) =
            context.packageManager.getPackageInfo(context.packageName, 0).let { info ->
                FeedbackReport(
                    message = message,
                    appVersion = info.versionName.orEmpty(),
                    buildNumber = PackageInfoCompat.getLongVersionCode(info).toString(),
                    stage = stage,
                    osVersion = Build.VERSION.RELEASE.orEmpty(),
                    locale = context.resources.configuration.locales[0].language,
                    route = route,
                    user = user,
                    sentAt = Instant.now(),
                )
            }
    }
}

/** Posts feedback to [url] as multipart/form-data: the fields of the report and the screenshot as screenshot.png. */
internal class FeedbackSender(private val url: String) {
    /**
     * Whether the URL took it: any 2xx; anything else, a redirect too, is not. With the feedback [token] of the account
     * signed in as its bearer.
     */
    suspend fun send(report: FeedbackReport, screenshot: ByteArray, token: String? = null): Boolean =
        withContext(Dispatchers.IO) {
            val boundary = "smileyface-feedback-${UUID.randomUUID()}"
            val body = body(report.fields, screenshot, boundary)
            try {
                val connection = URL(url).openConnection() as HttpURLConnection
                try {
                    connection.requestMethod = "POST"
                    connection.instanceFollowRedirects = false
                    connection.connectTimeout = 30_000
                    connection.readTimeout = 60_000
                    connection.doOutput = true
                    connection.setFixedLengthStreamingMode(body.size)
                    connection.setRequestProperty("Content-Type", "multipart/form-data; boundary=$boundary")
                    token?.let { connection.setRequestProperty("Authorization", "Bearer $it") }
                    connection.outputStream.use { it.write(body) }
                    connection.responseCode in 200..299
                } finally {
                    connection.disconnect()
                }
            } catch (_: IOException) {
                false
            }
        }

    companion object {
        fun body(fields: List<Pair<String, String>>, screenshot: ByteArray, boundary: String): ByteArray {
            val body = ByteArrayOutputStream()
            fun line(text: String = "") = body.write("$text\r\n".toByteArray())
            for ((name, value) in fields) {
                line("--$boundary")
                line("Content-Disposition: form-data; name=\"$name\"")
                line()
                line(value)
            }
            line("--$boundary")
            line("Content-Disposition: form-data; name=\"screenshot\"; filename=\"screenshot.png\"")
            line("Content-Type: image/png")
            line()
            body.write(screenshot)
            line()
            line("--$boundary--")
            return body.toByteArray()
        }
    }
}
