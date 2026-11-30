package dev.smileyface.feedback

import android.graphics.BitmapFactory
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.interaction.collectIsFocusedAsState
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.produceState
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URI
import java.net.URL
import java.time.Instant
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import org.json.JSONException
import org.json.JSONObject

/** An account of smileyface, signed in to the feedback with `enableLogin`. */
@Immutable
public data class SmileyfaceAccount(
    val id: String,
    val email: String,
    /** The name of its profile, empty when it has none. */
    val name: String = "",
    /** Its picture of Google or Apple, when it signed up with one. */
    val avatarUrl: String? = null,
) {
    /** The name it shows: its name, else its email. */
    val shownName: String get() = name.trim().ifEmpty { email }
}

/**
 * A signed-in account: its feedback token until [expiresAt], which names it in the feedback of this project alone, no
 * session of smileyface. Opaque, it is only sent, never read.
 */
internal data class AccountSession(val token: String, val expiresAt: Instant, val account: SmileyfaceAccount) {
    fun toJson(): String = JSONObject()
        .put("token", token)
        .put("expiresAt", expiresAt.toString())
        .put(
            "account",
            JSONObject()
                .put("id", account.id)
                .put("email", account.email)
                .put("name", account.name)
                .put("avatarUrl", account.avatarUrl ?: JSONObject.NULL),
        )
        .toString()

    companion object {
        /**
         * The token of the JSON of the smileyface api, or kept on the device; null for anything else, a session of
         * smileyface too.
         */
        fun fromJson(json: String?): AccountSession? = try {
            val value = JSONObject(json ?: return null)
            val account = value.getJSONObject("account")
            val avatarUrl = account.optString("avatarUrl").takeIf { it.startsWith("https://") }
            AccountSession(
                token = value.getString("token"),
                expiresAt = Instant.parse(value.getString("expiresAt")),
                account = SmileyfaceAccount(
                    id = account.getString("id"),
                    email = account.getString("email"),
                    name = account.optString("name"),
                    avatarUrl = avatarUrl,
                ),
            )
        } catch (_: JSONException) {
            null
        } catch (_: java.time.format.DateTimeParseException) {
            null
        }
    }
}

/**
 * Why signing in did not go on: no account has the email, the code is wrong or old, the account is none of the
 * project's, too many tries for now, or anything else.
 */
internal enum class SignInError { NoAccount, WrongCode, NotMember, TooMany, Failed }

/**
 * Signing in to the feedback with an account of smileyface, at the feedback [url] itself, /code and /session after
 * its path, its query kept: a feedback token of this project for 30 days, kept in [store]. It is no session of
 * smileyface; nothing renews it, the tester signs in again once it ended.
 */
internal class FeedbackAccounts(private val url: String, private val store: FeedbackStore) {
    /** The session kept, as it was kept. */
    val session: AccountSession? get() = store.account

    /** Emails [email] the code of six digits to sign in with; null once it went out, else why not. */
    suspend fun sendCode(email: String): SignInError? {
        val (status, _) = post(at("code"), JSONObject().put("email", email)) ?: return SignInError.Failed
        return when (status) {
            in 200..299 -> null
            404 -> SignInError.NoAccount
            429 -> SignInError.TooMany
            else -> SignInError.Failed
        }
    }

    /** Signs [email] in with [code], which it was emailed, and keeps the token: the session, else why not. */
    suspend fun signIn(email: String, code: String): Result<AccountSession> {
        val answer = post(at("session"), JSONObject().put("email", email).put("code", code))
        val (status, body) = answer ?: return Result.failure(SignInFailure(SignInError.Failed))
        val error = when (status) {
            400, 401 -> SignInError.WrongCode
            403 -> if (errorOf(body) == "not_member") SignInError.NotMember else SignInError.Failed
            429 -> SignInError.TooMany
            else -> null
        }
        if (error != null) return Result.failure(SignInFailure(error))
        val session = (if (status in 200..299) AccountSession.fromJson(body) else null)
            ?: return Result.failure(SignInFailure(SignInError.Failed))
        store.account = session
        return Result.success(session)
    }

    /** The session kept while its token lasts: null without one, or once it ended, which signs it out. */
    fun current(now: Instant = Instant.now()): AccountSession? {
        val session = store.account ?: return null
        if (session.expiresAt.isAfter(now)) return session
        signOut()
        return null
    }

    /** Forgets the session. */
    fun signOut() {
        store.account = null
    }

    /** The feedback URL with [step] after its path, its query kept; null without one. */
    fun at(step: String): String? = try {
        val uri = URI(url)
        if (uri.scheme == null || uri.host == null) {
            null
        } else {
            URI(uri.scheme, uri.rawAuthority, "${uri.path.trimEnd('/')}/$step", null, null).toString() +
                (uri.rawQuery?.let { "?$it" } ?: "")
        }
    } catch (_: java.net.URISyntaxException) {
        null
    }

