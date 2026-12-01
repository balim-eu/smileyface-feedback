//! The feedback of testers for Dioxus apps, on the web, the desktop, iOS and Android: the script of
//! smileyface-feedback-web in the app's page. A smiley is always over the app, which the tester drags anywhere in the
//! window, and a click on it takes a screenshot of the window into a dialog in its middle. The tester draws on the
//! screenshot, writes or dictates what should be different and sends both to the URL.
//!
//! ```rust,no_run
//! use dioxus::prelude::*;
//! use smileyface_feedback_dioxus::SmileyfaceFeedback;
//!
//! #[component]
//! fn Shell() -> Element {
//!     rsx! {
//!         SmileyfaceFeedback { url: "https://feedback.example.com/shop?token=secret", stage: "staging" }
//!     }
//! }
//! ```

use dioxus::prelude::*;
use serde::Serialize;

/// The script of smileyface-feedback-web, which defines `SmileyfaceFeedback` with its `attachFeedback`.
const SCRIPT: &str = include_str!("../../smileyface-feedback-web/dist/smileyface-feedback.iife.js");

/// Where the page keeps the script's functions and the feedback attached to it.
const GLOBAL: &str = "window.__smileyfaceFeedback";

/// The signed-in user the feedback names.
#[derive(Clone, Debug, Default, PartialEq, Eq, Serialize)]
pub struct SmileyfaceFeedbackUser {
    /// The user's ID, left out when none.
    pub id: Option<String>,
    /// The user's email address, left out when none.
    pub email: Option<String>,
}

/// What the feedback says: [`SmileyfaceFeedbackTexts::english`], `german`, `turkish` or one of the app's own.
#[derive(Clone, Debug, PartialEq, Eq, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct SmileyfaceFeedbackTexts {
    /// The title of the dialog, and of the smiley while the pointer is on it.
    pub title: String,
    /// The button that closes the dialog without sending.
    pub cancel: String,
    /// The button that sends the feedback.
    pub send: String,
    /// The send button while it sends.
    pub sending: String,
    /// The placeholder of the message field.
    pub message: String,
    /// What the screenshot says until the tester draws on it.
    pub hint: String,
    /// The button that takes the last line back.
    pub undo: String,
    /// The microphone button, for screen readers.
    pub dictate: String,
    /// The microphone button while it listens, for screen readers.
    pub stop_dictating: String,
    /// What the dialog says while it listens.
    pub listening: String,
    /// What the dialog says when the webview has no speech recognition, or does not allow it.
    pub speech_unavailable: String,
    /// What the dialog says when sending failed.
    pub failed: String,
    /// The smiley, for screen readers.
    pub open: String,
    /// The close button of the dialog, for screen readers.
    pub close: String,
    /// The badge at the bottom right of the smiley that puts it back into its corner.
    pub reset: String,
    /// The title of the intro, which shows as the app opens.
    pub smiley_title: String,
    /// What the intro says.
    pub smiley_body: String,
    /// The checkbox of the intro that keeps it away from then on.
    pub dont_show_again: String,
    /// The button that closes the intro.
    pub got_it: String,
    /// Who sends the feedback without an account signed in.
    pub anonymous: String,
    /// The button that opens the sign-in, with `enable_login`, and that signs in with the code.
    pub sign_in: String,
    /// The button that signs the account out.
    pub sign_out: String,
    /// What the sign-in says first.
    pub sign_in_title: String,
    /// The placeholder of the email.
    pub email: String,
    /// The button that emails the code.
    pub send_code: String,
    /// What the sign-in says once the code went out.
    pub code_sent: String,
    /// The placeholder of the code.
    pub code: String,
    /// What the sign-in says when no account of smileyface has the email.
    pub no_account: String,
    /// What the sign-in says when the code is wrong or too old.
    pub wrong_code: String,
    /// What the sign-in says when the account is none of the project's members, nor on the team.
    pub not_member: String,
    /// What the sign-in says after too many codes or tries for now.
    pub too_many: String,
    /// What the sign-in says when it failed otherwise.
    pub sign_in_failed: String,
}

