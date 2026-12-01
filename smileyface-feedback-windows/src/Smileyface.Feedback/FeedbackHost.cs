using System.Globalization;
using System.Runtime.InteropServices.WindowsRuntime;
using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Markup;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Imaging;
using Microsoft.UI.Xaml.Shapes;
using Path = Microsoft.UI.Xaml.Shapes.Path;

namespace Smileyface.Feedback;

/// <summary>
/// The content of the window with the smiley over it, and the dialog once the smiley is clicked. Where the tester puts
/// the smiley stays for the next time; away from its corner, a badge at its bottom right, which moves with it, puts it
/// back. As the app opens, the intro shows in the middle of the window over the dimmed app.
/// </summary>
internal sealed partial class FeedbackHost : Grid
{
    private readonly FrameworkElement _content;
    private readonly SmileyfaceFeedbackOptions _options;
    private readonly SmileyfaceFeedbackTexts _texts;
    private readonly Canvas _overlay = new();
    private readonly Smiley _smiley;
    private readonly Border _label;
    private readonly Button _reset;
    private readonly Path _resetIcon = new() { Width = 10, Height = 10, StrokeThickness = 1.6, Stretch = Stretch.Uniform };
    private readonly Grid _introLayer = new() { Visibility = Visibility.Collapsed };
    private readonly Rectangle _introBarrier = new();
    private readonly Border _intro = new()
    {
        CornerRadius = new CornerRadius(24),
        BorderThickness = new Thickness(1),
        MaxWidth = 420,
        Margin = new Thickness(16),
        HorizontalAlignment = HorizontalAlignment.Center,
        VerticalAlignment = VerticalAlignment.Center,
    };
    private readonly CheckBox _dontShowAgain = new();
    private readonly Button _gotIt;
    private readonly Style _buttons = Buttons.Style();
    private readonly FeedbackSender _sender;
    private readonly FeedbackStore _store = FeedbackStore.ForApp();
    private readonly FeedbackAccounts _accounts;
    private SmileyPlace _place;
    private FeedbackDialog? _dialog;

