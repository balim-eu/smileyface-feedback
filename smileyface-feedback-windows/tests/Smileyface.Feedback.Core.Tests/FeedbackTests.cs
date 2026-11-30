using System.IO.Compression;
using System.Net;
using System.Text;

namespace Smileyface.Feedback.Tests;

public class FeedbackTests
{
    private static readonly FeedbackReport _report = new(
        "The total is wrong",
        "1.4.0",
        "1.4.0.212",
        "staging",
        "10.0.26100.0",
        "en",
        "/orders/103",
        new SmileyfaceFeedbackUser("user-1", "tester@example.com"),
        DateTimeOffset.FromUnixTimeSeconds(1_764_504_000));

    [Fact]
    public void TheReportHasTheFieldsOfEveryPlatform()
    {
        Assert.Equal(
            ["message", "appVersion", "buildNumber", "stage", "platform", "osVersion", "locale", "route", "userId",
                "email", "sentAt"],
            _report.Fields.Select(field => field.Name));
        Assert.Equal("windows", _report.Fields.Single(field => field.Name == "platform").Value);
        Assert.Equal("2025-11-30T12:00:00.000Z", _report.Fields[^1].Value);
        Assert.DoesNotContain((_report with { User = null }).Fields, field => field.Name is "userId" or "email");
    }

    /// <summary>Answers every request with <paramref name="status"/> and keeps the bodies it was sent.</summary>
    private sealed class Server(HttpStatusCode status) : HttpMessageHandler
    {
        public List<(HttpRequestMessage Request, string Body)> Received { get; } = [];

        protected override async Task<HttpResponseMessage> SendAsync(
            HttpRequestMessage request, CancellationToken cancellationToken)
        {
            var body = Encoding.Latin1.GetString(await request.Content!.ReadAsByteArrayAsync(cancellationToken));
            Received.Add((request, body));
            return new HttpResponseMessage(status);
        }
    }

    [Fact]
    public async Task PostsTheFormToTheUrl()
    {
        var server = new Server(HttpStatusCode.Created);
        var url = new Uri("https://feedback.example.com/shop?token=secret");
        using var client = new HttpClient(server);
        var sender = new FeedbackSender(url, client);

        Assert.True(await sender.SendAsync(_report, "png"u8.ToArray(), TestContext.Current.CancellationToken));

        var (request, body) = Assert.Single(server.Received);
        Assert.Equal(HttpMethod.Post, request.Method);
        Assert.Equal(url, request.RequestUri);
        Assert.Equal("multipart/form-data", request.Content!.Headers.ContentType!.MediaType);
        Assert.Contains("name=\"message\"\r\n\r\nThe total is wrong\r\n", body, StringComparison.Ordinal);
        Assert.Contains("name=\"email\"\r\n\r\ntester@example.com\r\n", body, StringComparison.Ordinal);
        Assert.Contains("name=\"screenshot\"; filename=\"screenshot.png\"", body, StringComparison.Ordinal);
        Assert.Contains("Content-Type: image/png\r\n\r\npng\r\n", body, StringComparison.Ordinal);
    }

    [Theory]
    [InlineData(HttpStatusCode.InternalServerError)]
    [InlineData(HttpStatusCode.Found)]
    public async Task AnythingButA2xxIsNotSent(HttpStatusCode status)
    {
        using var client = new HttpClient(new Server(status));
        var sender = new FeedbackSender(new Uri("https://feedback.example.com/shop"), client);
        Assert.False(await sender.SendAsync(_report, [], TestContext.Current.CancellationToken));
    }

    [Fact]
    public async Task WithoutAUrlItIsNotSent()
    {
        var server = new Server(HttpStatusCode.Created);
        using var client = new HttpClient(server);
        var sender = new FeedbackSender(null, client);
        Assert.False(await sender.SendAsync(_report, [], TestContext.Current.CancellationToken));
        Assert.Empty(server.Received);
    }

    [Fact]
    public void TheStoreKeepsWhereTheSmileyIsAndWhetherTheIntroShows()
    {
        var path = Path.Combine(Path.GetTempPath(), $"smileyface-feedback-{Guid.NewGuid():N}", "app.json");
        try
        {
            FeedbackStore.ResetLaunch();
            var store = new FeedbackStore(path);
            Assert.Equal(SmileyPlace.Corner, store.Position);
            store.Position = new SmileyPlace(0.25, 0.5);
            Assert.Equal(new SmileyPlace(0.25, 0.5), new FeedbackStore(path).Position);
            Assert.True(new SmileyPlace(0.25, 0.5).IsAway);
            Assert.False(SmileyPlace.Corner.IsAway);

            Assert.True(store.IntroDue);
            FeedbackStore.MarkIntroShown();
            Assert.False(store.IntroDue);
            FeedbackStore.ResetLaunch();
            Assert.True(store.IntroDue);
            store.HideIntro();
            FeedbackStore.ResetLaunch();
            Assert.False(new FeedbackStore(path).IntroDue);
            Assert.Equal(new SmileyPlace(0.25, 0.5), store.Position);
        }
        finally
        {
            FeedbackStore.ResetLaunch();
            Directory.Delete(Path.GetDirectoryName(path)!, recursive: true);
        }
    }

