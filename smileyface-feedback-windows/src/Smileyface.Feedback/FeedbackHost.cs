using System.Runtime.InteropServices.WindowsRuntime;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Media.Imaging;

namespace Smileyface.Feedback;

/// <summary>The content of the window with the smiley over it, and the dialog once the smiley is clicked.</summary>
internal sealed partial class FeedbackHost : Grid
{
    private readonly FrameworkElement _content;
    private readonly SmileyfaceFeedbackOptions _options;
    private readonly Canvas _overlay = new();
    private readonly Smiley _smiley;
    private readonly Border _label;
    private readonly FeedbackSender _sender;
    private SmileyPlace _place = new();
    private FeedbackDialog? _dialog;

    public FeedbackHost(FrameworkElement content, SmileyfaceFeedbackOptions options)
    {
        _content = content;
        _options = options;
        _sender = new FeedbackSender(options.Url);
        _smiley = new Smiley(options.Texts) { Window = this };
        _label = new Border
        {
            CornerRadius = new CornerRadius(999),
            Padding = new Thickness(12, 6, 12, 6),
            Opacity = 0,
            IsHitTestVisible = false,
            Child = new TextBlock
            {
                Text = options.Texts.Title,
                FontFamily = Fonts.Text,
                FontSize = 13,
                FontWeight = Microsoft.UI.Text.FontWeights.SemiBold,
            },
        };
        _overlay.Children.Add(_label);
        _overlay.Children.Add(_smiley);
        Children.Add(content);
        Children.Add(_overlay);

        SizeChanged += (_, _) => Place();
        _content.ActualThemeChanged += (_, _) => Apply();
        Loaded += (_, _) => Apply();
        _smiley.Moved += at =>
        {
            _place = SmileyPlace.Near(at.X, at.Y, ActualWidth, ActualHeight);
            Place();
        };
        _smiley.Hovered += shown => _label.Opacity = shown ? 1 : 0;
        _smiley.Opened += () => _ = OpenAsync();
    }

    private Palette Palette => Palette.Of(_content.ActualTheme);

    private void Apply()
    {
        var palette = Palette;
        _label.Background = Palette.Brush(palette.Text);
        ((TextBlock)_label.Child).Foreground = Palette.Brush(palette.Background);
    }

    /// <summary>Puts the smiley at its place in the window, and its label beside it, toward the middle.</summary>
    private void Place()
    {
        var (x, y) = _place.Center(ActualWidth, ActualHeight);
        Canvas.SetLeft(_smiley, x - SmileyPlace.Diameter / 2);
        Canvas.SetTop(_smiley, y - SmileyPlace.Diameter / 2);
        _label.Measure(new Windows.Foundation.Size(double.PositiveInfinity, double.PositiveInfinity));
        var label = _label.DesiredSize;
        var right = x > ActualWidth / 2;
        Canvas.SetLeft(_label, right ? x - SmileyPlace.Diameter / 2 - 10 - label.Width : x + SmileyPlace.Diameter / 2 + 10);
        Canvas.SetTop(_label, y - label.Height / 2);
    }

    private async Task OpenAsync()
    {
        if (_dialog is not null)
        {
            return;
        }
        var route = _options.Route?.Invoke() ?? "";
        var user = _options.User?.Invoke();
        // The content alone, without the smiley.
        var bitmap = new RenderTargetBitmap();
        await bitmap.RenderAsync(_content);
        var pixels = (await bitmap.GetPixelsAsync()).ToArray();
        if (bitmap.PixelWidth == 0 || bitmap.PixelHeight == 0)
        {
            return;
        }
        _overlay.Visibility = Visibility.Collapsed;
        _dialog = new FeedbackDialog(
            pixels,
            bitmap.PixelWidth,
            bitmap.PixelHeight,
            Palette,
            _options.Texts,
            (message, png) => _sender.SendAsync(FeedbackReport.Now(message, _options.Stage, route, user), png));
        _dialog.Closed += () =>
        {
            Children.Remove(_dialog);
            _dialog = null;
            _overlay.Visibility = Visibility.Visible;
            _smiley.Focus(FocusState.Programmatic);
        };
        Children.Add(_dialog);
    }
}
