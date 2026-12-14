import QuartzCore
import SceneKit
import SwiftUI
import UIKit

/// Viên xúc xắc 3D ngà gỗ cổ truyền Việt Nam (6 mặt khắc nổi thật, mặt 1 & 4 chấm đỏ son ta,
/// mặt 2-3-5-6 chấm mực tàu) sử dụng SceneKit/Metal xoay 3 trục mượt mà 60fps rồi hạ cánh chính xác vào mặt điểm!
struct CNDiceView: View {
    let value: Int
    let size: CGFloat
    let spinCount: Int
    let isRolling: Bool
    let isHighlightedForTap: Bool

    @State private var pulse = false

    var body: some View {
        let clamped = min(6, max(1, value))
        let corner = size * 0.22

        ZStack {
            // Hào quang vàng nhắc bấm tung xúc xắc khi tới lượt bạn
            if isHighlightedForTap {
                RoundedRectangle(cornerRadius: corner + 7, style: .continuous)
                    .stroke(FolkTheme.brightGold, lineWidth: 2.8)
                    .frame(width: size * 1.06, height: size * 1.06)
                    .scaleEffect(pulse ? 1.08 : 0.96)
                    .opacity(pulse ? 0.35 : 0.95)
                    .shadow(color: FolkTheme.brightGold.opacity(0.85), radius: 8)
            }

            if size >= 48 {
                // Đế bóng mềm trên mặt bàn gỗ (co nhỏ nhẹ khi viên xúc xắc nảy lên cao)
                Ellipse()
                    .fill(Color.black.opacity(isRolling ? 0.28 : 0.48))
                    .frame(width: size * (isRolling ? 0.62 : 0.78), height: size * 0.24)
                    .blur(radius: isRolling ? 6 : 3.5)
                    .offset(y: size * 0.42)
                    .animation(.easeInOut(duration: 0.22), value: isRolling)

                // Khối lập phương 3D SceneKit 6 mặt xoay tròn mượt mà & dừng đúng mặt `clamped`
                CNDiceSceneKitRepresentable(
                    targetFace: clamped,
                    spinCount: spinCount
                )
                .frame(width: size * 1.24, height: size * 1.24)
                .allowsHitTesting(false)
            } else {
                // Biểu tượng nhỏ gọn 2D giả 3D dùng ở Sảnh Chính / Menu (nhẹ máy, không tạo Metal view thừa)
                CNCompactDiceBadge(value: clamped, size: size)
            }
        }
        .frame(width: size * (size >= 48 ? 1.24 : 1.0), height: size * (size >= 48 ? 1.18 : 1.0))
        .onAppear { updatePulse(active: isHighlightedForTap) }
        .onChange(of: isHighlightedForTap) { active in updatePulse(active: active) }
    }

    private func updatePulse(active: Bool) {
        if active {
            pulse = false
            withAnimation(.easeInOut(duration: 0.72).repeatForever(autoreverses: true)) {
                pulse = true
            }
        } else {
            withAnimation(.easeOut(duration: 0.14)) { pulse = false }
        }
    }
}

// MARK: - SceneKit 3D Rounded Carved Ivory Die (60/120fps Hardware Metal)

private struct CNDiceSceneKitRepresentable: UIViewRepresentable {
    let targetFace: Int
    let spinCount: Int

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView(frame: .zero)
        scnView.backgroundColor = .clear
        scnView.isOpaque = false
        scnView.allowsCameraControl = false
        scnView.isUserInteractionEnabled = false
        scnView.antialiasingMode = .multisampling4X
        scnView.preferredFramesPerSecond = 60
        scnView.autoenablesDefaultLighting = false

        let scene = SCNScene()
        scene.background.contents = UIColor.clear

