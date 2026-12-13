import SwiftUI

#if os(iOS)
import UIKit

/// Bắt sự kiện lắc vật lý iPhone / iPad (`motionShake`) mà không cần quyền truy cập cảm biến riêng tư,
/// giúp người chơi có thể lắc máy trực tiếp để xáo bát Bầu Cua tự nhiên như ngoài đời.
struct ShakeDetectorView: UIViewControllerRepresentable {
    let onShake: () -> Void

    func makeUIViewController(context: Context) -> ShakeResponderViewController {
        let controller = ShakeResponderViewController()
        controller.onShake = onShake
        return controller
    }

    func updateUIViewController(_ uiViewController: ShakeResponderViewController, context: Context) {
        uiViewController.onShake = onShake
    }
}

final class ShakeResponderViewController: UIViewController {
    var onShake: (() -> Void)?

    override var canBecomeFirstResponder: Bool { true }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        becomeFirstResponder()
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        resignFirstResponder()
    }

    override func motionEnded(_ motion: UIEvent.EventSubtype, with event: UIEvent?) {
        super.motionEnded(motion, with: event)
        if motion == .motionShake {
            onShake?()
        }
    }
}
#else
struct ShakeDetectorView: View {
    let onShake: () -> Void
    var body: some View { EmptyView() }
}
#endif
