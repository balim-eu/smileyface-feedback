package dev.smileyface.feedback

import android.graphics.Bitmap
import android.view.HapticFeedbackConstants
import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.systemBarsPadding
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawWithContent
import androidx.compose.ui.graphics.asAndroidBitmap
import androidx.compose.ui.graphics.layer.drawLayer
import androidx.compose.ui.graphics.rememberGraphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.launch

/** What the feedback says: [English], [German], [Turkish] or the app's own; the fields left out are English. */
@Immutable
public data class SmileyfaceFeedbackTexts(
    /** The title of the page. */
    val title: String = "Feedback",
    /** The button that closes the page without sending. */
    val cancel: String = "Cancel",
    /** The button that sends the feedback. */
    val send: String = "Send",
    /** The send button while it sends. */
    val sending: String = "Sending…",
    /** The hint of the message. */
    val message: String = "What should be different?",
    /** What the screenshot says until the tester draws on it. */
    val hint: String = "Draw on the screenshot",
    /** The button that takes the last line back. */
    val undo: String = "Undo",
    /** The microphone button, for TalkBack. */
    val dictate: String = "Dictate",
    /** The microphone button while it listens, for TalkBack. */
    val stopDictating: String = "Stop dictating",
    /** What the page says while it listens. */
    val listening: String = "Listening…",
    /** What the page says when there is no speech recognition. */
    val speechUnavailable: String = "Speech recognition is not available.",
    /** What the page says when sending failed. */
    val failed: String = "It could not be sent. Try again.",
    /** The title of the intro, which shows as the app opens. */
    val shakeTitle: String = "Shake it",
    /** What the intro says. */
    val shakeBody: String = "Shake your device to share feedback with your team, directly on smileyface.dev.",
    /** The checkbox of the intro that keeps it away from then on. */
    val dontShowAgain: String = "Don't show again",
    /** The button that closes the intro. */
    val gotIt: String = "Got it",
    /** Who sends the feedback without an account signed in. */
    val anonymous: String = "Anonymous",
    /** The button that opens the sign-in, with `enableLogin`, and that signs in with the code. */
    val signIn: String = "Sign in",
    /** The button that signs the account out. */
    val signOut: String = "Sign out",
    /** What the sign-in says first. */
    val signInTitle: String = "Sign in with your smileyface account",
    /** The hint of the email. */
    val email: String = "Email",
    /** The button that emails the code. */
    val sendCode: String = "Send code",
    /** What the sign-in says once the code went out. */
    val codeSent: String = "Enter the code we emailed you.",
    /** The hint of the code. */
    val code: String = "Code",
    /** What the sign-in says when no account of smileyface has the email. */
    val noAccount: String = "There is no smileyface account with this email.",
    /** What the sign-in says when the code is wrong or too old. */
    val wrongCode: String = "The code is wrong or has expired.",
    /** What the sign-in says when the account is none of the project's members, nor on the team. */
    val notMember: String = "This account isn't part of this project. Ask the team to add you.",
    /** What the sign-in says after too many codes or tries for now. */
    val tooMany: String = "Too many tries. Wait a few minutes, then try again.",
    /** What the sign-in says when it failed otherwise. */
    val signInFailed: String = "Signing in failed. Try again.",
) {
    public companion object {
        /** English, the texts of every language but German and Turkish. */
        public val English: SmileyfaceFeedbackTexts = SmileyfaceFeedbackTexts()

        /** German, smileyface's informal du. */
        public val German: SmileyfaceFeedbackTexts = SmileyfaceFeedbackTexts(
            title = "Feedback",
            cancel = "Abbrechen",
            send = "Senden",
            sending = "Wird gesendet…",
            message = "Was soll anders sein?",
            hint = "Zeichne auf den Screenshot",
            undo = "Rückgängig",
            dictate = "Diktieren",
            stopDictating = "Diktat beenden",
            listening = "Hört zu…",
            speechUnavailable = "Spracherkennung ist nicht verfügbar.",
            failed = "Es konnte nicht gesendet werden. Versuch es noch mal.",
            shakeTitle = "Einfach schütteln",
            shakeBody = "Schüttel dein Gerät und teile Feedback mit deinem Team, direkt auf smileyface.dev.",
            dontShowAgain = "Nicht mehr anzeigen",
            gotIt = "Verstanden",
            anonymous = "Anonym",
            signIn = "Anmelden",
            signOut = "Abmelden",
            signInTitle = "Mit deinem smileyface-Konto anmelden",
            email = "E-Mail",
            sendCode = "Code senden",
            codeSent = "Gib den Code ein, den wir dir gemailt haben.",
            code = "Code",
            noAccount = "Zu dieser E-Mail gibt es kein smileyface-Konto.",
            wrongCode = "Der Code ist falsch oder abgelaufen.",
            notMember = "Dieses Konto gehört nicht zu diesem Projekt. Bitte das Team, dich hinzuzufügen.",
            tooMany = "Zu viele Versuche. Warte ein paar Minuten und versuch es dann noch einmal.",
            signInFailed = "Die Anmeldung hat nicht geklappt. Versuch es noch einmal.",
        )

        /** Turkish, smileyface's informal sen. */
        public val Turkish: SmileyfaceFeedbackTexts = SmileyfaceFeedbackTexts(
            title = "Geri bildirim",
            cancel = "İptal",
            send = "Gönder",
            sending = "Gönderiliyor…",
            message = "Ne farklı olmalı?",
            hint = "Ekran görüntüsünün üzerine çiz",
            undo = "Geri al",
            dictate = "Dikte et",
            stopDictating = "Dikteyi durdur",
            listening = "Dinleniyor…",
            speechUnavailable = "Konuşma tanıma kullanılamıyor.",
            failed = "Gönderilemedi. Tekrar dene.",
            shakeTitle = "Salla",
            shakeBody = "Cihazını salla, geri bildirimini doğrudan smileyface.dev'de ekibinle paylaş.",
            dontShowAgain = "Bir daha gösterme",
            gotIt = "Anladım",
            anonymous = "Anonim",
            signIn = "Giriş yap",
            signOut = "Çıkış yap",
            signInTitle = "smileyface hesabınla giriş yap",
            email = "E-posta",
            sendCode = "Kod gönder",
            codeSent = "Sana e-postayla gönderdiğimiz kodu gir.",
            code = "Kod",
            noAccount = "Bu e-postayla bir smileyface hesabı yok.",
            wrongCode = "Kod yanlış ya da süresi dolmuş.",
            notMember = "Bu hesap bu projeye dahil değil. Ekibe seni eklemesini söyle.",
            tooMany = "Çok fazla deneme. Birkaç dakika bekle, sonra tekrar dene.",
            signInFailed = "Giriş yapılamadı. Tekrar dene.",
        )

        /** The texts built in for [language], e.g. `de-AT` or `tr`: by its first subtag, English for any other. */
        public fun forLanguage(language: String): SmileyfaceFeedbackTexts =
            when (language.split('-', '_').first().lowercase()) {
                "de" -> German
                "tr" -> Turkish
                else -> English
            }
    }
}

