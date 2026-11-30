using System.Runtime.InteropServices.WindowsRuntime;
using Microsoft.UI.Input;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Input;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Animation;
using Microsoft.UI.Xaml.Media.Imaging;
using Microsoft.UI.Xaml.Shapes;
using Windows.Foundation;
using Windows.System;
using Windows.UI.Core;
using Path = Microsoft.UI.Xaml.Shapes.Path;

namespace Smileyface.Feedback;

/// <summary>
/// The feedback in a dialog in the middle of the window: the screenshot zooms from the window into it to be drawn on,
/// beside or under the message, with Cancel and Send at the bottom. Escape and a click beside it close it, Ctrl+Enter
/// sends.
/// </summary>
internal sealed partial class FeedbackDialog : Grid
{
    private static readonly Duration _opening = TimeSpan.FromMilliseconds(350);
    private static readonly Duration _shutting = TimeSpan.FromMilliseconds(250);

    private readonly byte[] _pixels;
    private readonly int _width;
    private readonly int _height;
    private readonly Palette _palette;
    private readonly SmileyfaceFeedbackTexts _texts;
    private readonly Func<string, byte[], Task<bool>> _deliver;
    private readonly Dictation _dictation = new();
    private readonly List<Stroke> _strokes = [];
    private readonly Style _buttons = Buttons.Style();

    private readonly Rectangle _barrier = new() { Opacity = 0 };
    private readonly Grid _card = new()
    {
        HorizontalAlignment = HorizontalAlignment.Center,
        VerticalAlignment = VerticalAlignment.Center,
    };
    private readonly Border _surface = new() { CornerRadius = new CornerRadius(28), BorderThickness = new Thickness(1), Opacity = 0 };
    private readonly Grid _body = new() { ColumnSpacing = 24, RowSpacing = 14 };
    private readonly StackPanel _left = new() { Spacing = 14 };
    private readonly Grid _shot = new() { RenderTransformOrigin = new Point(0, 0) };
    private readonly CompositeTransform _zoom = new();
    private readonly Canvas _lines = new();
    private readonly Border _hint = new() { CornerRadius = new CornerRadius(999), Padding = new Thickness(12, 4, 12, 4) };
    /// <summary>Who sends it above the message, beside the screenshot as high as it.</summary>
    private readonly Grid _side = new() { RowSpacing = 12 };
    private readonly Border _composer = new()
    {
        CornerRadius = new CornerRadius(18),
        BorderThickness = new Thickness(1),
        Padding = new Thickness(16, 14, 8, 8),
    };
    private readonly TextBlock _note = new()
    {
        FontSize = 13,
        TextWrapping = TextWrapping.Wrap,
        VerticalAlignment = VerticalAlignment.Center,
    };
    private readonly TextBox _message = new();
    private readonly Button _mic;
    private readonly FontIcon _micIcon = new() { FontSize = 17 };
    private readonly Button _undo;
    private readonly Button _cancel;
    private readonly Button _close;
    private readonly Button _send;
    private readonly List<(Ink Ink, Ellipse Ring)> _inks = [];
    private readonly List<UIElement> _chrome = [];

    private Ink _ink = Ink.Red;
    private List<(double X, double Y)>? _drawing;
    private bool _sending;
    private bool _failed;
    private bool _closing;

