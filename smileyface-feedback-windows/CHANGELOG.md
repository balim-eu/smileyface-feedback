# Changelog

## 0.4.0

- Who sends the feedback, above the message: Anonymous, or with `EnableLogin` the tester's account of smileyface, which signs in with a code of six digits by email at the feedback URL itself, `/code` and `/session` after its path, its key kept. A member of the project or the team gets a feedback token of the smileyface api, which names the account in this project's feedback alone, for 30 days: never a session of smileyface, so whatever else runs in the app can do nothing else with it. Signed in, the feedback shows the account's picture and name with Sign out, keeps the token in its file in the local app data until it ends, then signs out, and the feedback goes as the account: its `userId` and `email`, and the token as `Authorization: Bearer`. The sign-in says when the account isn't one of the project's and after too many tries.
- Texts: `Anonymous`, `SignIn`, `SignOut`, `SignInTitle`, `Email`, `SendCode`, `CodeSent`, `Code`, `NoAccount`, `WrongCode`, `NotMember`, `TooMany` and `SignInFailed`. `FeedbackAccounts` in Smileyface.Feedback.Core signs in, and `FeedbackSender.SendAsync` takes the feedback token.

## 0.3.1

- The button that puts the smiley back is a badge at its bottom right, on either side of the window, over the smiley and moving with it, dragged too; it shows away from its corner only, as before. The intro says the arrow at its bottom right puts it back.

## 0.3.0

- The intro as the app opens, a dialog in the middle of the window over the dimmed window: what the smiley does, with "Don't show again" and Got it. Once each time the app starts until it is ticked; `Intro = false` leaves it out.
- The smiley stays where the tester puts it, kept by `FeedbackStore` in a file of the app in the local app data; away from its corner, a button beside it puts it back.
- Beside the screenshot the message is as high as it, with the microphone and what went wrong or that it listens at its foot.
- Texts: `Reset`, `SmileyTitle`, `SmileyBody`, `DontShowAgain` and `GotIt`.

## 0.2.1

- `Url` takes `null`: without one the feedback is there all the same, and sending it fails.

## 0.2.0

- `SmileyfaceFeedback.Attach`, the feedback of smileyface-feedback for Windows in WinUI 3: a smiley over the window that pulses and twinkles, which the tester drags anywhere in it and clicks to zoom a screenshot of the window into a dialog in its middle, to draw on it, write or dictate the message with the speech recognition of Windows and send both.
