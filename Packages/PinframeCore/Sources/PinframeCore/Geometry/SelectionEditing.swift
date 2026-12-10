import CoreGraphics

public enum SelectionHandle: CaseIterable, Sendable {
    case topLeft, topRight, bottomLeft, bottomRight
}

/// 框选时的拖框、调角、移动。坐标是显示器内坐标（原点左上，y 向下），结果都限制在 bounds 内。
public enum SelectionEditing {
    /// 按下到松开移动不超过 3 pt，视为点一下。
    public static let clickTolerance: CGFloat = 3

    public static func rect(from start: CGPoint, to end: CGPoint, within bounds: CGRect) -> CGRect {
        let a = clamp(start, to: bounds), b = clamp(end, to: bounds)
        return CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y))
    }

    /// 拖动某个角：对角固定，拖过对角时选区翻转；宽高不小于 32 pt（不会缩到被当成误操作）。
    public static func resize(_ rect: CGRect, handle: SelectionHandle, to point: CGPoint,
                              within bounds: CGRect) -> CGRect {
        // 对角，以及被拖的角原本在对角的哪一侧（-1 左/上，+1 右/下）
        let (opposite, side): (CGPoint, (x: CGFloat, y: CGFloat))
        switch handle {
        case .topLeft: (opposite, side) = (CGPoint(x: rect.maxX, y: rect.maxY), (-1, -1))
        case .topRight: (opposite, side) = (CGPoint(x: rect.minX, y: rect.maxY), (1, -1))
        case .bottomLeft: (opposite, side) = (CGPoint(x: rect.maxX, y: rect.minY), (-1, 1))
        case .bottomRight: (opposite, side) = (CGPoint(x: rect.minX, y: rect.minY), (1, 1))
        }
        let p = clamp(point, to: bounds)
        let (x, w) = span(from: opposite.x, to: p.x, side: side.x, lo: bounds.minX, hi: bounds.maxX)
        let (y, h) = span(from: opposite.y, to: p.y, side: side.y, lo: bounds.minY, hi: bounds.maxY)
        return CGRect(x: x, y: y, width: w, height: h)
    }

    /// 一个方向上从固定边 from 到 to 的区间，长度至少 32；这一侧放不下时改到另一侧。
    private static func span(from: CGFloat, to: CGFloat, side: CGFloat, lo: CGFloat, hi: CGFloat)
        -> (origin: CGFloat, length: CGFloat) {
        let minimum = CaptureGeometry.minimumSelectionPoints
        var end = to
        if abs(to - from) < minimum {
            let direction = to == from ? side : (to > from ? 1 : -1)
            end = from + direction * minimum
            if end < lo || end > hi { end = from - direction * minimum }
        }
        return (min(from, end), abs(end - from))
    }

    /// 整体移动，大小不变，碰到边就停住。
    public static func move(_ rect: CGRect, by delta: CGVector, within bounds: CGRect) -> CGRect {
        let x = min(max(rect.minX + delta.dx, bounds.minX), bounds.maxX - rect.width)
        let y = min(max(rect.minY + delta.dy, bounds.minY), bounds.maxY - rect.height)
        return CGRect(x: x, y: y, width: rect.width, height: rect.height)
    }

    private static func clamp(_ p: CGPoint, to bounds: CGRect) -> CGPoint {
        CGPoint(x: min(max(p.x, bounds.minX), bounds.maxX), y: min(max(p.y, bounds.minY), bounds.maxY))
    }
}
