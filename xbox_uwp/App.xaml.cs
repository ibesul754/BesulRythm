using System;
using System.Globalization;
using System.Linq;
using Microsoft.Web.WebView2.Core;
using Windows.ApplicationModel.Activation;
using Windows.Gaming.Input;
using Windows.UI.Core;
using Windows.UI.ViewManagement;
using Windows.UI.Xaml;
using Windows.UI.Xaml.Controls;
using Windows.UI.Xaml.Media;
using WebView2 = Microsoft.UI.Xaml.Controls.WebView2;

namespace BesulRythm
{
    sealed partial class App : Application
    {
        const string Host = "besulrythm.example";
        WebView2 browser;
        bool ready;
        string previous;
        // A negative mask cannot be a WGI button combination. It means the
        // console released the pad (disconnect, shell or app switch).
        const string Interrupted = "[-1,0,0,0,0]";
        Gamepad currentPad;
        readonly DispatcherTimer poll = new DispatcherTimer { Interval = TimeSpan.FromMilliseconds(8) };

        public App()
        {
            InitializeComponent();
            RequiresPointerMode = ApplicationRequiresPointerMode.WhenRequested;
            ApplicationViewScaling.TrySetDisableLayoutScaling(true);
            ApplicationView.PreferredLaunchWindowingMode = ApplicationViewWindowingMode.FullScreen;
            // The package contains only trusted local content. A controller press
            // alone does not count as a DOM gesture for Web Audio.
            Environment.SetEnvironmentVariable("WEBVIEW2_DEFAULT_BACKGROUND_COLOR", "FF1F1D24");
            poll.Tick += PollController;
        }

        protected override async void OnLaunched(LaunchActivatedEventArgs args)
        {
            if (args.PrelaunchActivated) return;
            var window = Window.Current;
            if (browser != null) { window.Activate(); return; }
            var view = ApplicationView.GetForCurrentView();
            view.SetDesiredBoundsMode(ApplicationViewBoundsMode.UseCoreWindow);
            var status = new TextBlock {
                Text = "BesulRythm     /     Loading the arcade…",
                TextWrapping = TextWrapping.Wrap, Margin = new Thickness(96),
                FontSize = 32, Foreground = new SolidColorBrush(Windows.UI.Colors.White)
            };
            var panel = new Grid { Background = new SolidColorBrush(Windows.UI.Colors.Black) };
            panel.Children.Add(status);
            window.Content = panel;
            window.Activate();
            view.TryEnterFullScreenMode();
            SystemNavigationManager.GetForCurrentView().BackRequested += (s, e) => e.Handled = true;
            try
            {
                // Software GL compositing can dominate the entire frame on Xbox.
                // Hold LB on cold launch to try the system compositor instead.
                var pads = Gamepad.Gamepads;
                bool systemCompositor = pads.Count > 0 &&
                    (pads[0].GetCurrentReading().Buttons & GamepadButtons.LeftShoulder) != 0;
                Environment.SetEnvironmentVariable("WEBVIEW2_ADDITIONAL_BROWSER_ARGUMENTS",
                    "--autoplay-policy=no-user-gesture-required --disable-features=HardwareMediaKeyHandling" +
                    (systemCompositor ? "" : " --disable-gpu-compositing"));
                browser = new WebView2();
                await browser.EnsureCoreWebView2Async();
                var core = browser.CoreWebView2;
                core.Settings.AreDefaultContextMenusEnabled = false;
                core.Settings.AreBrowserAcceleratorKeysEnabled = false;
                core.Settings.IsZoomControlEnabled = false;
                core.Settings.IsStatusBarEnabled = false;
                core.Settings.IsWebMessageEnabled = true;
                core.SetVirtualHostNameToFolderMapping(Host, "www", CoreWebView2HostResourceAccessKind.Deny);
                core.NavigationStarting += (s, e) => {
                    ready = false;
                    poll.Stop();
                    e.Cancel = !Local(e.Uri);
                };
                core.NewWindowRequested += (s, e) => e.Handled = true;
                core.NavigationCompleted += (s, e) => {
                    if (!e.IsSuccess) {
                        browser.Visibility = Visibility.Collapsed;
                        status.Text = "Could not open www/index.html. " + e.WebErrorStatus;
                    }
                };
                // The game owns navigation. Avoid double dispatch via the browser
                // gamepad API and the Xbox focus/cursor system.
                await core.AddScriptToExecuteOnDocumentCreatedAsync(@"
                    window.BesulRythmXbox = true;
                    chrome.webview.addEventListener('message', event => {
                        if (Array.isArray(event.data) && window.beatPad) window.beatPad(...event.data);
                    });
                    window.addEventListener('contextmenu', e => e.preventDefault());");
                core.WebMessageReceived += (s, e) => {
                    if (!Local(e.Source) || e.WebMessageAsJson != "\"ready\"") return;
                    ready = true;
                    previous = null;
                    poll.Start();
                };
                window.VisibilityChanged += (s, e) => {
                    if (!ready) return;
                    if (e.Visible) {
                        previous = null;
                        poll.Start();
                        browser.Focus(FocusState.Programmatic);
                    } else {
                        poll.Stop();
                        core.PostWebMessageAsJson(Interrupted);
                    }
                };
                panel.Children.Add(browser);
                browser.Focus(FocusState.Programmatic);
                core.Navigate("https://" + Host + "/index.html");
            }
            catch (Exception error)
            {
                if (browser != null) browser.Visibility = Visibility.Collapsed;
                status.Text = "WebView2 could not start. Check Xbox OS and runtime dependencies.\n" + error.Message;
            }
        }

        static bool Local(string url)
        {
            return Uri.TryCreate(url, UriKind.Absolute, out var uri)
                && uri.Scheme == "https" && uri.Host == Host && uri.IsDefaultPort;
        }

        void PollController(object sender, object args)
        {
            if (!ready) return;
            var pads = Gamepad.Gamepads;
            // Keep the same controller if the OS reorders its list. Release
            // the old controller before accepting the replacement's state.
            if (pads.Count == 0 || (currentPad != null && pads[0] != currentPad && !pads.Contains(currentPad))) {
                currentPad = null;
                if (previous != Interrupted) {
                    browser.CoreWebView2.PostWebMessageAsJson(Interrupted);
                    previous = Interrupted;
                }
                return;
            }
            if (currentPad == null) currentPad = pads[0];
            var p = currentPad.GetCurrentReading();
            // Windows stick Y points up. Godot positive Y points down. Keep both
            // triggers in one packet so simultaneous slams share one sample.
            // Suppress noise at rest without dropping button edges or diagonals.
            bool idle = p.LeftThumbstickX * p.LeftThumbstickX + p.LeftThumbstickY * p.LeftThumbstickY < .0625;
            bool rightIdle = p.RightThumbstickX * p.RightThumbstickX + p.RightThumbstickY * p.RightThumbstickY < .0625;
            var packet = string.Format(CultureInfo.InvariantCulture, "[{0},{1:F3},{2:F3},{3:F3},{4:F3},{5:F3},{6:F3}]",
                (uint)p.Buttons, idle ? 0 : p.LeftThumbstickX, idle ? 0 : -p.LeftThumbstickY,
                p.LeftTrigger < .1 ? 0 : p.LeftTrigger, p.RightTrigger < .1 ? 0 : p.RightTrigger,
                rightIdle ? 0 : p.RightThumbstickX, rightIdle ? 0 : -p.RightThumbstickY);
            if (previous == packet) return;
            browser.CoreWebView2.PostWebMessageAsJson(packet);
            previous = packet;
        }
    }
}