impl Default for SmileyfaceFeedbackTexts {
    /// English.
    fn default() -> Self {
        Self::english()
    }
}

impl SmileyfaceFeedbackTexts {
    /// English, the texts of every language but German and Turkish.
    #[must_use]
    pub fn english() -> Self {
        Self {
            title: "Feedback".into(),
            cancel: "Cancel".into(),
            send: "Send".into(),
            sending: "Sending…".into(),
            message: "What should be different?".into(),
            hint: "Draw on the screenshot".into(),
            undo: "Undo".into(),
            dictate: "Dictate".into(),
            stop_dictating: "Stop dictating".into(),
            listening: "Listening…".into(),
            speech_unavailable: "Speech recognition is not available.".into(),
            failed: "It could not be sent. Try again.".into(),
            open: "Send feedback".into(),
            close: "Close".into(),
            reset: "Back to the corner".into(),
            smiley_title: "Feedback, one click away".into(),
            smiley_body:
                "Click the smiley to share feedback with your team, directly on smileyface.dev."
                    .into(),
            dont_show_again: "Don't show again".into(),
            got_it: "Got it".into(),
            anonymous: "Anonymous".into(),
            sign_in: "Sign in".into(),
            sign_out: "Sign out".into(),
            sign_in_title: "Sign in with your smileyface account".into(),
            email: "Email".into(),
            send_code: "Send code".into(),
            code_sent: "Enter the code we emailed you.".into(),
            code: "Code".into(),
            no_account: "There is no smileyface account with this email.".into(),
            wrong_code: "The code is wrong or has expired.".into(),
            not_member: "This account isn't part of this project. Ask the team to add you.".into(),
            too_many: "Too many tries. Wait a few minutes, then try again.".into(),
            sign_in_failed: "Signing in failed. Try again.".into(),
        }
    }

    /// German, smileyface's informal du.
    #[must_use]
    pub fn german() -> Self {
        Self {
            title: "Feedback".into(),
            cancel: "Abbrechen".into(),
            send: "Senden".into(),
            sending: "Wird gesendet…".into(),
            message: "Was soll anders sein?".into(),
            hint: "Zeichne auf den Screenshot".into(),
            undo: "Rückgängig".into(),
            dictate: "Diktieren".into(),
            stop_dictating: "Diktat beenden".into(),
            listening: "Hört zu…".into(),
            speech_unavailable: "Spracherkennung ist nicht verfügbar.".into(),
            failed: "Es konnte nicht gesendet werden. Versuch es noch mal.".into(),
            open: "Feedback senden".into(),
            close: "Schließen".into(),
            reset: "Zurück in die Ecke".into(),
            smiley_title: "Feedback mit einem Klick".into(),
            smiley_body: "Klick auf den Smiley und teile Feedback mit deinem Team, direkt auf smileyface.dev.".into(),
            dont_show_again: "Nicht mehr anzeigen".into(),
            got_it: "Verstanden".into(),
            anonymous: "Anonym".into(),
            sign_in: "Anmelden".into(),
            sign_out: "Abmelden".into(),
            sign_in_title: "Mit deinem smileyface-Konto anmelden".into(),
            email: "E-Mail".into(),
            send_code: "Code senden".into(),
            code_sent: "Gib den Code ein, den wir dir gemailt haben.".into(),
            code: "Code".into(),
            no_account: "Zu dieser E-Mail gibt es kein smileyface-Konto.".into(),
            wrong_code: "Der Code ist falsch oder abgelaufen.".into(),
            not_member: "Dieses Konto gehört nicht zu diesem Projekt. Bitte das Team, dich hinzuzufügen.".into(),
            too_many: "Zu viele Versuche. Warte ein paar Minuten und versuch es dann noch einmal.".into(),
            sign_in_failed: "Die Anmeldung hat nicht geklappt. Versuch es noch einmal.".into(),
        }
    }