    public FeedbackDialog(
        byte[] pixels,
        int width,
        int height,
        Palette palette,
        SmileyfaceFeedbackTexts texts,
        UIElement account,
        Func<string, byte[], Task<bool>> deliver)
    {
        _pixels = pixels;
        _width = width;
        _height = height;
        _palette = palette;
        _texts = texts;
        _deliver = deliver;

        _barrier.Fill = Palette.Brush(palette.Barrier);
        _barrier.Tapped += (_, _) => Close();
        Children.Add(_barrier);

        _surface.Background = Palette.Brush(palette.Surface);
        _surface.BorderBrush = Palette.Brush(palette.Line);
        _surface.Shadow = new ThemeShadow();
        _surface.Translation = new System.Numerics.Vector3(0, 0, 32);
        _card.Children.Add(_surface);

        var content = new Grid { Padding = new Thickness(DialogLayout.Padding), RowSpacing = 16 };
        content.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        content.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        content.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });

        _close = Buttons.Make(_buttons, new FontIcon { Glyph = "", FontSize = 14 }, texts.Close);
        _close.Width = _close.Height = 32;
        _close.CornerRadius = new CornerRadius(8);
        _close.Foreground = Palette.Brush(palette.Muted);
        _close.Click += (_, _) => Close();
        var header = new Grid { Height = 40 };
        header.Children.Add(new TextBlock
        {
            Text = texts.Title,
            FontFamily = Fonts.Heading,
            FontSize = 24,
            FontWeight = FontWeights.Bold,
            Foreground = Palette.Brush(palette.Text),
            VerticalAlignment = VerticalAlignment.Center,
        });
        _close.HorizontalAlignment = HorizontalAlignment.Right;
        header.Children.Add(_close);
        content.Children.Add(Chrome(header));

        // The screenshot to draw on, with the hint until there is a line.
        var bitmap = new WriteableBitmap(width, height);
        using (var stream = bitmap.PixelBuffer.AsStream())
        {
            stream.Write(pixels, 0, Math.Min(pixels.Length, width * height * 4));
        }
        bitmap.Invalidate();
        _shot.RenderTransform = _zoom;
        _shot.CornerRadius = new CornerRadius(14);
        _shot.BorderThickness = new Thickness(1);
        _shot.BorderBrush = Palette.Brush(palette.Line);
        _shot.Children.Add(new Image { Source = bitmap, Stretch = Stretch.Fill });
        _lines.Background = Palette.Brush(Microsoft.UI.Colors.Transparent);
        _lines.PointerPressed += OnDrawStart;
        _lines.PointerMoved += OnDraw;
        _lines.PointerReleased += (_, _) => _drawing = null;
        _lines.PointerCaptureLost += (_, _) => _drawing = null;
        _shot.Children.Add(_lines);
        _hint.Background = Palette.Brush(WithAlpha(palette.Text, 0xD9));
        _hint.Child = new TextBlock
        {
            Text = texts.Hint,
            FontFamily = Fonts.Text,
            FontSize = 12,
            FontWeight = FontWeights.SemiBold,
            Foreground = Palette.Brush(palette.Background),
        };
        _hint.HorizontalAlignment = HorizontalAlignment.Center;
        _hint.VerticalAlignment = VerticalAlignment.Bottom;
        _hint.Margin = new Thickness(0, 0, 0, 12);
        _hint.IsHitTestVisible = false;
        _shot.Children.Add(_hint);
        _left.Children.Add(_shot);

        _undo = TextButton(texts.Undo);
        _undo.Click += (_, _) =>
        {
            if (_strokes.Count > 0)
            {
                _strokes.RemoveAt(_strokes.Count - 1);
                Redraw();
            }
        };
        _left.Children.Add(Chrome(Tools()));
        _body.Children.Add(_left);

        // The message, typed or dictated, in a field with what went wrong or that it listens and the microphone at its
        // foot: beside the screenshot as high as it, under it a few lines.
        _note.Visibility = Visibility.Collapsed;
        _note.FontFamily = Fonts.Text;
        _note.FontWeight = FontWeights.Medium;
        Restyle(_message);
        _mic = Buttons.Make(_buttons, _micIcon, texts.Dictate);
        _mic.Width = _mic.Height = 36;
        _mic.CornerRadius = new CornerRadius(18);
        _mic.Click += (_, _) => _ = DictateAsync();
        var bar = new Grid { ColumnSpacing = 8, Margin = new Thickness(0, 6, 0, 0) };
        bar.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        bar.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        bar.Children.Add(_note);
        SetColumn(_mic, 1);
        bar.Children.Add(_mic);
        var field = new Grid();
        field.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        field.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        field.Children.Add(_message);
        SetRow(bar, 1);
        field.Children.Add(bar);
        _composer.Child = field;
        _composer.Background = Palette.Brush(palette.Background);
        _composer.BorderBrush = Palette.Brush(palette.Line);
        _message.GotFocus += (_, _) =>
        {
            _composer.BorderBrush = Palette.Brush(_palette.Focus);
            _composer.BorderThickness = new Thickness(2);
        };
        _message.LostFocus += (_, _) =>
        {
            _composer.BorderBrush = Palette.Brush(_palette.Line);
            _composer.BorderThickness = new Thickness(1);
        };
        _side.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
        _side.RowDefinitions.Add(new RowDefinition { Height = new GridLength(1, GridUnitType.Star) });
        _side.Children.Add(account);
        SetRow(_composer, 1);
        _side.Children.Add(_composer);
        _body.Children.Add(Chrome(_side));
        SetRow(_body, 1);
        content.Children.Add(_body);

        _cancel = TextButton(texts.Cancel);
        _cancel.Click += (_, _) => Close();
        _send = Buttons.Make(_buttons, texts.Send);
        _send.Background = Palette.Brush(Palette.Accent);
        _send.Foreground = Palette.Brush(Palette.OnAccent);
        _send.BorderBrush = Palette.Brush(palette.Dark ? Palette.Accent : palette.Text);
        _send.BorderThickness = new Thickness(2);
        _send.CornerRadius = new CornerRadius(999);
        _send.Padding = new Thickness(16, 7, 16, 7);
        _send.FontFamily = Fonts.Text;
        _send.FontSize = 15;
        _send.FontWeight = FontWeights.Bold;
        _send.Click += (_, _) => _ = SendAsync();
        var footer = new Grid { Height = 44, ColumnSpacing = 8 };
        footer.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        footer.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        footer.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        footer.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        footer.Children.Add(Keycaps("Ctrl", "Enter"));
        SetColumn(_cancel, 2);
        footer.Children.Add(_cancel);
        SetColumn(_send, 3);
        _send.VerticalAlignment = _cancel.VerticalAlignment = VerticalAlignment.Center;
        footer.Children.Add(_send);
        SetRow(footer, 2);
        content.Children.Add(Chrome(footer));
        _card.Children.Add(content);
        Children.Add(_card);

        _message.TextChanged += (_, _) => Update();
        _dictation.Changed += Update;
        PreviewKeyDown += OnKey;
        SizeChanged += (_, _) => Lay();
        Loaded += (_, _) => Open();
        Update();
    }

    /// <summary>The dialog is gone, zoomed back out into the window.</summary>
    public event Action? Closed;

    private bool CanSend => !_sending && !_dictation.Listening && _message.Text.Trim().Length > 0;

    private static Windows.UI.Color WithAlpha(Windows.UI.Color color, byte alpha) =>
        Windows.UI.Color.FromArgb(alpha, color.R, color.G, color.B);

    private T Chrome<T>(T element)
        where T : UIElement
    {
        element.Opacity = 0;
        _chrome.Add(element);
        return element;
    }

    private Button TextButton(string text)
    {
        var button = Buttons.Make(_buttons, text);
        button.Padding = new Thickness(12, 10, 12, 10);
        button.CornerRadius = new CornerRadius(10);
        button.FontFamily = Fonts.Text;
        button.FontSize = 16;
        button.FontWeight = FontWeights.Medium;
        button.Foreground = Palette.Brush(_palette.Text);
        return button;
    }

    /// <summary>The inks to draw with and Undo, on a pill.</summary>
    private Border Tools()
    {
        var tools = new StackPanel { Orientation = Orientation.Horizontal, Spacing = 2 };
        foreach (var ink in Enum.GetValues<Ink>())
        {
            var ring = new Ellipse { Width = 30, Height = 30, StrokeThickness = 2 };
            var dot = new Ellipse
            {
                Width = 24,
                Height = 24,
                Fill = Palette.Brush(Palette.Rgb((uint)ink)),
                Stroke = Palette.Brush(_palette.Line),
                StrokeThickness = 1,
            };
            var face = new Grid { Width = 40, Height = 40 };
            face.Children.Add(ring);
            face.Children.Add(dot);
            var button = Buttons.Make(_buttons, face, ink.ToString());
            button.CornerRadius = new CornerRadius(20);
            button.Click += (_, _) =>
            {
                _ink = ink;
                Update();
            };
            _inks.Add((ink, ring));
            tools.Children.Add(button);
        }
        tools.Children.Add(new Rectangle
        {
            Width = 1,
            Height = 24,
            Margin = new Thickness(6, 0, 6, 0),
            Fill = Palette.Brush(_palette.Line),
        });
        tools.Children.Add(_undo);
        return new Border
        {
            Child = tools,
            HorizontalAlignment = HorizontalAlignment.Center,
            Padding = new Thickness(6, 2, 6, 2),
            CornerRadius = new CornerRadius(999),
            Background = Palette.Brush(_palette.Surface),
            BorderBrush = Palette.Brush(_palette.Line),
            BorderThickness = new Thickness(1),
        };
    }

    /// <summary>The keys that send, as keycaps.</summary>
    private StackPanel Keycaps(params string[] keys)
    {
        var caps = new StackPanel
        {
            Orientation = Orientation.Horizontal,
            Spacing = 4,
            VerticalAlignment = VerticalAlignment.Center,
        };
        Microsoft.UI.Xaml.Automation.AutomationProperties.SetAccessibilityView(
            caps, Microsoft.UI.Xaml.Automation.Peers.AccessibilityView.Raw);
        foreach (var key in keys)
        {
            caps.Children.Add(new Border
            {
                MinWidth = 26,
                Padding = new Thickness(7, 3, 7, 3),
                CornerRadius = new CornerRadius(7),
                Background = Palette.Brush(_palette.Background),
                BorderBrush = Palette.Brush(_palette.Line),
                BorderThickness = new Thickness(1),
                Child = new TextBlock
                {
                    Text = key,
                    FontFamily = Fonts.Text,
                    FontSize = 12,
                    FontWeight = FontWeights.SemiBold,
                    Foreground = Palette.Brush(_palette.Muted),
                    HorizontalAlignment = HorizontalAlignment.Center,
                },
            });
        }
        return caps;
    }

    /// <summary>
    /// The message in the look of the feedback, over the theme of WinUI: without a box of its own, the field around
    /// it is its box.
    /// </summary>
    private void Restyle(TextBox box)
    {
        box.AcceptsReturn = true;
        box.TextWrapping = TextWrapping.Wrap;
        box.PlaceholderText = _texts.Message;
        box.FontFamily = Fonts.Text;
        box.FontSize = 16;
        box.Padding = new Thickness(0, 0, 8, 0);
        box.BorderThickness = new Thickness(0);
        box.IsSpellCheckEnabled = true;
        ScrollViewer.SetVerticalScrollBarVisibility(box, ScrollBarVisibility.Auto);
        var resources = box.Resources;
        foreach (var state in new[] { "", "PointerOver", "Focused" })
        {
            resources[$"TextControlBackground{state}"] = Palette.Brush(Microsoft.UI.Colors.Transparent);
            resources[$"TextControlForeground{state}"] = Palette.Brush(_palette.Text);
            resources[$"TextControlPlaceholderForeground{state}"] = Palette.Brush(_palette.Muted);
            resources[$"TextControlBorderBrush{state}"] = Palette.Brush(Microsoft.UI.Colors.Transparent);
        }
        resources["TextControlBorderThemeThicknessFocused"] = new Thickness(0);
        resources["TextControlSelectionHighlightColor"] = Palette.Brush(WithAlpha(Palette.Accent, 0x73));
    }

    /// <summary>Sizes the card and the screenshot for the window: the message beside it when it is wide.</summary>
    private void Lay()
    {
        var layout = DialogLayout.Of(ActualWidth, ActualHeight, _width / (double)_height);
        _card.Width = layout.Card;
        _shot.Width = layout.ScreenshotWidth;
        _shot.Height = layout.ScreenshotHeight;
        _body.ColumnDefinitions.Clear();
        _body.RowDefinitions.Clear();
        if (layout.Wide)
        {
            _body.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
            _body.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(DialogLayout.ComposerWidth) });
            SetColumn(_side, 1);
            SetRow(_side, 0);
            // Who sends it and the message, as high as the screenshot.
            _side.Height = layout.ComposerHeight;
            _composer.Height = double.NaN;
        }
        else
        {
            _body.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            _body.RowDefinitions.Add(new RowDefinition { Height = GridLength.Auto });
            SetColumn(_side, 0);
            SetRow(_side, 1);
            _side.Height = double.NaN;
            _composer.Height = layout.ComposerHeight;
        }
        Redraw();
    }

    /// <summary>Zooms the screenshot from the whole window into its place and fades the dialog in.</summary>
    private void Open()
    {
        Lay();
        UpdateLayout();
        var at = _shot.TransformToVisual(this).TransformPoint(new Point(0, 0));
        _zoom.TranslateX = -at.X;
        _zoom.TranslateY = -at.Y;
        _zoom.ScaleX = ActualWidth / Math.Max(1, _shot.ActualWidth);
        _zoom.ScaleY = ActualHeight / Math.Max(1, _shot.ActualHeight);
        Animate(1, _opening, () => _message.Focus(FocusState.Programmatic));
    }

    private void Close()
    {
        if (_sending || _closing)
        {
            return;
        }
        _closing = true;
        _ = _dictation.StopAsync();
        var at = _shot.TransformToVisual(this).TransformPoint(new Point(0, 0));
        var to = (X: -at.X, Y: -at.Y, ScaleX: ActualWidth / Math.Max(1, _shot.ActualWidth),
            ScaleY: ActualHeight / Math.Max(1, _shot.ActualHeight));
        Animate(0, _shutting, () => Closed?.Invoke(), to);
    }

    /// <summary>
    /// Animates the dialog to shown, 1, or hidden, 0: the barrier and the chrome fade, the screenshot zooms to its
    /// place, or to <paramref name="window"/>, the whole window.
    /// </summary>
    private void Animate(
        double shown,
        Duration duration,
        Action done,
        (double X, double Y, double ScaleX, double ScaleY)? window = null)
    {
        var story = new Storyboard();
        var ease = new CubicEase { EasingMode = shown > 0 ? EasingMode.EaseOut : EasingMode.EaseIn };
        void To(DependencyObject target, string property, double value)
        {
            var animation = new DoubleAnimation { To = value, Duration = duration, EasingFunction = ease };
            Storyboard.SetTarget(animation, target);
            Storyboard.SetTargetProperty(animation, property);
            story.Children.Add(animation);
        }
        To(_barrier, nameof(Opacity), shown);
        To(_surface, nameof(Opacity), shown);
        foreach (var element in _chrome)
        {
            To(element, nameof(Opacity), shown);
        }
        To(_zoom, nameof(CompositeTransform.TranslateX), window?.X ?? 0);
        To(_zoom, nameof(CompositeTransform.TranslateY), window?.Y ?? 0);
        To(_zoom, nameof(CompositeTransform.ScaleX), window?.ScaleX ?? 1);
        To(_zoom, nameof(CompositeTransform.ScaleY), window?.ScaleY ?? 1);
        story.Completed += (_, _) => done();
        story.Begin();
    }

    private void OnKey(object sender, KeyRoutedEventArgs e)
    {
        if (e.Key == VirtualKey.Escape)
        {
            e.Handled = true;
            Close();
        }
        else if (e.Key == VirtualKey.Enter &&
            InputKeyboardSource.GetKeyStateForCurrentThread(VirtualKey.Control).HasFlag(CoreVirtualKeyStates.Down))
        {
            e.Handled = true;
            _ = SendAsync();
        }
    }

    private (double X, double Y) At(PointerRoutedEventArgs e)
    {
        var point = e.GetCurrentPoint(_lines).Position;
        return (point.X / Math.Max(1, _lines.ActualWidth), point.Y / Math.Max(1, _lines.ActualHeight));
    }

    private void OnDrawStart(object sender, PointerRoutedEventArgs e)
    {
        if (_sending)
        {
            return;
        }
        _lines.CapturePointer(e.Pointer);
        _drawing = [At(e)];
        _strokes.Add(new Stroke(_ink, _drawing));
        Redraw();
        e.Handled = true;
    }

    private void OnDraw(object sender, PointerRoutedEventArgs e)
    {
        if (_drawing is null)
        {
            return;
        }
        _drawing.Add(At(e));
        _lines.Children[^1] = Line(_strokes[^1]);
        e.Handled = true;
    }

    private void Redraw()
    {
        _lines.Children.Clear();
        foreach (var stroke in _strokes)
        {
            _lines.Children.Add(Line(stroke));
        }
        Update();
    }

    /// <summary>The line of <paramref name="stroke"/> on the screenshot as it is shown.</summary>
    private Path Line(Stroke stroke)
    {
        var (width, height) = (_shot.Width, _shot.Height);
        var brush = Palette.Brush(Palette.Rgb((uint)stroke.Ink));
        var thickness = Stroke.Width(width, height);
        var start = new Point(stroke.Points[0].X * width, stroke.Points[0].Y * height);
        if (stroke.Points.Count == 1)
        {
            return new Path
            {
                Data = new EllipseGeometry { Center = start, RadiusX = thickness / 2, RadiusY = thickness / 2 },
                Fill = brush,
            };
        }
        var figure = new PathFigure { StartPoint = start, IsFilled = false };
        foreach (var (cx, cy, tx, ty) in stroke.Curves(width, height))
        {
            figure.Segments.Add(new QuadraticBezierSegment { Point1 = new Point(cx, cy), Point2 = new Point(tx, ty) });
        }
        return new Path
        {
            Data = new PathGeometry { Figures = { figure } },
            Stroke = brush,
            StrokeThickness = thickness,
            StrokeLineJoin = PenLineJoin.Round,
            StrokeStartLineCap = PenLineCap.Round,
            StrokeEndLineCap = PenLineCap.Round,
        };
    }

    private async Task DictateAsync()
    {
        if (_dictation.Listening)
        {
            await _dictation.StopAsync();
            return;
        }
        await _dictation.StartAsync(_message.Text, text =>
        {
            _message.Text = text;
            _message.SelectionStart = text.Length;
        });
    }

    /// <summary>Sends the message and the screenshot with its lines, and closes once it is sent.</summary>
    private async Task SendAsync()
    {
        if (!CanSend)
        {
            return;
        }
        _sending = true;
        _failed = false;
        Update();
        var strokes = _strokes.Select(stroke => stroke with { Points = stroke.Points.ToArray() }).ToList();
        var (pixels, width, height) = (_pixels, _width, _height);
        var png = await Task.Run(() => FeedbackImage.Png(pixels, width, height, strokes));
        var sent = await _deliver(_message.Text.Trim(), png);
        _sending = false;
        if (sent)
        {
            Close();
            return;
        }
        _failed = true;
        Update();
    }

    /// <summary>Shows the state: what can be pressed, the ink, the note and the label of Send.</summary>
    private void Update()
    {
        _hint.Visibility = _strokes.Count == 0 ? Visibility.Visible : Visibility.Collapsed;
        foreach (var (ink, ring) in _inks)
        {
            ring.Stroke = Palette.Brush(ink == _ink ? _palette.Text : Microsoft.UI.Colors.Transparent);
        }
        _undo.IsEnabled = !_sending && _strokes.Count > 0;
        _cancel.IsEnabled = _close.IsEnabled = !_sending;
        _message.IsReadOnly = _sending;
        _send.Content = _sending ? _texts.Sending : _texts.Send;
        _send.IsEnabled = CanSend;
        var listening = _dictation.Listening;
        _micIcon.Glyph = listening ? "" : "";
        _mic.Foreground = Palette.Brush(listening ? Microsoft.UI.Colors.White : _palette.Text);
        _mic.Background = Palette.Brush(listening ? _palette.Error : Microsoft.UI.Colors.Transparent);
        _mic.IsEnabled = !_sending;
        Microsoft.UI.Xaml.Automation.AutomationProperties.SetName(
            _mic, listening ? _texts.StopDictating : _texts.Dictate);
        (string Text, Windows.UI.Color Color)? note = _failed ? (_texts.Failed, _palette.Error)
            : listening ? (_texts.Listening, _palette.Muted)
            : _dictation.Unavailable ? (_texts.SpeechUnavailable, _palette.Muted)
            : null;
        _note.Visibility = note is null ? Visibility.Collapsed : Visibility.Visible;
        if (note is { } shown)
        {
            _note.Text = shown.Text;
            _note.Foreground = Palette.Brush(shown.Color);
        }
    }
}
