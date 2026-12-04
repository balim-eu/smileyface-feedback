namespace Smileyface.Feedback;

/// <summary>
/// Where the smiley is in a window: its center at <paramref name="X"/>, <paramref name="Y"/>, from 0 to 1 of the room
/// it has inside the margins, so it stays in its corner when the window changes size. The bottom right at first.
/// </summary>
public readonly record struct SmileyPlace(double X = 1, double Y = 1)
{
    /// <summary>The side of the smiley, the logo of smileyface.</summary>
    public const double Side = 48;

    [Obsolete("The smiley is the logo of smileyface, a square: Side.")]
    public const double Diameter = Side;

    public const double Margin = 20;

    public SmileyPlace() : this(1, 1)
    {
    }

    /// <summary>The bottom right corner, where the smiley starts.</summary>
    public static SmileyPlace Corner => new(1, 1);

    /// <summary>Whether it is out of its corner.</summary>
    public bool IsAway => this != Corner;

    /// <summary>The center of the smiley in a window of <paramref name="width"/> by <paramref name="height"/>.</summary>
    public (double X, double Y) Center(double width, double height)
    {
        var (left, top, roomWidth, roomHeight) = Room(width, height);
        return (left + X * roomWidth, top + Y * roomHeight);
    }

    /// <summary>
    /// The diameter of the button that puts the smiley back, a badge at its bottom right, and how far its center is
    /// right of and below the smiley's.
    /// </summary>
    public const double ResetSize = 24;
    public const double ResetOffset = 22;

    /// <summary>How far the badge reaches beyond the smiley's right and bottom edges.</summary>
    public const double ResetOverhang = ResetOffset + ResetSize / 2 - Side / 2;

    /// <summary>The center of the badge that puts it back, at its bottom right on either side of the window.</summary>
    public (double X, double Y) ResetCenter(double width, double height)
    {
        var (x, y) = Center(width, height);
        return (x + ResetOffset, y + ResetOffset);
    }

    /// <summary>The place with its center as near to <paramref name="x"/>, <paramref name="y"/> as the window lets it.</summary>
    public static SmileyPlace Near(double x, double y, double width, double height)
    {
        var (left, top, roomWidth, roomHeight) = Room(width, height);
        static double Part(double value, double start, double length) =>
            length <= 0 ? 0 : Math.Clamp((value - start) / length, 0, 1);
        return new SmileyPlace(Part(x, left, roomWidth), Part(y, top, roomHeight));
    }

    private static (double Left, double Top, double Width, double Height) Room(double width, double height)
    {
        const double inset = Margin + Side / 2;
        return (inset, inset, Math.Max(0, width - 2 * inset), Math.Max(0, height - 2 * inset));
    }
}

/// <summary>
/// The sizes of the dialog in a window of <c>width</c> by <c>height</c> for a screenshot of <c>ratio</c>: the
/// screenshot beside the message from a width of 760 on, the message as high as the screenshot there, the message
/// below it otherwise; as large as the window lets it be.
/// </summary>
public sealed record DialogLayout(double Card, bool Wide, double ScreenshotWidth, double ScreenshotHeight)
{
    public const double ComposerWidth = 340;
    public const double Padding = 24;

    /// <summary>The height of the message under the screenshot: three lines, and its foot.</summary>
    public const double NarrowComposerHeight = 3 * 22 + 6 + 36 + 22;

    /// <summary>The height of who sends it, above the message, and the gap to it.</summary>
    public const double AccountHeight = 36 + 12;

    /// <summary>
    /// The height of who sends it and the message beside the screenshot, as high as it, a few lines at least; of the
    /// message alone under it.
    /// </summary>
    public double ComposerHeight => Wide ? Math.Max(200, ScreenshotHeight) : NarrowComposerHeight;

    public static DialogLayout Of(double width, double height, double ratio)
    {
        var card = Math.Clamp(width - 64, 0, 1080);
        var wide = card >= 760;
        var room = Math.Clamp(height - 64, 0, 760);
        // The header, the inks, the footer, their gaps and the padding.
        const double chrome = 40 + 16 + 14 + 44 + 16 + 44 + 2 * Padding;
        var roomWidth = Math.Max(0, card - 2 * Padding - (wide ? 24 + ComposerWidth : 0));
        var roomHeight = Math.Max(0, room - chrome - (wide ? 0 : 14 + AccountHeight + NarrowComposerHeight));
        ratio = Math.Max(ratio, 0.01);
        var screenshotWidth = Math.Floor(Math.Min(roomWidth, roomHeight * ratio));
        return new DialogLayout(card, wide, screenshotWidth, Math.Floor(screenshotWidth / ratio));
    }
}