    /// Turkish, smileyface's informal sen.
    #[must_use]
    pub fn turkish() -> Self {
        Self {
            title: "Geri bildirim".into(),
            cancel: "İptal".into(),
            send: "Gönder".into(),
            sending: "Gönderiliyor…".into(),
            message: "Ne farklı olmalı?".into(),
            hint: "Ekran görüntüsünün üzerine çiz".into(),
            undo: "Geri al".into(),
            dictate: "Dikte et".into(),
            stop_dictating: "Dikteyi durdur".into(),
            listening: "Dinleniyor…".into(),
            speech_unavailable: "Konuşma tanıma kullanılamıyor.".into(),
            failed: "Gönderilemedi. Tekrar dene.".into(),
            open: "Geri bildirim gönder".into(),
            close: "Kapat".into(),
            reset: "Köşeye geri".into(),
            smiley_title: "Tek tıkla geri bildirim".into(),
            smiley_body:
                "Gülen yüze tıkla, geri bildirimini doğrudan smileyface.dev'de ekibinle paylaş."
                    .into(),
            dont_show_again: "Bir daha gösterme".into(),
            got_it: "Anladım".into(),
            anonymous: "Anonim".into(),
            sign_in: "Giriş yap".into(),
            sign_out: "Çıkış yap".into(),
            sign_in_title: "smileyface hesabınla giriş yap".into(),
            email: "E-posta".into(),
            send_code: "Kod gönder".into(),
            code_sent: "Sana e-postayla gönderdiğimiz kodu gir.".into(),
            code: "Kod".into(),
            no_account: "Bu e-postayla bir smileyface hesabı yok.".into(),
            wrong_code: "Kod yanlış ya da süresi dolmuş.".into(),
            not_member: "Bu hesap bu projeye dahil değil. Ekibe seni eklemesini söyle.".into(),
            too_many: "Çok fazla deneme. Birkaç dakika bekle, sonra tekrar dene.".into(),
            sign_in_failed: "Giriş yapılamadı. Tekrar dene.".into(),
        }
    }

    /// The texts built in for a language, e.g. `de-AT` or `tr`: by its first subtag, English for any other.
    #[must_use]
    pub fn for_language(language: &str) -> Self {
        let primary = language.split(['-', '_']).next().unwrap_or_default();
        match primary.to_ascii_lowercase().as_str() {
            "de" => Self::german(),
            "tr" => Self::turkish(),
            _ => Self::english(),
        }
    }
}

/// The options of smileyface-feedback-web's attachFeedback.
#[derive(Serialize)]
#[serde(rename_all = "camelCase")]
struct Options<'a> {
    url: &'a str,
    stage: &'a str,
    app_version: &'a str,
    build_number: &'a str,
    route: Option<&'a str>,
    user: Option<&'a SmileyfaceFeedbackUser>,
    locale: Option<&'a str>,
    platform: &'static str,
    #[serde(skip_serializing_if = "Option::is_none")]
    texts: Option<&'a SmileyfaceFeedbackTexts>,
    intro: bool,
    enable_login: bool,
}

/// The platform the app was built for, as every package of smileyface-feedback names it: web, macos, windows, linux,
/// ios or android.
const PLATFORM: &str = if cfg!(target_arch = "wasm32") {
    "web"
} else {
    std::env::consts::OS
};