    private fun errorOf(body: String): String? = try {
        JSONObject(body).optString("error").ifEmpty { null }
    } catch (_: org.json.JSONException) {
        null
    }

    private suspend fun post(to: String?, body: JSONObject): Pair<Int, String>? = withContext(Dispatchers.IO) {
        to ?: return@withContext null
        try {
            val connection = URL(to).openConnection() as HttpURLConnection
            try {
                val bytes = body.toString().toByteArray()
                connection.requestMethod = "POST"
                connection.instanceFollowRedirects = false
                connection.connectTimeout = 30_000
                connection.readTimeout = 30_000
                connection.doOutput = true
                connection.setFixedLengthStreamingMode(bytes.size)
                connection.setRequestProperty("Content-Type", "application/json")
                connection.outputStream.use { it.write(bytes) }
                val status = connection.responseCode
                val stream = if (status in 200..299) connection.inputStream else connection.errorStream
                status to (stream?.use { it.readBytes().toString(Charsets.UTF_8) } ?: "")
            } finally {
                connection.disconnect()
            }
        } catch (_: IOException) {
            null
        }
    }
}

/** Why signing in failed, as a [Result]'s failure. */
internal class SignInFailure(val error: SignInError) : Exception(error.name)

/**
 * Who sends the feedback, above the message: the account signed in, with its picture and name, else Anonymous. With
 * [enabled], `enableLogin`, Sign in opens the sign-in in its place, the email, then the code that was emailed, and Sign
 * out forgets the account; without, it stays Anonymous.
 */
@Composable
internal fun AccountPanel(accounts: FeedbackAccounts, enabled: Boolean, texts: SmileyfaceFeedbackTexts) {
    val palette = Palette.current()
    val scope = rememberCoroutineScope()
    var session by remember { mutableStateOf(if (enabled) accounts.current() else null) }
    var step by rememberSaveable { mutableStateOf(Step.Idle) }
    var input by rememberSaveable { mutableStateOf("") }
    var email by rememberSaveable { mutableStateOf("") }
    var busy by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf<SignInError?>(null) }

    if (step == Step.Idle) {
        val account = session?.account
        Row(
            Modifier.fillMaxWidth().height(36.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            AccountAvatar(account)
            BasicText(
                account?.shownName ?: texts.anonymous,
                modifier = Modifier.weight(1f),
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
                style = TextStyle(
                    fontFamily = Fonts.text,
                    fontWeight = FontWeight.SemiBold,
                    fontSize = 15.sp,
                    color = palette.text,
                ),
            )
            if (enabled) {
                TextButton(
                    if (account == null) texts.signIn else texts.signOut,
                    enabled = true,
                    onClick = {
                        if (account == null) {
                            step = Step.Email
                            input = email
                            error = null
                        } else {
                            accounts.signOut()
                            session = null
                        }
                    },
                )
            }
        }
        return
    }

    val emailStep = step == Step.Email
    val value = input.trim()
    val valid = if (emailStep) EMAIL.matches(value) else CODE.matches(value)
    val submit: () -> Unit = submit@{
        if (busy || !valid) return@submit
        busy = true
        error = null
        scope.launch {
            if (emailStep) {
                email = value
                error = accounts.sendCode(value)
                if (error == null) {
                    step = Step.Code
                    input = ""
                }
            } else {
                accounts.signIn(email, value)
                    .onSuccess {
                        session = it
                        step = Step.Idle
                    }
                    .onFailure { error = (it as? SignInFailure)?.error ?: SignInError.Failed }
            }
            busy = false
        }
    }
    val focus = remember { FocusRequester() }
    LaunchedEffect(step) { runCatching { focus.requestFocus() } }
    val interaction = remember { MutableInteractionSource() }
    val focused by interaction.collectIsFocusedAsState()
    val style = TextStyle(fontFamily = Fonts.text, fontSize = 16.sp, color = palette.text)
    val placeholder = if (emailStep) texts.email else texts.code

    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        BasicText(
            if (emailStep) texts.signInTitle else texts.codeSent,
            style = TextStyle(
                fontFamily = Fonts.text,
                fontWeight = FontWeight.SemiBold,
                fontSize = 14.sp,
                color = palette.text,
            ),
        )
        BasicTextField(
            value = input,
            onValueChange = { input = if (emailStep) it else it.filter(Char::isDigit).take(6) },
            modifier = Modifier
                .fillMaxWidth()
                .focusRequester(focus)
                .semantics { contentDescription = placeholder },
            enabled = !busy,
            textStyle = style,
            singleLine = true,
            keyboardOptions = KeyboardOptions(
                keyboardType = if (emailStep) KeyboardType.Email else KeyboardType.NumberPassword,
                imeAction = ImeAction.Go,
            ),
            keyboardActions = KeyboardActions(onGo = { submit() }),
            interactionSource = interaction,
            cursorBrush = SolidColor(palette.text),
            decorationBox = { field ->
                Box(
                    Modifier
                        .background(palette.background, RoundedCornerShape(12.dp))
                        .border(
                            if (focused) 1.5.dp else 1.dp,
                            if (focused) palette.text else palette.line,
                            RoundedCornerShape(12.dp),
                        )
                        .padding(horizontal = 14.dp, vertical = 10.dp),
                ) {
                    if (input.isEmpty()) BasicText(placeholder, style = style.copy(color = palette.muted))
                    field()
                }
            },
        )
        error?.let {
            BasicText(
                when (it) {
                    SignInError.NoAccount -> texts.noAccount
                    SignInError.WrongCode -> texts.wrongCode
                    SignInError.NotMember -> texts.notMember
                    SignInError.TooMany -> texts.tooMany
                    SignInError.Failed -> texts.signInFailed
                },
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                style = TextStyle(
                    fontFamily = Fonts.text,
                    fontWeight = FontWeight.Medium,
                    fontSize = 13.sp,
                    color = palette.error,
                ),
            )
        }
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
            Spacer(Modifier.weight(1f))
            TextButton(
                texts.cancel,
                enabled = !busy,
                onClick = {
                    step = Step.Idle
                    error = null
                },
            )
            BasicText(
                if (emailStep) texts.sendCode else texts.signIn,
                modifier = Modifier
                    .padding(start = 4.dp)
                    .clip(CircleShape)
                    .background(palette.text.copy(alpha = if (!busy && valid) 1f else 0.45f), CircleShape)
                    .clickable(enabled = !busy && valid, role = androidx.compose.ui.semantics.Role.Button) { submit() }
                    .padding(horizontal = 16.dp, vertical = 8.dp),
                style = TextStyle(
                    fontFamily = Fonts.text,
                    fontWeight = FontWeight.SemiBold,
                    fontSize = 14.sp,
                    color = palette.background,
                ),
            )
        }
    }
}

