namespace CatalystLeak;

[Register ("AppDelegate")]
public class AppDelegate : UIApplicationDelegate
{
	public override bool FinishedLaunching (UIApplication application, NSDictionary? launchOptions)
	{
#if EXIT_ON_LAUNCH
		// The control build leaves a marker and quits by itself, so "no process left" cannot be a launch that never happened.
		File.WriteAllText (Path.Combine (Environment.GetFolderPath (Environment.SpecialFolder.UserProfile), "catalyst-leak-control-ran.txt"), "ran");
		Environment.Exit (0);
#endif
		return true;
	}

	public override UISceneConfiguration GetConfiguration (UIApplication application, UISceneSession connectingSceneSession, UISceneConnectionOptions options)
		=> new UISceneConfiguration ("Default Configuration", connectingSceneSession.Role);
}