        // Camera đặt hơi chếch nhẹ từ trên nhìn xuống để viên xúc xắc luôn nổi khối 3D sống động!
        let cameraNode = SCNNode()
        let camera = SCNCamera()
        camera.fieldOfView = 34
        camera.zNear = 0.1
        camera.zFar = 20
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(0.14, 0.24, 3.38)
        cameraNode.look(at: SCNVector3(0, 0.03, 0))
        scene.rootNode.addChildNode(cameraNode)

        // Ánh sáng ấm kiểu đèn lồng sân đình (Key + Fill + Rim) giúp các cạnh bo tròn bắt sáng 3D cực đẹp
        let keyLightNode = SCNNode()
        let keyLight = SCNLight()
        keyLight.type = .directional
        keyLight.color = UIColor(red: 1.0, green: 0.96, blue: 0.88, alpha: 1.0)
        keyLight.intensity = 980
        keyLightNode.light = keyLight
        keyLightNode.eulerAngles = SCNVector3(-0.62, 0.52, 0)
        scene.rootNode.addChildNode(keyLightNode)

        let fillLightNode = SCNNode()
        let fillLight = SCNLight()
        fillLight.type = .directional
        fillLight.color = UIColor(red: 0.96, green: 0.86, blue: 0.70, alpha: 1.0)
        fillLight.intensity = 380
        fillLightNode.light = fillLight
        fillLightNode.eulerAngles = SCNVector3(0.45, -0.85, 0)
        scene.rootNode.addChildNode(fillLightNode)

        let ambientNode = SCNNode()
        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(red: 0.95, green: 0.90, blue: 0.80, alpha: 1.0)
        ambient.intensity = 460
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        // Khối lập phương bo cạnh tròn chuẩn xúc xắc ngà gỗ thật (tổng 2 mặt đối diện = 7: 1-6, 2-5, 3-4)
        let box = SCNBox(width: 1.12, height: 1.12, length: 1.12, chamferRadius: 0.18)
        box.chamferSegmentCount = 10
        // Thứ tự 6 mặt của SCNBox: [0:+Z Front, 1:+X Right, 2:-Z Back, 3:-X Left, 4:+Y Top, 5:-Y Bottom]
        let faceOrder = [1, 2, 6, 5, 3, 4]
        box.materials = faceOrder.map { face in
            let mat = SCNMaterial()
            mat.lightingModel = .blinn
            mat.diffuse.contents = CNDiceFaceTextureCache.image(for: face)
            mat.specular.contents = UIColor(white: 0.32, alpha: 1.0)
            mat.shininess = 0.24 // Chất liệu ngà gỗ cổ mờ mịn sang trọng, không bóng nhựa gắt
            return mat
        }

        let dieNode = SCNNode(geometry: box)
        dieNode.eulerAngles = Coordinator.restingEuler(for: targetFace)
        scene.rootNode.addChildNode(dieNode)

