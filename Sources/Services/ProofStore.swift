import Foundation
import UIKit

/// 留证图片的本地存放：照片与时间水印凭证都写进 Application Support/MustDoProofs。
///
/// 图片永远不出这台设备，也没有任何上传路径。
enum ProofStore {
    static let folderName = "MustDoProofs"

    static var folderURL: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        let dir = base.appendingPathComponent(folderName, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    static func url(for filename: String) -> URL {
        folderURL.appendingPathComponent(filename)
    }

    static func loadImage(_ filename: String?) -> UIImage? {
        guard let filename, !filename.isEmpty else { return nil }
        return UIImage(contentsOfFile: url(for: filename).path)
    }

    static func save(_ data: Data, filename: String) throws {
        try data.write(to: url(for: filename), options: .atomic)
    }

    static func delete(_ filename: String?) {
        guard let filename, !filename.isEmpty else { return }
        try? FileManager.default.removeItem(at: url(for: filename))
    }

    static func byteSize(of filename: String?) -> Int {
        guard let filename, !filename.isEmpty else { return 0 }
        let attributes = try? FileManager.default.attributesOfItem(atPath: url(for: filename).path)
        return (attributes?[.size] as? NSNumber)?.intValue ?? 0
    }

    /// 把照片压到长边 1000、JPEG 0.72，与 Mini-App 的压缩参数一致。
    static func compress(_ data: Data, maxSide: CGFloat = 1000, quality: CGFloat = 0.72) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let size = image.size
        guard size.width > 0, size.height > 0 else { return nil }
        let scale = min(1, maxSide / max(size.width, size.height))
        if scale >= 1, let plain = image.jpegData(compressionQuality: quality) {
            return plain
        }
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        let resized = renderer.image { _ in
            UIColor.white.setFill()
            UIBezierPath(rect: CGRect(origin: .zero, size: target)).fill()
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: quality)
    }

    /// 生成一张 760×560 的「本机时间凭证」图：米纸底纹、双线朱框、朱红落章与时间。
    ///
    /// 版式与 Mini-App 的 `textProof()` canvas 一致；用固定浅色纸面，保证凭证图始终清楚。
    static func makeTimeCredential(itemName: String, subtitle: String, date: Date) -> Data? {
        let W: CGFloat = 760
        let H: CGFloat = 560
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: W, height: H), format: format)

        let image = renderer.image { context in
            let cg = context.cgContext
            let paper = UIColor(hex: "FDF9F0")
            let ink = UIColor(hex: "231A12")
            let muted = UIColor(hex: "8D7B64")
            let seal = UIColor(hex: "B23226")

            // 纸面
            paper.setFill()
            UIBezierPath(rect: CGRect(x: 0, y: 0, width: W, height: H)).fill()

            // 横向细纹
            let lineColor = UIColor(red: 122 / 255, green: 96 / 255, blue: 58 / 255, alpha: 0.12)
            lineColor.setStroke()
            var y: CGFloat = 0
            while y < H {
                let path = UIBezierPath()
                path.move(to: CGPoint(x: 0, y: y + 0.5))
                path.addLine(to: CGPoint(x: W, y: y + 0.5))
                path.lineWidth = 1
                path.stroke()
                y += 4
            }

            // 双线朱框
            seal.setStroke()
            let outer = UIBezierPath(rect: CGRect(x: 28, y: 28, width: W - 56, height: H - 56))
            outer.lineWidth = 3
            outer.stroke()
            UIColor(red: 178 / 255, green: 50 / 255, blue: 38 / 255, alpha: 0.4).setStroke()
            let inner = UIBezierPath(rect: CGRect(x: 38, y: 38, width: W - 76, height: H - 76))
            inner.lineWidth = 1
            inner.stroke()

            // 眉题
            draw("MUSTDO · 本机时间凭证",
                 at: CGPoint(x: 62, y: 76),
                 font: .systemFont(ofSize: 20, weight: .semibold),
                 color: muted)

            // 核对项名称
            let trimmed = itemName.count > 12 ? String(itemName.prefix(12)) + "…" : itemName
            draw(trimmed,
                 at: CGPoint(x: 62, y: 132),
                 font: .systemFont(ofSize: 44, weight: .bold),
                 color: ink)

            // 副标题
            draw(subtitle.isEmpty ? "核对项" : subtitle,
                 at: CGPoint(x: 62, y: 192),
                 font: .systemFont(ofSize: 22, weight: .semibold),
                 color: muted)

            // 大号时间
            draw(DateText.time(date),
                 at: CGPoint(x: 62, y: 250),
                 font: .monospacedSystemFont(ofSize: 68, weight: .bold),
                 color: ink)

            // 日期与星期
            draw("\(DateText.dotDate(date))  \(DateText.weekdayCN(date))",
                 at: CGPoint(x: 62, y: 332),
                 font: .monospacedSystemFont(ofSize: 24, weight: .semibold),
                 color: muted)

            // 落款
            draw("已确认 · 无需再回去看",
                 at: CGPoint(x: 62, y: H - 98),
                 font: .systemFont(ofSize: 26, weight: .bold),
                 color: seal)

            // 右下角旋转的圆章
            cg.saveGState()
            cg.translateBy(x: W - 168, y: 148)
            cg.rotate(by: -0.12)

            seal.setStroke()
            let ring = UIBezierPath(arcCenter: .zero, radius: 74, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            ring.lineWidth = 7
            ring.stroke()

            let dashed = UIBezierPath(arcCenter: .zero, radius: 58, startAngle: 0, endAngle: .pi * 2, clockwise: true)
            dashed.lineWidth = 3
            dashed.setLineDash([6, 9], count: 2, phase: 0)
            dashed.stroke()

            let check = UIBezierPath()
            check.move(to: CGPoint(x: -30, y: 4))
            check.addLine(to: CGPoint(x: -6, y: 30))
            check.addLine(to: CGPoint(x: 34, y: -24))
            check.lineWidth = 11
            check.lineCapStyle = .round
            check.lineJoinStyle = .round
            check.stroke()

            let stampText = DateText.hourMinute(date)
            let stampAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.monospacedSystemFont(ofSize: 20, weight: .bold),
                .foregroundColor: seal
            ]
            let stampSize = (stampText as NSString).size(withAttributes: stampAttrs)
            (stampText as NSString).draw(at: CGPoint(x: -stampSize.width / 2, y: 96 - stampSize.height / 2),
                                         withAttributes: stampAttrs)

            cg.restoreGState()
        }
        return image.jpegData(compressionQuality: 0.86)
    }

    private static func draw(_ text: String, at point: CGPoint, font: UIFont, color: UIColor) {
        let attributes: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        (text as NSString).draw(at: point, withAttributes: attributes)
    }
}
