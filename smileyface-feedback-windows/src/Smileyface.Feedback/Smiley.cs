using Microsoft.UI.Dispatching;
using Microsoft.UI.Input;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Input;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Shapes;
using Windows.Foundation;
using Windows.System;
using Windows.UI.ViewManagement;
using DispatcherQueueTimer = Microsoft.UI.Dispatching.DispatcherQueueTimer;
using Path = Microsoft.UI.Xaml.Shapes.Path;

namespace Smileyface.Feedback;

/// <summary>
/// The yellow face with its eyes and smile, and around it a ring that pulses out of it, three sparkles that twinkle
/// one after the other and a blink, a round every 4.2 seconds. The tester drags it, and a click opens the feedback.
/// </summary>
internal sealed partial class Smiley : Grid
{
    private const double Radius = SmileyPlace.Diameter / 2;
    private static readonly TimeSpan _round = TimeSpan.FromSeconds(4.2);

    private readonly Ellipse _ring = new() { Width = SmileyPlace.Diameter, Height = SmileyPlace.Diameter };
    private readonly ScaleTransform _ringScale = new() { CenterX = Radius, CenterY = Radius };
    private readonly Ellipse _shadow = new() { Width = SmileyPlace.Diameter, Height = SmileyPlace.Diameter };
    private readonly Ellipse _face = new() { Width = SmileyPlace.Diameter, Height = SmileyPlace.Diameter };
    private readonly List<ScaleTransform> _eyes = [];
    private readonly Path _smile = new();
    private readonly (Path Path, CompositeTransform Transform, double X, double Y, double Length, double Start)[] _sparkles;
    private readonly ScaleTransform _lift = new() { CenterX = Radius, CenterY = Radius };
    private readonly DispatcherQueueTimer _timer;
    private readonly DateTime _start = DateTime.UtcNow;
    private Point? _pressed;
    private bool _dragging;

    public Smiley(SmileyfaceFeedbackTexts texts)
    {
        Width = SmileyPlace.Diameter;
        Height = SmileyPlace.Diameter;
        IsTabStop = true;
        UseSystemFocusVisuals = true;
        RenderTransform = _lift;
        ProtectedCursor = InputSystemCursor.Create(InputSystemCursorShape.Hand);
        Microsoft.UI.Xaml.Automation.AutomationProperties.SetName(this, texts.Open);

        _ring.RenderTransform = _ringScale;
        _ring.Stroke = Palette.Brush(Palette.Accent);
        _ring.StrokeThickness = 3;
        _ring.IsHitTestVisible = false;
        _shadow.Fill = Palette.Brush(Palette.Rgb(0x000000, 0x30));
        _shadow.RenderTransform = new TranslateTransform { Y = 2 };
        _shadow.IsHitTestVisible = false;
        _face.Fill = Palette.Brush(Palette.Accent);
        _face.Stroke = Palette.Brush(Palette.OnAccent);
        _face.StrokeThickness = 2;
        Children.Add(_ring);
        Children.Add(_shadow);
        Children.Add(_face);

        var features = new Canvas { IsHitTestVisible = false };
        foreach (var side in new[] { -1, 1 })
        {
            var blink = new ScaleTransform { CenterY = Radius * 0.15 };
            _eyes.Add(blink);
            var eye = new Ellipse
            {
                Width = Radius * 0.18,
                Height = Radius * 0.3,
                Fill = Palette.Brush(Palette.OnAccent),
                RenderTransform = blink,
            };
            Canvas.SetLeft(eye, Radius + side * Radius * 0.32 - Radius * 0.09);
            Canvas.SetTop(eye, Radius * 0.65);
            features.Children.Add(eye);
        }
        var smile = new PathFigure { StartPoint = Point(0.2 * Math.PI) };
        smile.Segments.Add(new ArcSegment
        {
            Point = Point(0.8 * Math.PI),
            Size = new Size(Radius * 0.52, Radius * 0.52),
            SweepDirection = SweepDirection.Clockwise,
        });
        _smile.Data = new PathGeometry { Figures = { smile } };
        _smile.Stroke = Palette.Brush(Palette.OnAccent);
        _smile.StrokeThickness = Radius * 0.12;
        _smile.StrokeStartLineCap = PenLineCap.Round;
        _smile.StrokeEndLineCap = PenLineCap.Round;
        features.Children.Add(_smile);
        Children.Add(features);

        _sparkles =
        [
            Sparkle(features, Radius * 0.95, -Radius * 0.95, Radius * 0.36, 0.18),
            Sparkle(features, Radius * 1.32, -Radius * 0.25, Radius * 0.22, 0.3),
            Sparkle(features, -Radius * 1.05, -Radius * 0.8, Radius * 0.26, 0.42),
        ];

        _timer = DispatcherQueue.CreateTimer();
        _timer.Interval = TimeSpan.FromMilliseconds(33);
        _timer.Tick += (_, _) => Animate();
        Loaded += (_, _) =>
        {
            if (new UISettings().AnimationsEnabled)
            {
                _timer.Start();
            }
            Animate();
        };
        Unloaded += (_, _) => _timer.Stop();

        PointerEntered += (_, _) => Lift(1.06);
        PointerExited += (_, _) => Lift(_dragging ? 1.12 : 1);
        PointerPressed += OnPressed;
        PointerMoved += OnMoved;
        PointerReleased += OnReleased;
        PointerCaptureLost += (_, _) => Release();
        KeyDown += (_, e) =>
        {
            if (e.Key is VirtualKey.Enter or VirtualKey.Space)
            {
                e.Handled = true;
                Opened?.Invoke();
            }
        };
        GotFocus += (_, _) => Hovered?.Invoke(true);
        LostFocus += (_, _) => Hovered?.Invoke(false);
    }