        scnView.scene = scene
        context.coordinator.dieNode = dieNode
        context.coordinator.lastSpinCount = spinCount
        context.coordinator.lastFace = targetFace
        return scnView
    }

    func updateUIView(_ scnView: SCNView, context: Context) {
        let coord = context.coordinator
        guard let dieNode = coord.dieNode else { return }

        if spinCount != coord.lastSpinCount {
            coord.lastSpinCount = spinCount
            coord.lastFace = targetFace
            coord.animate3DTumble(dieNode: dieNode, toFace: targetFace, spinSeed: spinCount)
        } else if targetFace != coord.lastFace {
            coord.lastFace = targetFace
            SCNTransaction.begin()
            SCNTransaction.animationDuration = 0.22
            dieNode.eulerAngles = Coordinator.restingEuler(for: targetFace)
            SCNTransaction.commit()
        }
    }

    final class Coordinator {
        weak var dieNode: SCNNode?
        var lastSpinCount: Int = 0
        var lastFace: Int = 6

        /// Góc xoay Euler chính xác để mặt `face` (1...6) hướng thẳng trực diện về phía camera (+Z).
        /// Thứ tự mặt của `SCNBox`: +Z=1, +X=2, -Z=6, -X=5, +Y=3, -Y=4.
        static func restingEuler(for face: Int) -> SCNVector3 {
            let halfPi = Float.pi / 2.0
            switch face {
            case 1: return SCNVector3(0, 0, 0)
            case 2: return SCNVector3(0, -halfPi, 0)
            case 3: return SCNVector3(halfPi, 0, 0)
            case 4: return SCNVector3(-halfPi, 0, 0)
            case 5: return SCNVector3(0, halfPi, 0)
            default: return SCNVector3(0, Float.pi, 0)
            }
        }

        /// Hoạt ảnh tung & xoay 3D đa trục mượt mà rồi hạ cánh nảy nhẹ đúng mặt `face`!
        func animate3DTumble(dieNode: SCNNode, toFace face: Int, spinSeed: Int) {
            let startEuler = dieNode.presentation.eulerAngles
            dieNode.removeAllActions()
            dieNode.removeAllAnimations()

            let target = Self.restingEuler(for: face)
            let twoPi = Float.pi * 2.0

            // Xoay tròn đầy uy lực qua nhiều vòng trên cả 3 trục X, Y, Z (đổi chiều xen kẽ cho tự nhiên!)
            let dirX: Float = (spinSeed % 2 == 0) ? 1.0 : -1.0
            let dirY: Float = (spinSeed % 3 == 0) ? -1.0 : 1.0
            let dirZ: Float = (spinSeed % 2 == 0) ? -1.0 : 1.0

            let finalEuler = SCNVector3(
                target.x + dirX * twoPi * 3.0,
                target.y + dirY * twoPi * 3.0,
                target.z + dirZ * twoPi * 2.0
            )

            // Đặt trước góc đích trên model layer để khi animation kết thúc chuyển giao liền mạch 0ms không giật!
            SCNTransaction.begin()
            SCNTransaction.disableActions = true
            dieNode.eulerAngles = target
            dieNode.position = SCNVector3(0, 0, 0)
            SCNTransaction.commit()

            // 1. Xoay mượt 3 trục (1.14s) với đường cong giảm tốc vật lý đều tay, thấy rõ từng mặt ngà lăn chậm dần rồi chốt điểm!
            let spinAnim = CABasicAnimation(keyPath: "eulerAngles")
            spinAnim.fromValue = NSValue(scnVector3: startEuler)
            spinAnim.toValue = NSValue(scnVector3: finalEuler)
            spinAnim.duration = 1.14
            spinAnim.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 0.72, 0.32, 1.0)
            spinAnim.isRemovedOnCompletion = true

            // 2. Đường cong nảy lên - rơi xuống - nảy nhẹ 3 nhịp tự nhiên trên trục Y (Parabolic 3D Bounce 1.18s)
            let bounceAnim = CAKeyframeAnimation(keyPath: "position.y")
            bounceAnim.values = [0.0, 0.46, 0.26, 0.0, 0.17, 0.0, 0.06, 0.0]
            bounceAnim.keyTimes = [0.0, 0.20, 0.36, 0.50, 0.66, 0.80, 0.90, 1.0]
            bounceAnim.duration = 1.18
            bounceAnim.timingFunctions = [
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeIn),
                CAMediaTimingFunction(name: .easeIn),
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeIn),
                CAMediaTimingFunction(name: .easeOut),
                CAMediaTimingFunction(name: .easeIn)
            ]
            bounceAnim.isRemovedOnCompletion = true

            // 3. Tiến gần camera nhẹ khi tung lên rồi đáp gọn xuống chiếu (1.16s)
            let depthAnim = CAKeyframeAnimation(keyPath: "position.z")
            depthAnim.values = [0.0, 0.26, 0.14, 0.0]
            depthAnim.keyTimes = [0.0, 0.28, 0.62, 1.0]
            depthAnim.duration = 1.16
            depthAnim.isRemovedOnCompletion = true

            dieNode.addAnimation(spinAnim, forKey: "diceTumbleSpin")
            dieNode.addAnimation(bounceAnim, forKey: "diceBounceY")
            dieNode.addAnimation(depthAnim, forKey: "diceBounceZ")
        }
    }
}

