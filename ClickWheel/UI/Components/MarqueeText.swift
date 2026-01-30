import SwiftUI
import MarqueeLabel

struct MarqueeText: UIViewRepresentable {
    let text: String
    let font: UIFont
    let color: UIColor
    var fadeLength: CGFloat = 10
    var speed: MarqueeLabel.SpeedLimit = .duration(7)
    var leadingBuffer: CGFloat = 0

    func makeUIView(context: Context) -> MarqueeLabel {
        let label = MarqueeLabel()

        label.translatesAutoresizingMaskIntoConstraints = false
        label.type = .continuous
        label.animationCurve = .linear

        label.speed = speed
        label.fadeLength = fadeLength
        label.leadingBuffer = leadingBuffer
        label.trailingBuffer = leadingBuffer

        label.textColor = color
        label.font = font
        label.textAlignment = .left
        label.lineBreakMode = .byClipping

        // Let SwiftUI constrain the width
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        label.setContentHuggingPriority(.defaultLow, for: .horizontal)

        return label
    }

    func updateUIView(_ uiView: MarqueeLabel, context: Context) {
        uiView.text = text
        uiView.font = font
        uiView.textColor = color
    }
}