    public FeedbackHost(FrameworkElement content, SmileyfaceFeedbackOptions options)
    {
        _content = content;
        _options = options;
        // The app's texts, else the ones of its language.
        _texts = options.Texts ?? SmileyfaceFeedbackTexts.ForLanguage(CultureInfo.CurrentUICulture.Name);
        _place = _store.Position;
        _sender = new FeedbackSender(options.Url);
        _accounts = new FeedbackAccounts(options.Url, _store);
        _smiley = new Smiley(_texts) { Window = this };
        _label = new Border
        {
            CornerRadius = new CornerRadius(999),
            Padding = new Thickness(12, 6, 12, 6),
            Opacity = 0,
            IsHitTestVisible = false,
            Child = new TextBlock
            {
                Text = _texts.Title,
                FontFamily = Fonts.Text,
                FontSize = 13,
                FontWeight = Microsoft.UI.Text.FontWeights.SemiBold,
            },
        };
        // An arrow into the bottom right corner.
        _resetIcon.Data = (Geometry)XamlBindingHelper.ConvertValue(
            typeof(Geometry), "M4,4 L11,11 M11,5.5 L11,11 L5.5,11 M14,2 L14,14 L2,14");
        _resetIcon.StrokeStartLineCap = _resetIcon.StrokeEndLineCap = PenLineCap.Round;
        _resetIcon.StrokeLineJoin = PenLineJoin.Round;
        _reset = Buttons.Make(_buttons, _resetIcon, _texts.Reset);
        _reset.Width = _reset.Height = SmileyPlace.ResetSize;
        _reset.CornerRadius = new CornerRadius(SmileyPlace.ResetSize / 2);
        _reset.BorderThickness = new Thickness(1);
        ToolTipService.SetToolTip(_reset, _texts.Reset);
        _reset.Click += (_, _) =>
        {
            _place = SmileyPlace.Corner;
            _store.Position = _place;
            Place();
            _smiley.Focus(FocusState.Programmatic);
        };

        _gotIt = Buttons.Make(_buttons, _texts.GotIt);
        _gotIt.BorderThickness = new Thickness(2);
        _gotIt.CornerRadius = new CornerRadius(999);
        _gotIt.Padding = new Thickness(16, 7, 16, 7);
        _gotIt.FontFamily = Fonts.Text;
        _gotIt.FontSize = 15;
        _gotIt.FontWeight = FontWeights.Bold;
        _gotIt.Click += (_, _) => CloseIntro();
        _dontShowAgain.Content = new TextBlock
        {
            Text = _texts.DontShowAgain,
            FontFamily = Fonts.Text,
            FontSize = 13,
            FontWeight = FontWeights.Medium,
        };
        var footer = new Grid { ColumnSpacing = 12, Margin = new Thickness(0, 6, 0, 0) };
        footer.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        footer.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        footer.Children.Add(_dontShowAgain);
        SetColumn(_gotIt, 1);
        footer.Children.Add(_gotIt);
        var text = new StackPanel { Spacing = 6 };
        text.Children.Add(new TextBlock
        {
            Text = _texts.SmileyTitle,
            FontFamily = Fonts.Heading,
            FontSize = 17,
            FontWeight = FontWeights.Bold,
        });
        text.Children.Add(new TextBlock
        {
            Text = _texts.SmileyBody,
            FontFamily = Fonts.Text,
            FontSize = 14,
            LineHeight = 20,
            TextWrapping = TextWrapping.Wrap,
        });
        var head = new Grid { ColumnSpacing = 14 };
        head.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        head.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        head.Children.Add(SmileyPicture());
        SetColumn(text, 1);
        head.Children.Add(text);
        var intro = new StackPanel { Spacing = 14 };
        intro.Children.Add(head);
        intro.Children.Add(footer);
        _intro.Child = intro;
        _intro.Padding = new Thickness(20, 20, 16, 16);
        _intro.Shadow = new ThemeShadow();
        _intro.Translation = new System.Numerics.Vector3(0, 0, 32);
        // The intro in the middle of the window over the dimmed app; a click beside it and Escape take it away.
        _introBarrier.Tapped += (_, _) => CloseIntro();
        _introLayer.Children.Add(_introBarrier);
        _introLayer.Children.Add(_intro);
        _introLayer.KeyDown += (_, e) =>
        {
            if (e.Key == Windows.System.VirtualKey.Escape)
            {
                e.Handled = true;
                CloseIntro();
            }
        };

        _overlay.Children.Add(_label);
        _overlay.Children.Add(_smiley);
        // The badge over the smiley.
        _overlay.Children.Add(_reset);
        Children.Add(content);
        Children.Add(_overlay);
        Children.Add(_introLayer);

        SizeChanged += (_, _) => Place();
        _content.ActualThemeChanged += (_, _) => Apply();
        Loaded += (_, _) =>
        {
            Apply();
            if (options.Intro && _store.IntroDue)
            {
                FeedbackStore.MarkIntroShown();
                _introLayer.Visibility = Visibility.Visible;
                _gotIt.Focus(FocusState.Programmatic);
            }
        };
        _smiley.Moved += at =>
        {
            _place = SmileyPlace.Near(at.X, at.Y, ActualWidth, ActualHeight);
            Place();
        };
        _smiley.Dropped += () => _store.Position = _place;
        _smiley.Hovered += shown => _label.Opacity = shown ? 1 : 0;
        _smiley.Opened += () => _ = OpenAsync();
    }

    private Palette Palette => Palette.Of(_content.ActualTheme);

    private void Apply()
    {
        var palette = Palette;
        _label.Background = Palette.Brush(palette.Text);
        ((TextBlock)_label.Child).Foreground = Palette.Brush(palette.Background);
        _reset.Background = Palette.Brush(palette.Surface);
        _reset.BorderBrush = Palette.Brush(palette.Line);
        _resetIcon.Stroke = Palette.Brush(palette.Text);
        _introBarrier.Fill = Palette.Brush(palette.Barrier);
        _intro.Background = Palette.Brush(palette.Surface);
        _intro.BorderBrush = Palette.Brush(palette.Line);
        var text = (StackPanel)((Grid)((StackPanel)_intro.Child).Children[0]).Children[1];
        ((TextBlock)text.Children[0]).Foreground = Palette.Brush(palette.Text);
        ((TextBlock)text.Children[1]).Foreground = Palette.Brush(palette.Muted);
        ((TextBlock)_dontShowAgain.Content).Foreground = Palette.Brush(palette.Muted);
        _gotIt.Background = Palette.Brush(Palette.Accent);
        _gotIt.Foreground = Palette.Brush(palette.OnAccentText);
        _gotIt.BorderBrush = Palette.Brush(palette.Dark ? Palette.Accent : palette.Text);
    }

