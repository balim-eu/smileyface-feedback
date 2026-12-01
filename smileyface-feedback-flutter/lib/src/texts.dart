/// What the feedback says: [english], [german], [turkish] or the app's own.
///
/// Fields left out of the constructor are English.
class SmileyfaceFeedbackTexts {
  const new({
    this.title = 'Feedback',
    this.cancel = 'Cancel',
    this.send = 'Send',
    this.sending = 'Sending…',
    this.message = 'What should be different?',
    this.hint = 'Draw on the screenshot',
    this.undo = 'Undo',
    this.dictate = 'Dictate',
    this.stopDictating = 'Stop dictating',
    this.listening = 'Listening…',
    this.speechUnavailable = 'Speech recognition is not available.',
    this.failed = 'It could not be sent. Try again.',
    this.open = 'Send feedback',
    this.close = 'Close',
    this.reset = 'Back to the corner',
    this.shakeTitle = 'Shake it',
    this.shakeBody =
        'Shake your device to share feedback with your team, directly on '
        'smileyface.dev.',
    this.smileyTitle = 'Feedback, one click away',
    this.smileyBody =
        'Click the smiley to share feedback with your team, directly on '
        'smileyface.dev.',
    this.dontShowAgain = "Don't show again",
    this.gotIt = 'Got it',
    this.anonymous = 'Anonymous',
    this.signIn = 'Sign in',
    this.signOut = 'Sign out',
    this.signInTitle = 'Sign in with your smileyface account',
    this.email = 'Email',
    this.sendCode = 'Send code',
    this.codeSent = 'Enter the code we emailed you.',
    this.code = 'Code',
    this.noAccount = 'There is no smileyface account with this email.',
    this.wrongCode = 'The code is wrong or has expired.',
    this.notMember =
        "This account isn't part of this project. Ask the team to add you.",
    this.tooMany = 'Too many tries. Wait a few minutes, then try again.',
    this.signInFailed = 'Signing in failed. Try again.',
  });

  /// English, the texts of every language but German and Turkish.
  static const english = SmileyfaceFeedbackTexts();

  /// German, smileyface's informal du.
  static const german = SmileyfaceFeedbackTexts(
    cancel: 'Abbrechen',
    send: 'Senden',
    sending: 'Wird gesendet…',
    message: 'Was soll anders sein?',
    hint: 'Zeichne auf den Screenshot',
    undo: 'Rückgängig',
    dictate: 'Diktieren',
    stopDictating: 'Diktat beenden',
    listening: 'Hört zu…',
    speechUnavailable: 'Spracherkennung ist nicht verfügbar.',
    failed: 'Es konnte nicht gesendet werden. Versuch es noch mal.',
    open: 'Feedback senden',
    close: 'Schließen',
    reset: 'Zurück in die Ecke',
    shakeTitle: 'Einfach schütteln',
    shakeBody:
        'Schüttel dein Gerät und teile Feedback mit deinem Team, direkt auf '
        'smileyface.dev.',
    smileyTitle: 'Feedback mit einem Klick',
    smileyBody:
        'Klick auf den Smiley und teile Feedback mit deinem Team, direkt auf '
        'smileyface.dev.',
    dontShowAgain: 'Nicht mehr anzeigen',
    gotIt: 'Verstanden',
    anonymous: 'Anonym',
    signIn: 'Anmelden',
    signOut: 'Abmelden',
    signInTitle: 'Mit deinem smileyface-Konto anmelden',
    email: 'E-Mail',
    sendCode: 'Code senden',
    codeSent: 'Gib den Code ein, den wir dir gemailt haben.',
    noAccount: 'Zu dieser E-Mail gibt es kein smileyface-Konto.',
    wrongCode: 'Der Code ist falsch oder abgelaufen.',
    notMember:
        'Dieses Konto gehört nicht zu diesem Projekt. Bitte das Team, dich '
        'hinzuzufügen.',
    tooMany:
        'Zu viele Versuche. Warte ein paar Minuten und versuch es dann noch '
        'einmal.',
    signInFailed: 'Die Anmeldung hat nicht geklappt. Versuch es noch einmal.',
  );