// MARK: - Bộ sinh ảnh chất liệu 6 mặt xúc xắc ngà gỗ cổ truyền (Cache 1 lần, siêu sắc nét!)

@MainActor
private enum CNDiceFaceTextureCache {
    private static var cache: [Int: UIImage] = [:]

    static func image(for face: Int) -> UIImage {
        let clamped = min(6, max(1, face))
        if let existing = cache[clamped] {
            return existing
        }
        let rendered = renderFaceTexture(face: clamped)
        cache[clamped] = rendered
        return rendered
    }

    private static func renderFaceTexture(face: Int) -> UIImage {
        let dim: CGFloat = 256
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1.0
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: dim, height: dim), format: format)

        return renderer.image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(x: 0, y: 0, width: dim, height: dim)

            // 1. Nền ngà gỗ cổ điển trầm ấm (tô kín nền ngà trước rồi phủ gradient từ tâm sáng ấm ra viền ngà vàng)
            cg.setFillColor(UIColor(red: 0.98, green: 0.94, blue: 0.85, alpha: 1.0).cgColor)
            cg.fill(rect)
            let colors = [
                UIColor(red: 0.98, green: 0.94, blue: 0.85, alpha: 1.0).cgColor,
                UIColor(red: 0.91, green: 0.84, blue: 0.70, alpha: 1.0).cgColor,
                UIColor(red: 0.82, green: 0.73, blue: 0.56, alpha: 1.0).cgColor
            ] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.0, 0.68, 1.0]) {
                cg.drawRadialGradient(
                    grad,
                    startCenter: CGPoint(x: dim * 0.44, y: dim * 0.40),
                    startRadius: 0,
                    endCenter: CGPoint(x: dim * 0.50, y: dim * 0.50),
                    endRadius: dim * 0.72,
                    options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                )
            }

            // 2. Vòng trũng nhẹ khắc trên mỗi mặt xúc xắc ngà cổ
            let dishRect = rect.insetBy(dx: dim * 0.08, dy: dim * 0.08)
            cg.setStrokeColor(UIColor(red: 0.66, green: 0.54, blue: 0.36, alpha: 0.42).cgColor)
            cg.setLineWidth(4.0)
            cg.strokeEllipse(in: dishRect)

            // 3. Chấm xúc xắc khoét lõm 3D (mặt 1 và 4 màu đỏ son ta truyền thống, các mặt khác màu mực tàu)
            let isRed = (face == 1 || face == 4)
            let pipBaseColor = isRed
                ? UIColor(red: 0.72, green: 0.11, blue: 0.10, alpha: 1.0)
                : UIColor(red: 0.16, green: 0.11, blue: 0.08, alpha: 1.0)
            let pipHighlightColor = isRed
                ? UIColor(red: 0.88, green: 0.24, blue: 0.20, alpha: 1.0)
                : UIColor(red: 0.32, green: 0.24, blue: 0.19, alpha: 1.0)

            let pipRadius: CGFloat = (face == 1) ? dim * 0.155 : dim * 0.098
            let lo: CGFloat = dim * 0.27
            let mid: CGFloat = dim * 0.50
            let hi: CGFloat = dim * 0.73

            let centers: [CGPoint] = {
                switch face {
                case 1: return [CGPoint(x: mid, y: mid)]
                case 2: return [CGPoint(x: hi, y: lo), CGPoint(x: lo, y: hi)]
                case 3: return [CGPoint(x: hi, y: lo), CGPoint(x: mid, y: mid), CGPoint(x: lo, y: hi)]
                case 4: return [CGPoint(x: lo, y: lo), CGPoint(x: hi, y: lo), CGPoint(x: lo, y: hi), CGPoint(x: hi, y: hi)]
                case 5: return [CGPoint(x: lo, y: lo), CGPoint(x: hi, y: lo), CGPoint(x: mid, y: mid), CGPoint(x: lo, y: hi), CGPoint(x: hi, y: hi)]
                default: return [
                    CGPoint(x: lo, y: lo), CGPoint(x: hi, y: lo),
                    CGPoint(x: lo, y: mid), CGPoint(x: hi, y: mid),
                    CGPoint(x: lo, y: hi), CGPoint(x: hi, y: hi)
                ]
                }
            }()

            for c in centers {
                let pipRect = CGRect(x: c.x - pipRadius, y: c.y - pipRadius, width: pipRadius * 2, height: pipRadius * 2)

                // Viền bắt sáng dưới-phải tạo cảm giác lỗ chấm khoét sâu vào khối ngà
                cg.setFillColor(UIColor(red: 1.0, green: 0.98, blue: 0.92, alpha: 0.72).cgColor)
                cg.fillEllipse(in: pipRect.offsetBy(dx: 2.2, dy: 2.6))

                // Đổ màu sơn chấm lõm có chiều sâu
                cg.saveGState()
                cg.addEllipse(in: pipRect)
                cg.clip()
                let pipColors = [pipBaseColor.cgColor, pipHighlightColor.cgColor] as CFArray
                if let pGrad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: pipColors, locations: [0.25, 1.0]) {
                    cg.drawRadialGradient(
                        pGrad,
                        startCenter: CGPoint(x: c.x - pipRadius * 0.25, y: c.y - pipRadius * 0.25),
                        startRadius: 0,
                        endCenter: CGPoint(x: c.x + pipRadius * 0.35, y: c.y + pipRadius * 0.35),
                        endRadius: pipRadius * 1.2,
                        options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
                    )
                }
                cg.restoreGState()

                // Bóng viền trên-trái bên trong hố chấm
                cg.setStrokeColor(UIColor.black.withAlphaComponent(0.32).cgColor)
                cg.setLineWidth(2.2)
                cg.strokeEllipse(in: pipRect.insetBy(dx: 1.0, dy: 1.0))
            }
        }
    }
}