    /// <summary>
    /// Puts the smiley at its place in the window, away from its corner the badge that puts it back at its bottom right,
    /// and its label toward the middle of the window.
    /// </summary>
    private void Place()
    {
        var (x, y) = _place.Center(ActualWidth, ActualHeight);
        const double half = SmileyPlace.Diameter / 2;
        Canvas.SetLeft(_smiley, x - half);
        Canvas.SetTop(_smiley, y - half);
        var right = x > ActualWidth / 2;
        var away = _place.IsAway;
        _reset.Visibility = away ? Visibility.Visible : Visibility.Collapsed;
        var (resetX, resetY) = _place.ResetCenter(ActualWidth, ActualHeight);
        Canvas.SetLeft(_reset, resetX - SmileyPlace.ResetSize / 2);
        Canvas.SetTop(_reset, resetY - SmileyPlace.ResetSize / 2);
        _label.Measure(new Windows.Foundation.Size(double.PositiveInfinity, double.PositiveInfinity));
        var label = _label.DesiredSize;
        var gap = 10 + (away && !right ? SmileyPlace.ResetOverhang : 0);
        Canvas.SetLeft(_label, right ? x - half - gap - label.Width : x + half + gap);
        Canvas.SetTop(_label, y - label.Height / 2);
    }

    /// <summary>Takes the intro away, for good when "Don't show again" is ticked.</summary>
    private void CloseIntro()
    {
        if (_introLayer.Visibility != Visibility.Visible)
        {
            return;
        }
        if (_dontShowAgain.IsChecked == true)
        {
            _store.HideIntro();
        }
        _introLayer.Visibility = Visibility.Collapsed;
    }

    /// <summary>The smiley as it is over the window, the picture of the intro.</summary>
    private static Canvas SmileyPicture()
    {
        var ink = Palette.Brush(Palette.OnAccent);
        var picture = new Canvas { Width = 44, Height = 44, VerticalAlignment = VerticalAlignment.Top };
        picture.RenderTransform = new ScaleTransform { ScaleX = 44.0 / 48, ScaleY = 44.0 / 48 };
        var face = new Ellipse
        {
            Width = 44,
            Height = 44,
            Fill = Palette.Brush(Palette.Accent),
            Stroke = ink,
            StrokeThickness = 2,
        };
        Canvas.SetLeft(face, 2);
        Canvas.SetTop(face, 2);
        picture.Children.Add(face);
        foreach (var x in new[] { 16.3, 31.7 })
        {
            var eye = new Ellipse { Width = 4.4, Height = 7.2, Fill = ink };
            Canvas.SetLeft(eye, x - 2.2);
            Canvas.SetTop(eye, 15.6);
            picture.Children.Add(eye);
        }
        picture.Children.Add(new Path
        {
            Data = (Geometry)XamlBindingHelper.ConvertValue(typeof(Geometry), "M34.1,30.1 A12.5,12.5 0 0 1 13.9,30.1"),
            Stroke = ink,
            StrokeThickness = 2.9,
            StrokeStartLineCap = PenLineCap.Round,
            StrokeEndLineCap = PenLineCap.Round,
        });
        return picture;
    }

    private async Task OpenAsync()
    {
        if (_dialog is not null)
        {
            return;
        }
        CloseIntro();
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
            _texts,
            new AccountPanel(_accounts, _options.EnableLogin, _texts, Palette, _buttons),
            async (message, png) =>
            {
                // The account signed in sends it, else the app's user.
                var session = _options.EnableLogin ? _accounts.Current() : null;
                var from = session is null ? user : new SmileyfaceFeedbackUser(session.Account.Id, session.Account.Email);
                return await _sender.SendAsync(
                    FeedbackReport.Now(message, _options.Stage, route, from),
                    png,
                    session?.Token);
            });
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
