#if os(iOS)
@preconcurrency import AVFoundation
import Observation
@preconcurrency import Speech

/// Turns what the tester says into text after the message, with the speech
/// recognition of the system. It asks for the microphone and speech
/// recognition on the first start.
@MainActor
@Observable
final class Dictation {
    private(set) var listening = false

    /// Whether there is no speech recognition, or it is not allowed, found on
    /// the first start.
    private(set) var unavailable = false

    @ObservationIgnored private let engine = AVAudioEngine()
    @ObservationIgnored private var request: SFSpeechAudioBufferRecognitionRequest?
    @ObservationIgnored private var task: SFSpeechRecognitionTask?

    /// Listens until [stop], giving [onText] the message: [message] with what
    /// was said after it.
    func start(after message: String, onText: @escaping @MainActor (String) -> Void) async {
        guard !listening else { return }
        guard await Self.allowed(), let recognizer = SFSpeechRecognizer(), recognizer.isAvailable
        else {
            unavailable = true
            return
        }
        unavailable = false
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.taskHint = .dictation
        let audio = AVAudioSession.sharedInstance()
        do {
            try audio.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audio.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            unavailable = true
            return
        }
        let input = engine.inputNode
        input.installTap(onBus: 0, bufferSize: 1024, format: input.outputFormat(forBus: 0)) {
            buffer, _ in request.append(buffer)
        }
        engine.prepare()
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            try? audio.setActive(false, options: .notifyOthersOnDeactivation)
            unavailable = true
            return
        }
        self.request = request
        listening = true
        let before = message.trimmingCharacters(in: .whitespacesAndNewlines)
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let words = result?.bestTranscription.formattedString
            let done = error != nil || result?.isFinal == true
            Task { @MainActor in
                guard let self, self.listening else { return }
                if let words { onText(before.isEmpty ? words : "\(before) \(words)") }
                if done { self.stop() }
            }
        }
    }

    func stop() {
        guard listening else { return }
        listening = false
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.finish()
        request = nil
        task = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private static func allowed() async -> Bool {
        let speech = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0 == .authorized) }
        }
        guard speech else { return false }
        return await AVAudioApplication.requestRecordPermission()
    }
}
#endif
