import UIKit

final class Haptics {
    static let shared = Haptics()

    private let impactLight = UIImpactFeedbackGenerator(style: .light)
    private let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private let impactHeavy = UIImpactFeedbackGenerator(style: .heavy)
    private let impactSoft = UIImpactFeedbackGenerator(style: .soft)
    private let impactRigid = UIImpactFeedbackGenerator(style: .rigid)
    private let selection = UISelectionFeedbackGenerator()
    private let notification = UINotificationFeedbackGenerator()

    private init() { }

    func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator: UIImpactFeedbackGenerator
        switch style {
        case .light: generator = impactLight
        case .medium: generator = impactMedium
        case .heavy: generator = impactHeavy
        case .soft: generator = impactSoft
        case .rigid: generator = impactRigid
        @unknown default: generator = impactMedium
        }
        generator.prepare()
        generator.impactOccurred()
    }

    func selectionChanged() {
        selection.prepare()
        selection.selectionChanged()
    }

    func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        notification.prepare()
        notification.notificationOccurred(type)
    }
}