    /// <summary>The tester clicked it, or pressed Enter or Space on it.</summary>
    public event Action? Opened;

    /// <summary>The tester dragged it, its center to this point of the window.</summary>
    public event Action<Point>? Moved;

    /// <summary>The tester let it go after dragging it.</summary>
    public event Action? Dropped;

    /// <summary>The pointer or the focus came to it, or left it.</summary>
    public event Action<bool>? Hovered;

    /// <summary>The window, which the smiley moves in.</summary>
    public UIElement? Window { get; set; }

    private static Point Point(double angle) =>
        new(Radius + Math.Cos(angle) * Radius * 0.52, Radius * 0.95 + Math.Sin(angle) * Radius * 0.52);

    private static (Path, CompositeTransform, double, double, double, double) Sparkle(
        Canvas canvas, double x, double y, double length, double start)
    {
        var figure = new PathFigure { StartPoint = new Point(0, -1), IsClosed = true };
        for (var i = 1; i <= 4; i++)
        {
            var angle = i * Math.PI / 2 - Math.PI / 2;
            figure.Segments.Add(new QuadraticBezierSegment
            {
                Point1 = new Point(0, 0),
                Point2 = new Point(Math.Cos(angle), Math.Sin(angle)),
            });
        }
        var transform = new CompositeTransform();
        var path = new Path
        {
            Data = new PathGeometry { Figures = { figure } },
            Fill = Palette.Brush(Palette.Accent),
            Stroke = Palette.Brush(Palette.OnAccent),
            StrokeThickness = 1.2 / length,
            StrokeLineJoin = PenLineJoin.Round,
            RenderTransform = transform,
            Opacity = 0,
        };
        Canvas.SetLeft(path, Radius + x);
        Canvas.SetTop(path, Radius + y);
        canvas.Children.Add(path);
        return (path, transform, x, y, length, start);
    }

    /// <summary>From 0 to 1 and back to 0 while <paramref name="phase"/> is from <paramref name="start"/> to <paramref name="end"/>.</summary>
    private static double Swell(double phase, double start, double end) =>
        phase < start || phase > end ? 0 : Math.Sin((phase - start) / (end - start) * Math.PI);

    private void Animate()
    {
        var phase = (DateTime.UtcNow - _start).TotalSeconds % _round.TotalSeconds / _round.TotalSeconds;
        var t = phase / 0.5;
        if (t is > 0 and < 1)
        {
            var eased = 1 - Math.Pow(1 - t, 3);
            _ringScale.ScaleX = _ringScale.ScaleY = 1 + 0.6 * eased;
            _ring.Opacity = 0.55 * (1 - t);
            _ring.StrokeThickness = (3 * (1 - t) + 0.5) / _ringScale.ScaleX;
        }
        else
        {
            _ring.Opacity = 0;
        }
        foreach (var eye in _eyes)
        {
            eye.ScaleY = 1 - 0.85 * Swell(phase, 0.78, 0.84);
        }
        foreach (var (path, transform, _, _, length, start) in _sparkles)
        {
            var swell = Swell(phase, start, start + 0.22);
            path.Opacity = swell > 0 ? 1 : 0;
            transform.ScaleX = transform.ScaleY = Math.Max(0.001, length * swell);
            transform.Rotation = swell * 30;
        }
    }

    private void Lift(double scale) => _lift.ScaleX = _lift.ScaleY = scale;

    private void OnPressed(object sender, PointerRoutedEventArgs e)
    {
        if (Window is null)
        {
            return;
        }
        _pressed = e.GetCurrentPoint(this).Position;
        _dragging = false;
        CapturePointer(e.Pointer);
        e.Handled = true;
    }

    private void OnMoved(object sender, PointerRoutedEventArgs e)
    {
        if (_pressed is not { } grab || Window is null)
        {
            return;
        }
        var here = e.GetCurrentPoint(this).Position;
        if (!_dragging && Math.Abs(here.X - grab.X) + Math.Abs(here.Y - grab.Y) > 3)
        {
            _dragging = true;
            Lift(1.12);
            Hovered?.Invoke(false);
        }
        if (_dragging)
        {
            var at = e.GetCurrentPoint(Window).Position;
            Moved?.Invoke(new Point(at.X - grab.X + Radius, at.Y - grab.Y + Radius));
        }
        e.Handled = true;
    }

    private void OnReleased(object sender, PointerRoutedEventArgs e)
    {
        var clicked = _pressed is not null && !_dragging;
        var dropped = _pressed is not null && _dragging;
        ReleasePointerCapture(e.Pointer);
        Release();
        e.Handled = true;
        if (clicked)
        {
            Opened?.Invoke();
        }
        else if (dropped)
        {
            Dropped?.Invoke();
        }
    }

    private void Release()
    {
        _pressed = null;
        _dragging = false;
        Lift(1);
    }
}
