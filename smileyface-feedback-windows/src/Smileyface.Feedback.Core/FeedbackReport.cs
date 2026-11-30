using System.Globalization;
using System.Net.Http.Headers;
using System.Reflection;

namespace Smileyface.Feedback;

/// <summary>What a feedback says about the app besides the message and the screenshot.</summary>
public sealed record FeedbackReport(
    string Message,
    string AppVersion,
    string BuildNumber,
    string Stage,
    string OsVersion,
    string Locale,
    string Route,
    SmileyfaceFeedbackUser? User,
    DateTimeOffset SentAt)
{
    public string Platform { get; init; } = "windows";

    /// <summary>The report of the running app, its version and its language, as it is now.</summary>
    public static FeedbackReport Now(string message, string stage, string route, SmileyfaceFeedbackUser? user)
    {
        var app = Assembly.GetEntryAssembly();
        var version = app?.GetCustomAttribute<AssemblyInformationalVersionAttribute>()?.InformationalVersion ?? "";
        return new FeedbackReport(
            message,
            version.Split('+')[0],
            app?.GetName().Version?.ToString() ?? "",
            stage,
            Environment.OSVersion.Version.ToString(),
            CultureInfo.CurrentUICulture.TwoLetterISOLanguageName,
            route,
            user,
            DateTimeOffset.UtcNow);
    }

    /// <summary>The fields of the form, in the order they are sent; the user's only with one.</summary>
    public IReadOnlyList<(string Name, string Value)> Fields
    {
        get
        {
            var fields = new List<(string, string)>
            {
                ("message", Message),
                ("appVersion", AppVersion),
                ("buildNumber", BuildNumber),
                ("stage", Stage),
                ("platform", Platform),
                ("osVersion", OsVersion),
                ("locale", Locale),
                ("route", Route),
            };
            if (User?.Id is { } id)
            {
                fields.Add(("userId", id));
            }
            if (User?.Email is { } email)
            {
                fields.Add(("email", email));
            }
            fields.Add(("sentAt", SentAt.UtcDateTime.ToString("yyyy-MM-dd'T'HH:mm:ss.fff'Z'", CultureInfo.InvariantCulture)));
            return fields;
        }
    }
}

/// <summary>
/// Posts feedback to its URL as multipart/form-data: the fields of the report and the screenshot as screenshot.png.
/// </summary>
/// <param name="url">Where the feedback goes; without one nothing is sent.</param>
/// <param name="client">What sends the request, the network unless given.</param>
public sealed class FeedbackSender(Uri? url, HttpClient? client = null)
{
    /// <summary>The network, one client for the app, which takes a redirect as the answer.</summary>
    private static readonly HttpClient _network = new(new HttpClientHandler { AllowAutoRedirect = false })
    {
        Timeout = TimeSpan.FromSeconds(60),
    };

    private readonly HttpClient _client = client ?? _network;

    /// <summary>Whether the URL took it: any 2xx; anything else, a redirect too, is not.</summary>
    public Task<bool> SendAsync(FeedbackReport report, byte[] screenshot, CancellationToken cancellation = default) =>
        SendAsync(report, screenshot, null, cancellation);

    /// <summary>
    /// Whether the URL took it: any 2xx; anything else, a redirect too, is not. With the feedback
    /// <paramref name="token"/> of the account signed in as its bearer.
    /// </summary>
    public async Task<bool> SendAsync(
        FeedbackReport report,
        byte[] screenshot,
        string? token,
        CancellationToken cancellation = default)
    {
        if (url is null)
        {
            return false;
        }
        using var form = new MultipartFormDataContent($"smileyface-feedback-{Guid.NewGuid():N}");
        foreach (var (name, value) in report.Fields)
        {
            form.Add(Part(new StringContent(value), name));
        }
        var png = Part(new ByteArrayContent(screenshot), "screenshot", "screenshot.png");
        png.Headers.ContentType = new MediaTypeHeaderValue("image/png");
        form.Add(png);
        try
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, url) { Content = form };
            if (token is not null)
            {
                request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
            }
            using var response = await _client.SendAsync(request, cancellation).ConfigureAwait(false);
            return response.IsSuccessStatusCode;
        }
        catch (HttpRequestException)
        {
            return false;
        }
        catch (TaskCanceledException) when (!cancellation.IsCancellationRequested)
        {
            return false;
        }
    }

    /// <summary>[content] as the part [name] of the form, its names quoted like the other platforms'.</summary>
    private static HttpContent Part(HttpContent content, string name, string? file = null)
    {
        content.Headers.ContentDisposition = new ContentDispositionHeaderValue("form-data")
        {
            Name = $"\"{name}\"",
            FileName = file is null ? null : $"\"{file}\"",
        };
        return content;
    }
}