    [Fact]
    public void TheMessageIsAsHighAsTheScreenshotBesideIt()
    {
        var wide = DialogLayout.Of(1440, 900, 1.6);
        Assert.True(wide.Wide);
        Assert.Equal(Math.Max(200, wide.ScreenshotHeight), wide.ComposerHeight);
        var narrow = DialogLayout.Of(700, 900, 1.6);
        Assert.False(narrow.Wide);
        Assert.Equal(DialogLayout.NarrowComposerHeight, narrow.ComposerHeight);
    }

    /// <summary>The RGB of the pixels of a PNG of <see cref="FeedbackImage"/>, read back.</summary>
    private static (int Width, byte[] Rgb) Decode(byte[] png)
    {
        Assert.Equal(new byte[] { 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A }, png[..8]);
        var width = (png[16] << 24) | (png[17] << 16) | (png[18] << 8) | png[19];
        var length = (png[33] << 24) | (png[34] << 16) | (png[35] << 8) | png[36];
        Assert.Equal("IDAT", Encoding.ASCII.GetString(png, 37, 4));
        using var zlib = new ZLibStream(new MemoryStream(png, 41, length), CompressionMode.Decompress);
        using var rows = new MemoryStream();
        zlib.CopyTo(rows);
        var raw = rows.ToArray();
        var rgb = new List<byte>();
        for (var row = 0; row < raw.Length; row += width * 3 + 1)
        {
            Assert.Equal(0, raw[row]);
            rgb.AddRange(raw.AsSpan(row + 1, width * 3).ToArray());
        }
        return (width, rgb.ToArray());
    }

    [Fact]
    public void TheLinesGoOntoTheScreenshotFromTheTopLeft()
    {
        const int width = 500;
        const int height = 1000;
        var white = Enumerable.Repeat((byte)255, width * height * 4).ToArray();
        var line = new Stroke(Ink.Blue, [(0.1, 0.1), (0.5, 0.1), (0.9, 0.1)]);

        var (decodedWidth, rgb) = Decode(FeedbackImage.Png(white, width, height, [line]));

        Assert.Equal(width, decodedWidth);
        (byte, byte, byte) Pixel(int x, int y) => (rgb[(y * width + x) * 3], rgb[(y * width + x) * 3 + 1],
            rgb[(y * width + x) * 3 + 2]);
        Assert.Equal(((byte)0x3B, (byte)0x82, (byte)0xF6), Pixel(250, 100));
        Assert.Equal(((byte)255, (byte)255, (byte)255), Pixel(250, 900));
    }

    [Fact]
    public void TheSmileyStaysInsideTheWindow()
    {
        Assert.Equal((756.0, 556.0), new SmileyPlace().Center(800, 600));
        Assert.Equal((44.0, 556.0), SmileyPlace.Near(-100, 5000, 800, 600).Center(800, 600));
        var middle = SmileyPlace.Near(400, 300, 800, 600);
        Assert.Equal((400.0, 300.0), middle.Center(800, 600));
        Assert.Equal((500.0, 400.0), middle.Center(1000, 800));
    }

    [Fact]
    public void TheBadgeThatPutsTheSmileyBackIsAtItsBottomRightOnEitherSide()
    {
        foreach (var (x, y) in new[] { (100.0, 300.0), (700.0, 200.0) })
        {
            var place = SmileyPlace.Near(x, y, 800, 600);
            Assert.Equal((x + 22, y + 22), place.ResetCenter(800, 600));
        }
        // Inside the window by the margin, in its corner too.
        var (cornerX, cornerY) = SmileyPlace.Corner.ResetCenter(800, 600);
        Assert.True(cornerX + SmileyPlace.ResetSize / 2 <= 800);
        Assert.True(cornerY + SmileyPlace.ResetSize / 2 <= 600);
    }

    [Fact]
    public void TheDialogPutsTheMessageBesideTheScreenshotWhenItIsWide()
    {
        var wide = DialogLayout.Of(1440, 900, 1.6);
        Assert.True(wide.Wide);
        Assert.Equal(1080, wide.Card);
        Assert.InRange(wide.ScreenshotWidth / wide.ScreenshotHeight, 1.59, 1.61);
        Assert.False(DialogLayout.Of(700, 900, 1.6).Wide);
    }
}
