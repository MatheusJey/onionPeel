import ApplicationServices
import CoreGraphics
import Foundation

protocol WindowMutating {
    func setFrame(for element: AXUIElement, frame: CGRect) -> Bool
}

final class AXWindowMutator: WindowMutating {
    func setFrame(for element: AXUIElement, frame: CGRect) -> Bool {
        var mutableOrigin = frame.origin
        var mutableSize = frame.size

        guard
            let position = AXValueCreate(.cgPoint, &mutableOrigin),
            let size = AXValueCreate(.cgSize, &mutableSize)
        else {
            return false
        }

        let positionStatus = AXUIElementSetAttributeValue(
            element,
            kAXPositionAttribute as CFString,
            position
        )
        let sizeStatus = AXUIElementSetAttributeValue(
            element,
            kAXSizeAttribute as CFString,
            size
        )
        return positionStatus == .success && sizeStatus == .success
    }
}
