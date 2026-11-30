import SwiftUI
import UIKit

/// A burst of confetti from the top of the screen, for finishing the day's last game.
struct Confetti: UIViewRepresentable {
    func makeUIView(context: Context) -> ConfettiView { ConfettiView() }
    func updateUIView(_ view: ConfettiView, context: Context) {}
}

final class ConfettiView: UIView {
    private let emitter = CAEmitterLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        let colors: [UInt32] = [0xE8590C, 0xFF922B, 0x2B8A3E, 0x69DB7C, 0x4DABF7, 0xF06595, 0xFCC419]
        emitter.emitterShape = .line
        emitter.emitterCells = colors.flatMap { color in
            [Self.piece(CGSize(width: 9, height: 5), color: color), Self.piece(CGSize(width: 6, height: 6), color: color)]
        }
        layer.addSublayer(emitter)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func layoutSubviews() {
        super.layoutSubviews()
        emitter.emitterPosition = CGPoint(x: bounds.midX, y: -10)
        emitter.emitterSize = CGSize(width: bounds.width, height: 1)
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else { return }
        // One burst, then the pieces fall away.
        emitter.beginTime = CACurrentMediaTime()
        emitter.birthRate = 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [emitter] in emitter.birthRate = 0 }
    }

    private static func piece(_ size: CGSize, color: UInt32) -> CAEmitterCell {
        let cell = CAEmitterCell()
        cell.contents = UIGraphicsImageRenderer(size: size).image { context in
            UIColor(hex: color).setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }.cgImage
        cell.birthRate = 9
        cell.lifetime = 5
        cell.velocity = 260
        cell.velocityRange = 120
        cell.emissionLongitude = .pi
        cell.emissionRange = .pi / 5
        cell.yAcceleration = 220
        cell.spin = 3
        cell.spinRange = 6
        cell.scale = 1.2
        cell.scaleRange = 0.5
        cell.alphaSpeed = -0.15
        return cell
    }
}
