using System.Net;
using System.Text.Json;

namespace Smileyface.Feedback;

/// <summary>An account of smileyface, signed in to the feedback with <c>EnableLogin</c>.</summary>
/// <param name="Id">The account's ID.</param>
/// <param name="Email">The account's email address.</param>
/// <param name="Name">The name of its profile, empty when it has none.</param>
/// <param name="AvatarUrl">Its picture of Google or Apple, when it signed up with one.</param>
public sealed record SmileyfaceAccount(string Id, string Email, string Name = "", string? AvatarUrl = null)
{
    /// <summary>The name it shows: its name, else its email.</summary>
    public string ShownName => string.IsNullOrWhiteSpace(Name) ? Email : Name.Trim();

    /// <summary>Up to two letters of its name, for an account without a picture.</summary>
    public string Initials
    {
        get
        {
            var letters = ShownName
                .Split([' ', '@', '.', '_', '-', '\t'], StringSplitOptions.RemoveEmptyEntries)
                .Take(2)
                .Select(word => char.ToUpperInvariant(word[0]));
            var initials = string.Concat(letters);
            return initials.Length == 0 ? "?" : initials;
        }
    }
}

/// <summary>
/// A signed-in account: its feedback token until <paramref name="ExpiresAt"/>, which names it in the feedback of this
/// project alone. It is no session of smileyface: whatever takes it can only send this project's feedback.
/// </summary>
/// <param name="Token">The token the feedback goes with, as its bearer; opaque, it is sent, never read.</param>
/// <param name="ExpiresAt">When the token ends, 30 days after signing in.</param>
/// <param name="Account">The account.</param>
public sealed record AccountSession(
    string Token,
    DateTimeOffset ExpiresAt,
    SmileyfaceAccount Account);

/// <summary>
/// Why signing in did not go on: no account has the email, the code is wrong or old, the account is none of the
/// project's, too many tries for now, or anything else.
/// </summary>
public enum SignInError
{
    NoAccount,
    WrongCode,
    NotMember,
    TooMany,
    Failed,
}

/// <summary>
/// Signing in to the feedback with an account of smileyface, at the feedback <paramref name="url"/> itself, /code and
/// /session after its path, its query kept: a feedback token of this project for 30 days, kept in
/// <paramref name="store"/>. Nothing renews it; once it ended, the tester signs in again.
/// </summary>
/// <param name="url">The feedback URL; without one, signing in fails.</param>
/// <param name="store">Where the token is kept.</param>
/// <param name="client">What sends the requests, the network unless given.</param>
public sealed class FeedbackAccounts(Uri? url, FeedbackStore store, HttpClient? client = null)
{
    private static readonly HttpClient _network = new(new HttpClientHandler { AllowAutoRedirect = false })
    {
        Timeout = TimeSpan.FromSeconds(30),
    };

    private static readonly JsonSerializerOptions _json = new(JsonSerializerDefaults.Web);

    private readonly HttpClient _client = client ?? _network;

    /// <summary>The session kept, as it was kept.</summary>
    public AccountSession? Session => store.Account;

    /// <summary>The feedback URL with <paramref name="step"/> after its path, its query kept; null without one.</summary>
    public Uri? At(string step)
    {
        if (url is not { IsAbsoluteUri: true })
        {
            return null;
        }
        var address = new UriBuilder(url);
        address.Path = $"{address.Path.TrimEnd('/')}/{step}";
        return address.Uri;
    }

    /// <summary>Emails <paramref name="email"/> the code of six digits to sign in with; null once it went out, else why not.</summary>
    public async Task<SignInError?> SendCodeAsync(string email, CancellationToken cancellation = default)
    {
        using var response = await PostAsync(At("code"), new { email }, cancellation).ConfigureAwait(false);
        return response switch
        {
            { IsSuccessStatusCode: true } => null,
            { StatusCode: HttpStatusCode.NotFound } => SignInError.NoAccount,
            { StatusCode: HttpStatusCode.TooManyRequests } => SignInError.TooMany,
            _ => SignInError.Failed,
        };
    }

    /// <summary>Signs <paramref name="email"/> in with <paramref name="code"/>, which it was emailed, and keeps the token.</summary>
    public async Task<(AccountSession? Session, SignInError? Error)> SignInAsync(
        string email,
        string code,
        CancellationToken cancellation = default)
    {
        using var response = await PostAsync(At("session"), new { email, code }, cancellation).ConfigureAwait(false);
        switch (response?.StatusCode)
        {
            case HttpStatusCode.BadRequest or HttpStatusCode.Unauthorized:
                return (null, SignInError.WrongCode);
            case HttpStatusCode.TooManyRequests:
                return (null, SignInError.TooMany);
            case HttpStatusCode.Forbidden:
                var error = await ErrorAsync(response, cancellation).ConfigureAwait(false);
                return (null, error == "not_member" ? SignInError.NotMember : SignInError.Failed);
        }
        var session = response is { IsSuccessStatusCode: true }
            ? await ReadAsync(response, cancellation).ConfigureAwait(false)
            : null;
        if (session is null)
        {
            return (null, SignInError.Failed);
        }
        store.Account = session;
        return (session, null);
    }

    /// <summary>
    /// The session kept while its token lasts: null without one, or once it ended, which signs it out. It asks nothing
    /// of the api.
    /// </summary>
    public AccountSession? Current(DateTimeOffset? now = null)
    {
        var session = store.Account;
        if (session is null || session.ExpiresAt > (now ?? DateTimeOffset.UtcNow))
        {
            return session;
        }
        SignOut();
        return null;
    }

    /// <summary>Forgets the session.</summary>
    public void SignOut() => store.Account = null;

    private async Task<HttpResponseMessage?> PostAsync(Uri? to, object body, CancellationToken cancellation)
    {
        if (to is null)
        {
            return null;
        }
        try
        {
            return await _client.PostAsJsonAsync(to, body, _json, cancellation).ConfigureAwait(false);
        }
        catch (HttpRequestException)
        {
            return null;
        }
        catch (TaskCanceledException) when (!cancellation.IsCancellationRequested)
        {
            return null;
        }
    }

    /// <summary>The <c>error</c> the api answered with, e.g. not_member; null without one.</summary>
    private static async Task<string?> ErrorAsync(HttpResponseMessage response, CancellationToken cancellation)
    {
        try
        {
            var answer = await response.Content.ReadFromJsonAsync<JsonElement>(_json, cancellation).ConfigureAwait(false);
            return answer.ValueKind == JsonValueKind.Object && answer.TryGetProperty("error", out var error)
                && error.ValueKind == JsonValueKind.String
                ? error.GetString()
                : null;
        }
        catch (JsonException)
        {
            return null;
        }
    }

    /// <summary>The session of the smileyface api's JSON; null for anything else.</summary>
    private static async Task<AccountSession?> ReadAsync(HttpResponseMessage response, CancellationToken cancellation)
    {
        try
        {
            var session = await response.Content.ReadFromJsonAsync<AccountSession>(_json, cancellation).ConfigureAwait(false);
            if (session is not { Token: { Length: > 0 } } || session.Account is not { Id: not null, Email: not null } account)
            {
                return null;
            }
            return session with
            {
                Account = account with
                {
                    Name = account.Name ?? "",
                    AvatarUrl = account.AvatarUrl?.StartsWith("https://", StringComparison.Ordinal) == true
                        ? account.AvatarUrl
                        : null,
                },
            };
        }
        catch (JsonException)
        {
            return null;
        }
    }
}
