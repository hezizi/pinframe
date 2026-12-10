import Foundation

/// 截图保存位置和文件名：~/Pictures/定影/Pinframe-YYYYMMDD-HHmmss.png，重名加 -2、-3。
public enum PinframeNaming {
    public static let folderName = "定影"

    public static func outputDirectory(picturesDirectory: URL) -> URL {
        picturesDirectory.appending(path: folderName, directoryHint: .isDirectory)
    }

    public static func screenshotURL(in directory: URL, date: Date, timeZone: TimeZone,
                                     fileExists: (URL) -> Bool) -> URL {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = timeZone
        f.dateFormat = "yyyyMMdd-HHmmss"
        let baseName = "Pinframe-\(f.string(from: date))"
        var candidate = directory.appending(path: "\(baseName).png")
        var n = 2
        while fileExists(candidate) {
            candidate = directory.appending(path: "\(baseName)-\(n).png")
            n += 1
        }
        return candidate
    }
}