  /// Turkish, smileyface's informal sen.
  static const turkish = SmileyfaceFeedbackTexts(
    title: 'Geri bildirim',
    cancel: 'İptal',
    send: 'Gönder',
    sending: 'Gönderiliyor…',
    message: 'Ne farklı olmalı?',
    hint: 'Ekran görüntüsünün üzerine çiz',
    undo: 'Geri al',
    dictate: 'Dikte et',
    stopDictating: 'Dikteyi durdur',
    listening: 'Dinleniyor…',
    speechUnavailable: 'Konuşma tanıma kullanılamıyor.',
    failed: 'Gönderilemedi. Tekrar dene.',
    open: 'Geri bildirim gönder',
    close: 'Kapat',
    reset: 'Köşeye geri',
    shakeTitle: 'Salla',
    shakeBody:
        "Cihazını salla, geri bildirimini doğrudan smileyface.dev'de ekibinle "
        'paylaş.',
    smileyTitle: 'Tek tıkla geri bildirim',
    smileyBody:
        "Gülen yüze tıkla, geri bildirimini doğrudan smileyface.dev'de "
        'ekibinle paylaş.',
    dontShowAgain: 'Bir daha gösterme',
    gotIt: 'Anladım',
    anonymous: 'Anonim',
    signIn: 'Giriş yap',
    signOut: 'Çıkış yap',
    signInTitle: 'smileyface hesabınla giriş yap',
    email: 'E-posta',
    sendCode: 'Kod gönder',
    codeSent: 'Sana e-postayla gönderdiğimiz kodu gir.',
    code: 'Kod',
    noAccount: 'Bu e-postayla bir smileyface hesabı yok.',
    wrongCode: 'Kod yanlış ya da süresi dolmuş.',
    notMember: 'Bu hesap bu projeye dahil değil. Ekibe seni eklemesini söyle.',
    tooMany: 'Çok fazla deneme. Birkaç dakika bekle, sonra tekrar dene.',
    signInFailed: 'Giriş yapılamadı. Tekrar dene.',
  );

  /// The texts built in for a language, e.g. `de-AT` or `tr`: by its first
  /// subtag, English for any other.
  static SmileyfaceFeedbackTexts forLanguage(String language) =>
      switch (language.split(RegExp('[-_]')).first.toLowerCase()) {
        'de' => german,
        'tr' => turkish,
        _ => english,
      };

  /// The title of the page, and of the smiley while the pointer is on it.
  final String title;

  /// The button that closes the page without sending.
  final String cancel;

  /// The button that sends the feedback.
  final String send;

  /// The send button while it sends.
  final String sending;

  /// The hint of the message field.
  final String message;

  /// What the screenshot says until the tester draws on it.
  final String hint;

  /// The button that takes the last line back.
  final String undo;

  /// The microphone button, for screen readers.
  final String dictate;

  /// The microphone button while it listens, for screen readers.
  final String stopDictating;

  /// What the page says while it listens.
  final String listening;

  /// What the page says when the platform has no speech recognition.
  final String speechUnavailable;

  /// What the page says when sending failed.
  final String failed;

  /// The smiley of desktops and the web, for screen readers.
  final String open;

  /// The close button of the dialog, for screen readers.
  final String close;

  /// The badge at the bottom right of the smiley that puts it back into its
  /// corner.
  final String reset;

  /// The title of the intro of phones and tablets, which are shaken.
  final String shakeTitle;

  /// What the intro of phones and tablets says.
  final String shakeBody;

  /// The title of the intro of desktops and the web, beside the smiley.
  final String smileyTitle;

  /// What the intro of desktops and the web says.
  final String smileyBody;

  /// The checkbox of the intro that keeps it away from then on.
  final String dontShowAgain;

  /// The button that closes the intro.
  final String gotIt;

  /// Who sends the feedback without an account signed in.
  final String anonymous;

  /// The button that opens the sign-in, with `enableLogin`, and that signs
  /// in with the code.
  final String signIn;

  /// The button that signs the account out.
  final String signOut;

  /// What the sign-in says first.
  final String signInTitle;

  /// The hint of the email.
  final String email;

  /// The button that emails the code.
  final String sendCode;

  /// What the sign-in says once the code went out.
  final String codeSent;

  /// The hint of the code.
  final String code;

  /// What the sign-in says when no account of smileyface has the email.
  final String noAccount;

  /// What the sign-in says when the code is wrong or too old.
  final String wrongCode;

  /// What the sign-in says when the account isn't part of the project of
  /// the feedback.
  final String notMember;

  /// What the sign-in says when there were too many tries.
  final String tooMany;

  /// What the sign-in says when it failed otherwise.
  final String signInFailed;
}
