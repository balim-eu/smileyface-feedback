using System.Buffers.Binary;
using System.IO.Compression;

namespace Smileyface.Feedback;

/// <summary>The inks to draw on the screenshot with, the first by default, as 0xRRGGBB.</summary>
public enum Ink : uint
{
    Red = 0xEF4444,
    Yellow = 0xFFC93C,
    Blue = 0x3B82F6,
    White = 0xFFFFFF,
    Black = 0x141414,
}

/// <summary>A line drawn on the screenshot, each point from 0 to 1 of its width and height, from the top left.</summary>
public sealed record Stroke(Ink Ink, IReadOnlyList<(double X, double Y)> Points)
{
    /// <summary>The width of a line on a screenshot of <paramref name="width"/> by <paramref name="height"/>.</summary>
    public static double Width(double width, double height) => Math.Min(width, height) * 0.016;

    /// <summary>
    /// The line on a screenshot of <paramref name="width"/> by <paramref name="height"/>: its first point, then a
    /// quadratic curve through the middles of the others to the last, as the control point and the end of each.
    /// </summary>
    public IReadOnlyList<(double X, double Y, double ToX, double ToY)> Curves(double width, double height)
    {
        var points = Points.Select(p => (X: p.X * width, Y: p.Y * height)).ToList();
        var curves = new List<(double, double, double, double)>();
        for (var i = 1; i < points.Count - 1; i++)
        {
            var next = points[i + 1];
            curves.Add((points[i].X, points[i].Y, (points[i].X + next.X) / 2, (points[i].Y + next.Y) / 2));
        }
        if (points.Count > 1)
        {
            var last = points[^1];
            curves.Add((last.X, last.Y, last.X, last.Y));
        }
        return curves;
    }
}

/// <summary>The screenshot with its lines on it, as a PNG.</summary>
public static class FeedbackImage
{
    /// <summary>
    /// The PNG of the screenshot <paramref name="bgra"/>, <paramref name="width"/> by <paramref name="height"/> pixels
    /// of premultiplied BGRA as WinUI renders them, with <paramref name="strokes"/> on it.
    /// </summary>
    public static byte[] Png(byte[] bgra, int width, int height, IReadOnlyList<Stroke> strokes)
    {
        ArgumentOutOfRangeException.ThrowIfLessThan(bgra.Length, width * height * 4);
        var rgb = new byte[width * height * 3];
        for (var i = 0; i < width * height; i++)
        {
            int alpha = bgra[i * 4 + 3];
            // On an opaque background, as the window shows it.
            rgb[i * 3] = Blend(bgra[i * 4 + 2], alpha);
            rgb[i * 3 + 1] = Blend(bgra[i * 4 + 1], alpha);
            rgb[i * 3 + 2] = Blend(bgra[i * 4], alpha);
        }
        foreach (var stroke in strokes)
        {
            Draw(rgb, width, height, stroke);
        }
        return Encode(rgb, width, height);
    }

    /// <summary>A premultiplied channel over white.</summary>
    private static byte Blend(int channel, int alpha) => (byte)Math.Min(255, channel + 255 - alpha);

