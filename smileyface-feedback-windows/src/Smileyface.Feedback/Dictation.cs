using System.Diagnostics.CodeAnalysis;
using System.Runtime.InteropServices;
using Microsoft.UI.Dispatching;
using Windows.Media.SpeechRecognition;

namespace Smileyface.Feedback;

/// <summary>
/// Turns what the tester says into text after the message, with the speech recognition of Windows, which needs the
/// microphone and, for dictation, online speech recognition in the privacy settings.
/// </summary>
[SuppressMessage("Design", "CA1001", Justification = "The recognizer lives while it listens: Finish disposes it.")]
internal sealed partial class Dictation
{
    private readonly DispatcherQueue _queue = DispatcherQueue.GetForCurrentThread();
    private SpeechRecognizer? _recognizer;

    public bool Listening { get; private set; }

    /// <summary>Whether there is no speech recognition, or it is not allowed, found on the first start.</summary>
    public bool Unavailable { get; private set; }

    /// <summary>Listening or being unavailable changed.</summary>
    public event Action? Changed;

    /// <summary>
    /// Listens until <see cref="StopAsync"/>, giving <paramref name="onText"/> the message: <paramref name="message"/>
    /// with what was said after it.
    /// </summary>
    public async Task StartAsync(string message, Action<string> onText)
    {
        if (Listening)
        {
            return;
        }
        var before = message.Trim();
        var said = "";
        string Join(params string[] parts) => string.Join(' ', parts.Where(part => part.Length > 0));
        try
        {
            var recognizer = new SpeechRecognizer();
            _recognizer = recognizer;
            recognizer.Constraints.Add(
                new SpeechRecognitionTopicConstraint(SpeechRecognitionScenario.Dictation, "dictation"));
            var compiled = await recognizer.CompileConstraintsAsync();
            if (compiled.Status != SpeechRecognitionResultStatus.Success)
            {
                throw new InvalidOperationException($"Dictation is not available: {compiled.Status}.");
            }
            recognizer.HypothesisGenerated += (_, e) =>
            {
                var text = e.Hypothesis.Text;
                _queue.TryEnqueue(() => onText(Join(before, said, text)));
            };
            recognizer.ContinuousRecognitionSession.ResultGenerated += (_, e) =>
            {
                var text = e.Result.Text;
                _queue.TryEnqueue(() =>
                {
                    said = Join(said, text);
                    onText(Join(before, said));
                });
            };
            recognizer.ContinuousRecognitionSession.Completed += (_, _) => _queue.TryEnqueue(Finish);
            await recognizer.ContinuousRecognitionSession.StartAsync();
            Unavailable = false;
            Listening = true;
            Changed?.Invoke();
        }
        catch (Exception exception) when (exception is COMException or UnauthorizedAccessException
            or InvalidOperationException)
        {
            Finish();
            Unavailable = true;
            Changed?.Invoke();
        }
    }

    /// <summary>Stops listening; what was said last still comes.</summary>
    public async Task StopAsync()
    {
        if (_recognizer is { } recognizer && Listening)
        {
            try
            {
                await recognizer.ContinuousRecognitionSession.StopAsync();
            }
            catch (Exception exception) when (exception is COMException or InvalidOperationException)
            {
                // It stopped already.
            }
        }
        Finish();
    }

    private void Finish()
    {
        var changed = Listening;
        Listening = false;
        _recognizer?.Dispose();
        _recognizer = null;
        if (changed)
        {
            Changed?.Invoke();
        }
    }
}
