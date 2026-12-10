/// 拍屏时要排除的应用：定影自己（框选遮罩），和声影（录制红框、点击圆圈）。
public enum CaptureExclusion {
    public static let echoframeBundleID = "io.github.hezizi.echoframe"

    public static func excludes(bundleID: String?, processID: Int32, ownProcessID: Int32) -> Bool {
        processID == ownProcessID || bundleID == echoframeBundleID
    }
}