    /// <summary>Draws <paramref name="stroke"/> into <paramref name="rgb"/>, smooth at its edges.</summary>
    private static void Draw(byte[] rgb, int width, int height, Stroke stroke)
    {
        if (stroke.Points.Count == 0)
        {
            return;
        }
        var radius = Stroke.Width(width, height) / 2;
        var first = (X: stroke.Points[0].X * width, Y: stroke.Points[0].Y * height);
        var segments = new List<((double X, double Y) From, (double X, double Y) To)>();
        var at = first;
        foreach (var (cx, cy, tx, ty) in stroke.Curves(width, height))
        {
            var length = Math.Abs(cx - at.X) + Math.Abs(cy - at.Y) + Math.Abs(tx - cx) + Math.Abs(ty - cy);
            var steps = Math.Max(1, (int)(length / 2));
            for (var step = 1; step <= steps; step++)
            {
                var t = step / (double)steps;
                var u = 1 - t;
                var point = (X: u * u * at.X + 2 * u * t * cx + t * t * tx, Y: u * u * at.Y + 2 * u * t * cy + t * t * ty);
                segments.Add((at, point));
                at = point;
            }
        }
        if (segments.Count == 0)
        {
            segments.Add((first, first));
        }
        var left = Math.Max(0, (int)Math.Floor(segments.Min(s => Math.Min(s.From.X, s.To.X)) - radius - 1));
        var top = Math.Max(0, (int)Math.Floor(segments.Min(s => Math.Min(s.From.Y, s.To.Y)) - radius - 1));
        var right = Math.Min(width - 1, (int)Math.Ceiling(segments.Max(s => Math.Max(s.From.X, s.To.X)) + radius + 1));
        var bottom = Math.Min(height - 1, (int)Math.Ceiling(segments.Max(s => Math.Max(s.From.Y, s.To.Y)) + radius + 1));
        if (left > right || top > bottom)
        {
            return;
        }
        // The coverage of each pixel by the line, the most of any segment, so the joints are no darker.
        var columns = right - left + 1;
        var coverage = new double[columns * (bottom - top + 1)];
        foreach (var (from, to) in segments)
        {
            var x0 = Math.Max(left, (int)Math.Floor(Math.Min(from.X, to.X) - radius - 1));
            var x1 = Math.Min(right, (int)Math.Ceiling(Math.Max(from.X, to.X) + radius + 1));
            var y0 = Math.Max(top, (int)Math.Floor(Math.Min(from.Y, to.Y) - radius - 1));
            var y1 = Math.Min(bottom, (int)Math.Ceiling(Math.Max(from.Y, to.Y) + radius + 1));
            for (var y = y0; y <= y1; y++)
            {
                for (var x = x0; x <= x1; x++)
                {
                    var distance = Distance((x + 0.5, y + 0.5), from, to);
                    var value = Math.Clamp(radius + 0.5 - distance, 0, 1);
                    var index = (y - top) * columns + x - left;
                    if (value > coverage[index])
                    {
                        coverage[index] = value;
                    }
                }
            }
        }
        var color = (uint)stroke.Ink;
        var (red, green, blue) = ((byte)(color >> 16), (byte)(color >> 8), (byte)color);
        for (var y = top; y <= bottom; y++)
        {
            for (var x = left; x <= right; x++)
            {
                var value = coverage[(y - top) * columns + x - left];
                if (value <= 0)
                {
                    continue;
                }
                var i = (y * width + x) * 3;
                rgb[i] = (byte)Math.Round(rgb[i] + (red - rgb[i]) * value);
                rgb[i + 1] = (byte)Math.Round(rgb[i + 1] + (green - rgb[i + 1]) * value);
                rgb[i + 2] = (byte)Math.Round(rgb[i + 2] + (blue - rgb[i + 2]) * value);
            }
        }
    }

    /// <summary>The distance of <paramref name="point"/> from the segment <paramref name="a"/> to <paramref name="b"/>.</summary>
    private static double Distance((double X, double Y) point, (double X, double Y) a, (double X, double Y) b)
    {
        var (dx, dy) = (b.X - a.X, b.Y - a.Y);
        var length = dx * dx + dy * dy;
        var t = length == 0 ? 0 : Math.Clamp(((point.X - a.X) * dx + (point.Y - a.Y) * dy) / length, 0, 1);
        var (nx, ny) = (a.X + t * dx - point.X, a.Y + t * dy - point.Y);
        return Math.Sqrt(nx * nx + ny * ny);
    }

    /// <summary>The PNG of <paramref name="rgb"/>, 8 bits per channel without alpha.</summary>
    internal static byte[] Encode(byte[] rgb, int width, int height)
    {
        using var png = new MemoryStream();
        png.Write([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
        var header = new byte[13];
        BinaryPrimitives.WriteInt32BigEndian(header, width);
        BinaryPrimitives.WriteInt32BigEndian(header.AsSpan(4), height);
        header[8] = 8;
        header[9] = 2;
        Chunk(png, "IHDR", header);
        using (var data = new MemoryStream())
        {
            using (var zlib = new ZLibStream(data, CompressionLevel.Fastest, leaveOpen: true))
            {
                for (var y = 0; y < height; y++)
                {
                    zlib.WriteByte(0);
                    zlib.Write(rgb, y * width * 3, width * 3);
                }
            }
            Chunk(png, "IDAT", data.ToArray());
        }
        Chunk(png, "IEND", []);
        return png.ToArray();
    }

    private static void Chunk(Stream png, string type, byte[] data)
    {
        Span<byte> number = stackalloc byte[4];
        BinaryPrimitives.WriteInt32BigEndian(number, data.Length);
        png.Write(number);
        var typed = new byte[4 + data.Length];
        System.Text.Encoding.ASCII.GetBytes(type, typed);
        data.CopyTo(typed, 4);
        png.Write(typed);
        BinaryPrimitives.WriteUInt32BigEndian(number, Crc(typed));
        png.Write(number);
    }

    private static readonly uint[] _crcTable = Enumerable.Range(0, 256).Select(n =>
    {
        var c = (uint)n;
        for (var k = 0; k < 8; k++)
        {
            c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
        }
        return c;
    }).ToArray();

    private static uint Crc(byte[] bytes)
    {
        var crc = 0xFFFFFFFF;
        foreach (var b in bytes)
        {
            crc = _crcTable[(crc ^ b) & 0xFF] ^ (crc >> 8);
        }
        return crc ^ 0xFFFFFFFF;
    }
}
