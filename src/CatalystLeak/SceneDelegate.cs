namespace CatalystLeak;

[Register ("SceneDelegate")]
public class SceneDelegate : UIResponder, IUIWindowSceneDelegate {

	[Export ("window")]
	public UIWindow? Window { get; set; }

	[Export ("scene:willConnectToSession:options:")]
	public void WillConnect (UIScene scene, UISceneSession session, UISceneConnectionOptions connectionOptions)
	{
		if (scene is UIWindowScene windowScene) {
			Window ??= new UIWindow (windowScene);

			var vc = new UIViewController ();
			vc.View!.AddSubview (new UILabel (Window!.Frame) {
				BackgroundColor = UIColor.SystemBackground,
				TextAlignment = UITextAlignment.Center,
				Text = "Hello, Mac Catalyst!",
				AutoresizingMask = UIViewAutoresizing.All,
			});

			Window.RootViewController = vc;
			Window.MakeKeyAndVisible ();
		}
	}
}