/// Lets testers send feedback on what the app shows, from wherever it is in the app: a smiley over the app, which
/// the tester drags anywhere in the window and clicks to send a screenshot, drawn on, with a message, typed or
/// dictated, to `url`.
///
/// Put it where it lives as long as the app, e.g. in the layout of the router, which knows the route. It renders
/// nothing of its own: the smiley and the dialog are smileyface-feedback-web's, over the page.
#[component]
pub fn SmileyfaceFeedback(
    /// Where the feedback is posted. Without one, empty, the feedback is there all the same, and sending it fails.
    #[props(into)]
    url: String,
    /// The stage of the app.
    #[props(into, default = "staging".to_owned())]
    stage: String,
    /// The version of the app.
    #[props(into, default)]
    app_version: String,
    /// The build of the app.
    #[props(into, default)]
    build_number: String,
    /// Where in the app the tester is, e.g. the route of the router; the page's path unless given, which the desktop
    /// and the phones don't change.
    #[props(into, default)]
    route: Option<String>,
    /// The signed-in user, if any.
    #[props(default)]
    user: Option<SmileyfaceFeedbackUser>,
    /// The language of the app, e.g. en: the lang of the page unless given, else the webview's. The texts are its
    /// language's, English, German or Turkish, and it is the language to dictate in.
    #[props(into, default)]
    locale: Option<String>,
    /// What the feedback says: the texts built in for the language unless given.
    #[props(into, default)]
    texts: Option<SmileyfaceFeedbackTexts>,
    /// Whether the intro shows as the app opens, a dialog in the middle of the window, once a session until the
    /// tester ticks "Don't show again".
    #[props(default = true)]
    intro: bool,
    /// Whether testers sign in with their account of smileyface, by a code that the smileyface api of the url's
    /// origin emails: the dialog shows who sends the feedback, Sign in and Sign out, and the feedback goes with the
    /// account's access token. Without, it shows Anonymous.
    #[props(default)]
    enable_login: bool,
) -> Element {
    let options = serde_json::to_string(&Options {
        url: &url,
        stage: &stage,
        app_version: &app_version,
        build_number: &build_number,
        route: route.as_deref(),
        user: user.as_ref(),
        locale: locale.as_deref(),
        platform: PLATFORM,
        texts: texts.as_ref(),
        intro,
        enable_login,
    })
    .expect("the options are JSON");

    // The script once per page, then the feedback on it, which takes the options anew whenever they change.
    use_hook(|| {
        document::eval(&install_script());
    });
    use_effect(use_reactive!(|options| {
        document::eval(&attach_script(&options));
    }));
    use_drop(|| {
        document::eval(&format!(
            "{GLOBAL}?.feedback?.detach(); if ({GLOBAL}) {GLOBAL}.feedback = undefined;"
        ));
    });
    rsx! {}
}

/// Defines the functions of smileyface-feedback-web on the page, unless they are there.
fn install_script() -> String {
    format!(
        "if (!{GLOBAL}) {GLOBAL} = {{ api: (() => {{\n{SCRIPT}\n;return SmileyfaceFeedback;\n}})() }};"
    )
}

/// Attaches the feedback with `options`, a JSON object, or gives the attached one the options.
fn attach_script(options: &str) -> String {
    format!(
        "const options = {options};\n\
         if ({GLOBAL}.feedback) {GLOBAL}.feedback.update(options);\n\
         else {GLOBAL}.feedback = {GLOBAL}.api.attachFeedback(options);"
    )
}

#[cfg(test)]
mod tests {
    use super::{
        Options, PLATFORM, SCRIPT, SmileyfaceFeedback, SmileyfaceFeedbackTexts,
        SmileyfaceFeedbackUser, attach_script, install_script,
    };
    use dioxus::prelude::*;

