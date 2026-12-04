using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Shapes;
using Windows.Foundation;
using Path = Microsoft.UI.Xaml.Shapes.Path;

namespace Smileyface.Feedback;

/// <summary>
/// The logo of smileyface, as smileyface-web and smileyface-app draw it: the winking face on a yellow square, its
/// corners rounded by 0.2237 of its side. Its face is in the logo's units, a square of 32 from 1 to 33: the left eye
/// open, the right one winking, the smile.
/// </summary>
internal static class Logo
{
    /// <summary>How round the square's corners are, of its side.</summary>
    public const double Corner = 0.2237;

    /// <summary>The square of the logo, <paramref name="side"/> wide, to fill.</summary>
    public static Rectangle Square(double side) => new()
    {
        Width = side,
        Height = side,
        RadiusX = side * Corner,
        RadiusY = side * Corner,
    };

    /// <summary>
    /// The face on a square of <paramref name="side"/> in <paramref name="ink"/>, and what closes its open eye: its
    /// ScaleY from 1, open, to 0, closed.
    /// </summary>
    public static (Canvas Face, ScaleTransform Blink) Face(double side, Brush ink)
    {
        var unit = side / 32;
        Point At(double u, double v) => new((u - 1) * unit, (v - 1) * unit);

        var face = new Canvas { Width = side, Height = side, IsHitTestVisible = false };
        var blink = new ScaleTransform { CenterY = 2 * unit };
        var eye = new Ellipse { Width = 4 * unit, Height = 4 * unit, Fill = ink, RenderTransform = blink };
        Canvas.SetLeft(eye, At(12, 14).X - 2 * unit);
        Canvas.SetTop(eye, At(12, 14).Y - 2 * unit);
        face.Children.Add(eye);

        // The wink and the smile.
        var strokes = new PathGeometry();
        foreach (var (start, first, second, end) in new[]
        {
            (At(20, 14.9), At(20.5, 12.3), At(23.5, 12.3), At(24, 14.9)),
            (At(10.5, 20.5), At(14, 24.5), At(20, 24.5), At(23.5, 20.5)),
        })
        {
            var figure = new PathFigure { StartPoint = start };
            figure.Segments.Add(new BezierSegment { Point1 = first, Point2 = second, Point3 = end });
            strokes.Figures.Add(figure);
        }
        face.Children.Add(new Path
        {
            Data = strokes,
            Stroke = ink,
            StrokeThickness = 2.2 * unit,
            StrokeStartLineCap = PenLineCap.Round,
            StrokeEndLineCap = PenLineCap.Round,
        });
        return (face, blink);
    }
}
