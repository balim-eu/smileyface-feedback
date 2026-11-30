using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Markup;
using Microsoft.UI.Xaml.Media;
using Windows.UI;

namespace Smileyface.Feedback;

/// <summary>
/// The look of smileyface.dev, apart from the app's theme: ink #141414, cream #FBFAF6, paper #FFFFFF, line #E6E3DA
/// and yellow #FFC93C. Dark mode follows the dark sections of the website: ink background, cream text and yellow
/// buttons.
/// </summary>
internal sealed record Palette(
    Color Background,
    Color Surface,
    Color Text,
    Color Muted,
    Color Line,
    Color Shadow,
    Color Barrier,
    Color Error,
    bool Dark)
{
    public static readonly Color Accent = Rgb(0xFFC93C);
    public static readonly Color OnAccent = Rgb(0x141414);

    public static readonly Palette Light = new(
        Rgb(0xFBFAF6), Rgb(0xFFFFFF), Rgb(0x141414), Rgb(0x6E6B62), Rgb(0xE6E3DA), Rgb(0x141414, 0x29),
        Rgb(0x141414, 0x52), Rgb(0xD92D20), false);

    public static readonly Palette DarkPalette = new(
        Rgb(0x141414), Rgb(0x1E1D1B), Rgb(0xFBFAF6), Rgb(0xB8B4A8), Rgb(0x3A3833), Rgb(0x000000, 0x80),
        Rgb(0x000000, 0x99), Rgb(0xFF6467), true);

    /// <summary>The border of the message while it has the focus.</summary>
    public Color Focus => Dark ? Accent : Rgb(0xD9A300);

    public static Palette Of(ElementTheme theme) => theme == ElementTheme.Dark ? DarkPalette : Light;

    public static Color Rgb(uint rgb, byte alpha = 0xFF) =>
        Color.FromArgb(alpha, (byte)(rgb >> 16), (byte)(rgb >> 8), (byte)rgb);

    public static SolidColorBrush Brush(Color color) => new(color);
}

/// <summary>Bricolage Grotesque for headings and Figtree for text, the fonts of smileyface.dev.</summary>
internal static class Fonts
{
    private const string Folder = "ms-appx:///Smileyface.Feedback/Assets/Fonts/";

    public static FontFamily Heading => new($"{Folder}BricolageGrotesque.ttf#Bricolage Grotesque");

    public static FontFamily Text => new($"{Folder}Figtree.ttf#Figtree");
}

/// <summary>The buttons of the feedback: a border and its content, which fade while pressed and disabled.</summary>
internal static class Buttons
{
    private const string Template = """
        <Style xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
               xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" TargetType="Button">
          <Setter Property="Background" Value="Transparent" />
          <Setter Property="BorderThickness" Value="0" />
          <Setter Property="Padding" Value="0" />
          <Setter Property="HorizontalContentAlignment" Value="Center" />
          <Setter Property="VerticalContentAlignment" Value="Center" />
          <Setter Property="UseSystemFocusVisuals" Value="True" />
          <Setter Property="Template">
            <Setter.Value>
              <ControlTemplate TargetType="Button">
                <Grid x:Name="Root" Background="Transparent">
                  <VisualStateManager.VisualStateGroups>
                    <VisualStateGroup x:Name="CommonStates">
                      <VisualState x:Name="Normal" />
                      <VisualState x:Name="PointerOver">
                        <VisualState.Setters><Setter Target="Root.Opacity" Value="0.85" /></VisualState.Setters>
                      </VisualState>
                      <VisualState x:Name="Pressed">
                        <VisualState.Setters><Setter Target="Root.Opacity" Value="0.7" /></VisualState.Setters>
                      </VisualState>
                      <VisualState x:Name="Disabled">
                        <VisualState.Setters><Setter Target="Root.Opacity" Value="0.4" /></VisualState.Setters>
                      </VisualState>
                    </VisualStateGroup>
                  </VisualStateManager.VisualStateGroups>
                  <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                          BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="{TemplateBinding CornerRadius}"
                          Padding="{TemplateBinding Padding}">
                    <ContentPresenter Content="{TemplateBinding Content}"
                                      HorizontalAlignment="{TemplateBinding HorizontalContentAlignment}"
                                      VerticalAlignment="{TemplateBinding VerticalContentAlignment}"
                                      Foreground="{TemplateBinding Foreground}" FontFamily="{TemplateBinding FontFamily}"
                                      FontSize="{TemplateBinding FontSize}" FontWeight="{TemplateBinding FontWeight}" />
                  </Border>
                </Grid>
              </ControlTemplate>
            </Setter.Value>
          </Setter>
        </Style>
        """;

    /// <summary>The style of the buttons, which XAML gives at runtime: the library has no XAML of its build.</summary>
    public static Style Style() => (Style)XamlReader.Load(Template);

    /// <summary>A button of <paramref name="content"/> in <paramref name="style"/>.</summary>
    public static Button Make(Style style, object content, string? name = null)
    {
        var button = new Button { Style = style, Content = content };
        if (name is not null)
        {
            Microsoft.UI.Xaml.Automation.AutomationProperties.SetName(button, name);
        }
        return button;
    }
}
