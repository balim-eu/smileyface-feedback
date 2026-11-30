using Microsoft.UI.Text;
using Microsoft.UI.Xaml;
using Microsoft.UI.Xaml.Automation;
using Microsoft.UI.Xaml.Automation.Peers;
using Microsoft.UI.Xaml.Controls;
using Microsoft.UI.Xaml.Input;
using Microsoft.UI.Xaml.Media;
using Microsoft.UI.Xaml.Media.Imaging;
using Microsoft.UI.Xaml.Shapes;
using Windows.System;

namespace Smileyface.Feedback;

/// <summary>
/// Who sends the feedback, above the message: the account signed in, with its picture and name, else Anonymous. With
/// <c>EnableLogin</c>, Sign in opens the sign-in in its place, the email, then the code that was emailed, and Sign out
/// forgets the account; without, it stays Anonymous.
/// </summary>
internal sealed partial class AccountPanel : StackPanel
{
    private readonly FeedbackAccounts _accounts;
    private readonly bool _enabled;
    private readonly SmileyfaceFeedbackTexts _texts;
    private readonly Palette _palette;
    private readonly Style _buttons;
    private AccountSession? _session;
    private Step _step = Step.Idle;
    private string _email = "";
    private bool _busy;
    private SignInError? _error;

    public AccountPanel(
        FeedbackAccounts accounts,
        bool enabled,
        SmileyfaceFeedbackTexts texts,
        Palette palette,
        Style buttons)
    {
        _accounts = accounts;
        _enabled = enabled;
        _texts = texts;
        _palette = palette;
        _buttons = buttons;
        _session = enabled ? accounts.Current() : null;
        Spacing = 8;
        Render("");
    }

    private enum Step
    {
        Idle,
        Email,
        Code,
    }

    /// <summary>The row of who sends it, or the sign-in with <paramref name="input"/> in its field.</summary>
    private void Render(string input)
    {
        Children.Clear();
        if (_step == Step.Idle)
        {
            Children.Add(Row());
            return;
        }
        var emailStep = _step == Step.Email;
        var placeholder = emailStep ? _texts.Email : _texts.Code;
        Children.Add(new TextBlock
        {
            Text = emailStep ? _texts.SignInTitle : _texts.CodeSent,
            FontFamily = Fonts.Text,
            FontSize = 14,
            FontWeight = FontWeights.SemiBold,
            Foreground = Palette.Brush(_palette.Text),
        });

        var box = new TextBox
        {
            Text = input,
            PlaceholderText = placeholder,
            FontFamily = Fonts.Text,
            FontSize = 16,
            BorderThickness = new Thickness(0),
            Padding = new Thickness(0),
            IsEnabled = !_busy,
            IsSpellCheckEnabled = false,
            MaxLength = emailStep ? 320 : 6,
        };
        AutomationProperties.SetName(box, placeholder);
        box.InputScope = new InputScope
        {
            Names = { new InputScopeName(emailStep ? InputScopeNameValue.EmailSmtpAddress : InputScopeNameValue.Number) },
        };
        foreach (var state in new[] { "", "PointerOver", "Focused", "Disabled" })
        {
            box.Resources[$"TextControlBackground{state}"] = Palette.Brush(Microsoft.UI.Colors.Transparent);
            box.Resources[$"TextControlForeground{state}"] = Palette.Brush(_palette.Text);
            box.Resources[$"TextControlPlaceholderForeground{state}"] = Palette.Brush(_palette.Muted);
        }
        var field = new Border
        {
            Child = box,
            CornerRadius = new CornerRadius(12),
            BorderThickness = new Thickness(1),
            BorderBrush = Palette.Brush(_palette.Line),
            Background = Palette.Brush(_palette.Background),
            Padding = new Thickness(14, 8, 14, 8),
        };
        box.GotFocus += (_, _) => field.BorderBrush = Palette.Brush(_palette.Focus);
        box.LostFocus += (_, _) => field.BorderBrush = Palette.Brush(_palette.Line);
        Children.Add(field);

        if (_error is { } error)
        {
            var message = new TextBlock
            {
                Text = error switch
                {
                    SignInError.NoAccount => _texts.NoAccount,
                    SignInError.WrongCode => _texts.WrongCode,
                    SignInError.NotMember => _texts.NotMember,
                    SignInError.TooMany => _texts.TooMany,
                    _ => _texts.SignInFailed,
                },
                FontFamily = Fonts.Text,
                FontSize = 13,
                FontWeight = FontWeights.Medium,
                Foreground = Palette.Brush(_palette.Error),
                TextWrapping = TextWrapping.Wrap,
            };
            AutomationProperties.SetLiveSetting(message, AutomationLiveSetting.Polite);
            Children.Add(message);
        }

        var cancel = Buttons.Make(_buttons, _texts.Cancel);
        cancel.Padding = new Thickness(12, 8, 12, 8);
        cancel.CornerRadius = new CornerRadius(10);
        cancel.FontFamily = Fonts.Text;
        cancel.FontSize = 14;
        cancel.FontWeight = FontWeights.Medium;
        cancel.Foreground = Palette.Brush(_palette.Text);
        cancel.IsEnabled = !_busy;
        cancel.Click += (_, _) =>
        {
            _step = Step.Idle;
            _error = null;
            Render("");
        };
        var go = Buttons.Make(_buttons, emailStep ? _texts.SendCode : _texts.SignIn);
        go.Padding = new Thickness(16, 8, 16, 8);
        go.CornerRadius = new CornerRadius(999);
        go.Background = Palette.Brush(_palette.Text);
        go.Foreground = Palette.Brush(_palette.Background);
        go.FontFamily = Fonts.Text;
        go.FontSize = 14;
        go.FontWeight = FontWeights.SemiBold;
        void Update() => go.IsEnabled = !_busy && Valid(box.Text);
        Update();
        box.TextChanged += (_, _) => Update();
        go.Click += (_, _) => _ = SubmitAsync(box.Text);
        box.KeyDown += (_, e) =>
        {
            if (e.Key == VirtualKey.Enter && go.IsEnabled)
            {
                e.Handled = true;
                _ = SubmitAsync(box.Text);
            }
        };
        Children.Add(new StackPanel
        {
            Orientation = Orientation.Horizontal,
            HorizontalAlignment = HorizontalAlignment.Right,
            Spacing = 4,
            Children = { cancel, go },
        });
        if (!_busy)
        {
            box.Loaded += (_, _) => box.Focus(FocusState.Programmatic);
        }
    }