// MARK: - Biểu tượng xúc xắc gọn nhẹ cho Sảnh Chính & Menu

private struct CNCompactDiceBadge: View {
    let value: Int
    let size: CGFloat

    var body: some View {
        let corner = size * 0.22
        let isRed = (value == 1 || value == 4)
        let pipColor = isRed
            ? Color(red: 0.70, green: 0.11, blue: 0.10)
            : Color(red: 0.16, green: 0.11, blue: 0.08)
        let pipSize = value == 1 ? size * 0.26 : size * 0.165

        let activePositions: Set<Int> = {
            switch value {
            case 1: return [4]
            case 2: return [2, 6]
            case 3: return [2, 4, 6]
            case 4: return [0, 2, 6, 8]
            case 5: return [0, 2, 4, 6, 8]
            default: return [0, 2, 3, 5, 6, 8]
            }
        }()

        ZStack {
            RoundedRectangle(cornerRadius: corner, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.96, green: 0.92, blue: 0.83),
                            Color(red: 0.88, green: 0.81, blue: 0.67)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: corner, style: .continuous)
                        .strokeBorder(FolkTheme.warmGold.opacity(0.75), lineWidth: 1.2)
                )
                .shadow(color: Color.black.opacity(0.42), radius: 3, y: 2)

            VStack(spacing: 0) {
                ForEach(0..<3, id: \.self) { row in
                    HStack(spacing: 0) {
                        ForEach(0..<3, id: \.self) { col in
                            let idx = row * 3 + col
                            ZStack {
                                if activePositions.contains(idx) {
                                    Circle()
                                        .fill(pipColor)
                                        .frame(width: pipSize, height: pipSize)
                                }
                            }
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        }
                    }
                }
            }
            .frame(width: size * 0.72, height: size * 0.72)
        }
        .frame(width: size, height: size)
    }
}
