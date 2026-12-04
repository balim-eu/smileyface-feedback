# Changelog

## 0.6.0

- smileyface-feedback-web 0.6.0: the smiley is the logo of smileyface, a tap opens it on phones and tablets, and the screenshot is drawn at the size of the window, which long pages broke on iPhones and iPads.

## 0.5.0

- smileyface-feedback-web 0.5.0: the colors of smileyface-dev, light or dark as the device is, the page's language, English, German or Turkish, and the intro in a line.
- `texts` is optional: without it, the texts of the page's language or `locale`. `SmileyfaceFeedbackTexts::english()`, `german()`, `turkish()` and `for_language()` give the built-in ones; `Default` is English.

## 0.4.0

- smileyface-feedback-web 0.4.0: who sends the feedback, above the message, Anonymous or with the property `enable_login` the tester's account of smileyface, signed in with a code by email.
- Texts: `anonymous`, `sign_in`, `sign_out`, `sign_in_title`, `email`, `send_code`, `code_sent`, `code`, `no_account`, `wrong_code` and `sign_in_failed`.

## 0.3.1

- smileyface-feedback-web 0.3.1: the button that puts the smiley back is a badge at its bottom right, on either side of the window, over the smiley and moving with it, dragged too; it shows away from its corner only, as before. The intro says the arrow at its bottom right puts it back.

## 0.3.0

- smileyface-feedback-web 0.3.0: the intro in the middle of the window as the app opens, the smiley staying where it is put with a button that puts it back, and the message as high as the screenshot. The property `intro` and the texts `reset`, `smiley_title`, `smiley_body`, `dont_show_again` and `got_it`.

## 0.2.1

- Without a `url`, an empty one, the feedback is there all the same, and sending it fails: smileyface-feedback-web 0.2.1's.

## 0.2.0

- `SmileyfaceFeedback`, the feedback of smileyface-feedback for Dioxus apps on the web, the desktop, iOS and Android: smileyface-feedback-web's script in the app's page, its options from the component's properties, with `platform` the one the app was built for.