    #[test]
    fn hands_the_options_as_smileyface_feedback_web_takes_them() {
        let user = SmileyfaceFeedbackUser {
            id: Some("u1".into()),
            email: None,
        };
        let texts = SmileyfaceFeedbackTexts {
            title: "Rückmeldung".into(),
            ..SmileyfaceFeedbackTexts::german()
        };
        let options: serde_json::Value = serde_json::to_value(Options {
            url: "https://feedback.example.com",
            stage: "development",
            app_version: "1.2.3",
            build_number: "4",
            route: Some("/settings"),
            user: Some(&user),
            locale: None,
            platform: PLATFORM,
            texts: Some(&texts),
            intro: false,
            enable_login: true,
        })
        .unwrap();
        assert_eq!(options["appVersion"], "1.2.3");
        assert_eq!(options["buildNumber"], "4");
        assert_eq!(options["route"], "/settings");
        assert_eq!(options["user"]["id"], "u1");
        assert!(options["user"]["email"].is_null());
        assert!(options["locale"].is_null());
        assert_eq!(options["texts"]["title"], "Rückmeldung");
        assert_eq!(
            options["texts"]["speechUnavailable"],
            "Spracherkennung ist nicht verfügbar."
        );
        assert_eq!(options["texts"]["dontShowAgain"], "Nicht mehr anzeigen");
        assert_eq!(options["texts"]["gotIt"], "Verstanden");
        assert_eq!(options["intro"], false);
        assert_eq!(options["enableLogin"], true);
        assert_eq!(
            options["texts"]["signInTitle"],
            "Mit deinem smileyface-Konto anmelden"
        );
    }

    #[test]
    fn leaves_the_texts_to_the_language_of_the_page_unless_given() {
        let options = serde_json::to_value(Options {
            url: "https://feedback.example.com",
            stage: "staging",
            app_version: "",
            build_number: "",
            route: None,
            user: None,
            locale: Some("de-AT"),
            platform: PLATFORM,
            texts: None,
            intro: true,
            enable_login: false,
        })
        .unwrap();
        assert_eq!(options["locale"], "de-AT");
        assert!(options.get("texts").is_none());
    }

    #[test]
    fn has_every_text_in_english_german_and_turkish() {
        assert_eq!(
            SmileyfaceFeedbackTexts::for_language("de-AT"),
            SmileyfaceFeedbackTexts::german()
        );
        assert_eq!(
            SmileyfaceFeedbackTexts::for_language("tr_TR"),
            SmileyfaceFeedbackTexts::turkish()
        );
        assert_eq!(
            SmileyfaceFeedbackTexts::for_language("fr"),
            SmileyfaceFeedbackTexts::english()
        );
        assert_eq!(
            SmileyfaceFeedbackTexts::default(),
            SmileyfaceFeedbackTexts::english()
        );
        assert_eq!(
            SmileyfaceFeedbackTexts::english().smiley_body,
            "Click the smiley to share feedback with your team, directly on smileyface.dev."
        );
        for texts in [
            SmileyfaceFeedbackTexts::english(),
            SmileyfaceFeedbackTexts::german(),
            SmileyfaceFeedbackTexts::turkish(),
        ] {
            let value = serde_json::to_value(&texts).unwrap();
            for (key, text) in value.as_object().unwrap() {
                assert!(!text.as_str().unwrap().trim().is_empty(), "{key}");
            }
        }
    }

    #[test]
    fn names_the_platform_as_every_package_does() {
        assert!(["macos", "windows", "linux", "ios", "android", "web"].contains(&PLATFORM));
    }

    #[test]
    fn installs_the_script_of_smileyface_feedback_web_once_and_attaches_or_updates() {
        assert!(SCRIPT.contains("attachFeedback"));
        assert!(install_script().starts_with("if (!window.__smileyfaceFeedback)"));
        let attach = attach_script(r#"{"url":"u"}"#);
        assert!(attach.contains(r#"const options = {"url":"u"};"#));
        assert!(attach.contains(".feedback.update(options)"));
        assert!(attach.contains(".api.attachFeedback(options)"));
    }

    #[test]
    fn renders_nothing_of_its_own() {
        fn app() -> Element {
            rsx! {
                SmileyfaceFeedback { url: "https://feedback.example.com" }
            }
        }
        let mut dom = VirtualDom::new(app);
        dom.rebuild_in_place();
        assert_eq!(dioxus_ssr::render(&dom), "");
    }
}
