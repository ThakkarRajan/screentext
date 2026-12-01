enum LaunchSessionState {
    static var hasShownReadyNotice = false
    static var didPresentMainWindowThisSession = false
    /// Set in `applicationWillFinishLaunching` from the current Apple event (login-item launch).
    static var wasLaunchedAtLogin = false
}