private enum class Step { Idle, Email, Code }

private val EMAIL = Regex("[^@\\s]+@[^@\\s]+\\.[^@\\s]+")
private val CODE = Regex("\\d{6}")

/** The picture of [account], else its initials on yellow; a person for Anonymous. */
@Composable
internal fun AccountAvatar(account: SmileyfaceAccount?) {
    val palette = Palette.current()
    val picture by produceState<androidx.compose.ui.graphics.ImageBitmap?>(null, account?.avatarUrl) {
        val url = account?.avatarUrl ?: return@produceState
        value = withContext(Dispatchers.IO) {
            try {
                URL(url).openStream().use { BitmapFactory.decodeStream(it) }?.asImageBitmap()
            } catch (_: IOException) {
                null
            }
        }
    }
    Box(
        Modifier
            .size(28.dp)
            .clip(CircleShape)
            .background(if (account == null) palette.line else palette.accent)
            .clearAndSetSemantics { },
        contentAlignment = Alignment.Center,
    ) {
        if (account == null) {
            androidx.compose.foundation.Canvas(Modifier.size(18.dp)) {
                val s = size.width / 20
                val stroke = Stroke(width = 1.6f * s, cap = StrokeCap.Round)
                drawCircle(palette.muted, radius = 3.5f * s, center = Offset(10 * s, 7 * s), style = stroke)
                drawPath(
                    Path().apply {
                        moveTo(3.5f * s, 17.5f * s)
                        cubicTo(4.3f * s, 14.5f * s, 6.9f * s, 12.7f * s, 10 * s, 12.7f * s)
                        cubicTo(13.1f * s, 12.7f * s, 15.7f * s, 14.5f * s, 16.5f * s, 17.5f * s)
                    },
                    palette.muted,
                    style = stroke,
                )
            }
        } else {
            BasicText(
                initialsOf(account.shownName),
                style = TextStyle(
                    fontFamily = Fonts.text,
                    fontWeight = FontWeight.Bold,
                    fontSize = 12.sp,
                    color = palette.onAccent,
                ),
            )
            picture?.let {
                Image(it, contentDescription = null, Modifier.size(28.dp), contentScale = ContentScale.Crop)
            }
        }
    }
}

/** Up to two letters of [name], for an account without a picture. */
internal fun initialsOf(name: String): String = name
    .split(Regex("[\\s@._-]+"))
    .filter { it.isNotEmpty() }
    .take(2)
    .joinToString("") { it.first().uppercase() }
    .ifEmpty { "?" }