    /// <summary>The picture or initials and the name of the account, else Anonymous; Sign in or Sign out.</summary>
    private Grid Row()
    {
        var account = _session?.Account;
        var row = new Grid { Height = 36, ColumnSpacing = 10 };
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(1, GridUnitType.Star) });
        row.ColumnDefinitions.Add(new ColumnDefinition { Width = GridLength.Auto });
        row.Children.Add(Avatar(account));
        var name = new TextBlock
        {
            Text = account?.ShownName ?? _texts.Anonymous,
            FontFamily = Fonts.Text,
            FontSize = 15,
            FontWeight = FontWeights.SemiBold,
            Foreground = Palette.Brush(_palette.Text),
            TextTrimming = TextTrimming.CharacterEllipsis,
            VerticalAlignment = VerticalAlignment.Center,
        };
        Grid.SetColumn(name, 1);
        row.Children.Add(name);
        if (_enabled)
        {
            var action = Buttons.Make(_buttons, account is null ? _texts.SignIn : _texts.SignOut);
            action.Padding = new Thickness(10, 6, 10, 6);
            action.CornerRadius = new CornerRadius(10);
            action.FontFamily = Fonts.Text;
            action.FontSize = 14;
            action.FontWeight = FontWeights.Medium;
            action.Foreground = Palette.Brush(_palette.Text);
            action.VerticalAlignment = VerticalAlignment.Center;
            action.Click += (_, _) =>
            {
                if (_session is null)
                {
                    _step = Step.Email;
                    _error = null;
                    Render(_email);
                }
                else
                {
                    _accounts.SignOut();
                    _session = null;
                    Render("");
                }
            };
            Grid.SetColumn(action, 2);
            row.Children.Add(action);
        }
        return row;
    }

    /// <summary>The picture of <paramref name="account"/>, else its initials on yellow; a person for Anonymous.</summary>
    private Grid Avatar(SmileyfaceAccount? account)
    {
        var avatar = new Grid { Width = 28, Height = 28, VerticalAlignment = VerticalAlignment.Center };
        AutomationProperties.SetAccessibilityView(avatar, AccessibilityView.Raw);
        avatar.Children.Add(new Ellipse { Fill = Palette.Brush(account is null ? _palette.Line : Palette.Accent) });
        if (account is null)
        {
            avatar.Children.Add(new FontIcon
            {
                Glyph = "",
                FontSize = 14,
                Foreground = Palette.Brush(_palette.Muted),
            });
            return avatar;
        }
        avatar.Children.Add(new TextBlock
        {
            Text = account.Initials,
            FontFamily = Fonts.Text,
            FontSize = 12,
            FontWeight = FontWeights.Bold,
            Foreground = Palette.Brush(Palette.OnAccent),
            HorizontalAlignment = HorizontalAlignment.Center,
            VerticalAlignment = VerticalAlignment.Center,
        });
        if (Uri.TryCreate(account.AvatarUrl, UriKind.Absolute, out var url))
        {
            avatar.Children.Add(new Ellipse
            {
                Fill = new ImageBrush { ImageSource = new BitmapImage(url), Stretch = Stretch.UniformToFill },
            });
        }
        return avatar;
    }

    private bool Valid(string text)
    {
        var value = text.Trim();
        return _step == Step.Email
            ? value.Length > 4 && value.IndexOf('@', StringComparison.Ordinal) is > 0 and var at
                && value.IndexOf('.', at) > at + 1 && !value.Contains(' ', StringComparison.Ordinal)
            : value.Length == 6 && value.All(char.IsAsciiDigit);
    }

    private async Task SubmitAsync(string text)
    {
        if (_busy || !Valid(text))
        {
            return;
        }
        var value = text.Trim();
        _busy = true;
        _error = null;
        Render(value);
        if (_step == Step.Email)
        {
            _email = value;
            _error = await _accounts.SendCodeAsync(value);
            _busy = false;
            if (_error is null)
            {
                _step = Step.Code;
                Render("");
            }
            else
            {
                Render(value);
            }
            return;
        }
        var (session, error) = await _accounts.SignInAsync(_email, value);
        _busy = false;
        if (session is not null)
        {
            _session = session;
            _step = Step.Idle;
            Render("");
        }
        else
        {
            _error = error;
            Render(value);
        }
    }
}
