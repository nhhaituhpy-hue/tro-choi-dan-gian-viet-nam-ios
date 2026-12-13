import SwiftUI
#if os(iOS)
import UIKit
#endif

@main
struct DanGianVietApp: App {
    #if os(iOS)
    @UIApplicationDelegateAdaptor(OrientationAppDelegate.self) private var appDelegate
    #endif

    var body: some Scene {
        WindowGroup {
            HubRootView()
        }
    }
}

#if os(iOS)
final class OrientationAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        supportedInterfaceOrientationsFor window: UIWindow?
    ) -> UIInterfaceOrientationMask {
        .landscape
    }
}
#endif