/**
 * Lets testers send feedback on what [content] shows, from any screen.
 *
 * A shake of the device takes a screenshot of [content], which shrinks into the feedback page over it. The tester
 * draws on it, writes or dictates what should be different and sends both to [url] as multipart/form-data. Cancel
 * and back zoom the screenshot back out. As the app opens, an intro in the middle of the screen says to shake it. Put
 * it around the app's content, e.g. in setContent.
 *
 * @param url Where the feedback is posted. Without one, empty, the feedback is there all the same, and sending it fails.
 * @param stage The stage of the app, e.g. staging.
 * @param route Where in the app the tester is, if the app tells.
 * @param user The signed-in user, if any.
 * @param texts What the feedback says: the texts built in for the app's language, English, German or Turkish, unless
 *   given.
 * @param shakes What opens the feedback besides shaking the device.
 * @param intro Whether the intro shows as the app opens, once each time it starts, until the tester ticks "Don't show
 *   again".
 * @param enableLogin Whether testers sign in with their account of smileyface, by a code that the smileyface api of
 *   [url]'s origin emails: the page shows who sends the feedback, Sign in and Sign out, and the feedback goes with the
 *   account's access token. Without, it shows Anonymous.
 */
@Composable
public fun SmileyfaceFeedback(
    url: String,
    modifier: Modifier = Modifier,
    stage: String = "staging",
    route: () -> String? = { null },
    user: () -> SmileyfaceFeedbackUser? = { null },
    texts: SmileyfaceFeedbackTexts? = null,
    shakes: Flow<Unit>? = null,
    intro: Boolean = true,
    enableLogin: Boolean = false,
    content: @Composable () -> Unit,
) {
    val context = LocalContext.current
    val view = LocalView.current
    val scope = rememberCoroutineScope()
    val layer = rememberGraphicsLayer()
    var session by remember { mutableStateOf<FeedbackSession?>(null) }
    val currentRoute by rememberUpdatedState(route)
    val currentUser by rememberUpdatedState(user)
    val currentStage by rememberUpdatedState(stage)
    val sender = remember(url) { FeedbackSender(url) }
    val store = remember { FeedbackStore(context) }
    val accounts = remember(url) { FeedbackAccounts(url, store) }
    val currentEnableLogin by rememberUpdatedState(enableLogin)
    var showsIntro by remember { mutableStateOf(false) }
    var dontShowAgain by remember { mutableStateOf(false) }
    // The app's texts, else the ones of the language of its configuration, which follows its own language too.
    val language = LocalConfiguration.current.locales[0].language
    val shown = texts ?: SmileyfaceFeedbackTexts.forLanguage(language)

    LaunchedEffect(Unit) {
        if (intro && store.introDue) {
            store.markIntroShown()
            showsIntro = true
        }
    }

    /** Takes the intro away, for good when "Don't show again" is ticked. */
    val closeIntro: () -> Unit = {
        if (showsIntro) {
            if (dontShowAgain) store.hideIntro()
            showsIntro = false
        }
    }

    val open: () -> Unit = {
        closeIntro()
        if (session == null) {
            scope.launch {
                if (session != null || layer.size.width == 0) return@launch
                val screenshot = layer.toImageBitmap().asAndroidBitmap().copy(Bitmap.Config.ARGB_8888, false)
                val route = currentRoute().orEmpty()
                val user = currentUser()
                val stage = currentStage
                view.performHapticFeedback(HapticFeedbackConstants.LONG_PRESS)
                val login = currentEnableLogin
                session = FeedbackSession(screenshot, Dictation(context)) { message, png ->
                    // The account signed in sends it, else the app's user.
                    val account = if (login) accounts.current() else null
                    val from = account?.let { SmileyfaceFeedbackUser(it.account.id, it.account.email) } ?: user
                    sender.send(FeedbackReport.now(context, message, stage, route, from), png, account?.token)
                }
            }
        }
    }

    ShakeEffect(onShake = open)
    if (shakes != null) {
        LaunchedEffect(shakes) { shakes.collect { open() } }
    }

    Box(modifier) {
        Box(
            Modifier.drawWithContent {
                layer.record { this@drawWithContent.drawContent() }
                drawLayer(layer)
            },
        ) {
            content()
        }
        // The intro as the app opens, in the middle of the screen over the dimmed app; a tap beside it and back take it
        // away, like Got it.
        BackHandler(enabled = showsIntro, onBack = closeIntro)
        AnimatedVisibility(visible = showsIntro, enter = fadeIn(), exit = fadeOut()) {
            Box(
                Modifier
                    .fillMaxSize()
                    .background(Palette.current().barrier)
                    .pointerInput(Unit) { detectTapGestures { closeIntro() } }
                    .systemBarsPadding()
                    .padding(16.dp),
                contentAlignment = Alignment.Center,
            ) {
                ShakeIntro(
                    texts = shown,
                    dontShowAgain = dontShowAgain,
                    onDontShowAgain = { dontShowAgain = it },
                    onGotIt = closeIntro,
                    // Taps on the intro stay on it.
                    modifier = Modifier.pointerInput(Unit) { detectTapGestures { } },
                )
            }
        }
        session?.let { current ->
            FeedbackPage(
                current,
                shown,
                account = { AccountPanel(accounts, enableLogin, shown) },
                onClose = { session = null },
            )
        }
    }
}
