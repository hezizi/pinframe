import CoreGraphics

/// 一次确认的选区。
public struct Selection: Equatable, Sendable {
    public var displayID: UInt32
    /// 显示器内坐标（点，原点左上），已对齐像素。
    public var rectInDisplay: CGRect
    /// 确认时这块屏幕的全局 frame，用来把贴图放回原位。
    public var screenFrame: CGRect
    public var scale: CGFloat

    public init(displayID: UInt32, rectInDisplay: CGRect, screenFrame: CGRect, scale: CGFloat) {
        self.displayID = displayID
        self.rectInDisplay = rectInDisplay
        self.screenFrame = screenFrame
        self.scale = scale
    }
}
