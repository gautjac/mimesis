import UIKit

/// Composes a single shareable "diptych" image from a saved pairing: the user's photo beside
/// the matched artwork, on a bone mat, captioned with the cartel (title, artist, year,
/// movement) and the "why" line — a little museum placard you can text to a friend. If no
/// artwork image was resolved, the artwork side becomes a tasteful text panel instead, so the
/// share never carries a broken or fake picture.
enum DiptychImage {

    // Gallery palette, in UIKit form.
    private static let bone = UIColor(red: 0.957, green: 0.937, blue: 0.894, alpha: 1)
    private static let wall = UIColor(red: 0.145, green: 0.200, blue: 0.169, alpha: 1)
    private static let ink = UIColor(red: 0.114, green: 0.149, blue: 0.129, alpha: 1)
    private static let inkDim = UIColor(red: 0.114, green: 0.149, blue: 0.129, alpha: 0.66)
    private static let gold = UIColor(red: 0.878, green: 0.737, blue: 0.431, alpha: 1)
    private static let oxblood = UIColor(red: 0.369, green: 0.118, blue: 0.125, alpha: 1)

    /// Render the diptych. `artwork` may be nil — then the right panel is a text cartel.
    static func make(photo: UIImage, artwork: UIImage?, pairing: Pairing) -> UIImage {
        let W: CGFloat = 1200
        let margin: CGFloat = 64
        let gutter: CGFloat = 36
        let paneW = (W - margin * 2 - gutter) / 2
        let paneH = paneW            // square panes
        let topPad: CGFloat = 96
        let capTop = topPad + paneH + 44
        let capHeight: CGFloat = 300
        let H = capTop + capHeight

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 2
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: W, height: H), format: format)

        return renderer.image { ctx in
            let cg = ctx.cgContext

            // Wall ground.
            wall.setFill()
            cg.fill(CGRect(x: 0, y: 0, width: W, height: H))

            // Header: the wordmark.
            drawCentered("MIMÉSIS", in: CGRect(x: 0, y: 34, width: W, height: 40),
                         font: serif(30, .semibold), color: gold, tracking: 6)

            // Left pane: the user's photo.
            let leftRect = CGRect(x: margin, y: topPad, width: paneW, height: paneH)
            drawFramed(photo, in: leftRect, cg: cg)
            drawCaption("TON REGARD", under: leftRect)

            // Right pane: the artwork (or a text cartel).
            let rightRect = CGRect(x: margin + paneW + gutter, y: topPad, width: paneW, height: paneH)
            if let artwork {
                drawFramed(artwork, in: rightRect, cg: cg)
            } else {
                drawTextPane(pairing, in: rightRect, cg: cg)
            }
            drawCaption("SON ÉCHO", under: rightRect)

            // Caption block — the cartel.
            let capRect = CGRect(x: margin, y: capTop, width: W - margin * 2, height: capHeight)
            drawCartel(pairing, in: capRect)
        }
    }

    // MARK: pieces

    private static func drawFramed(_ image: UIImage, in rect: CGRect, cg: CGContext) {
        // Bone mat.
        bone.setFill()
        cg.fill(rect)
        // Aspect-fill the image inside an inset window.
        let inset: CGFloat = 16
        let window = rect.insetBy(dx: inset, dy: inset)
        cg.saveGState()
        cg.clip(to: window)
        let scale = max(window.width / image.size.width, window.height / image.size.height)
        let drawW = image.size.width * scale
        let drawH = image.size.height * scale
        let drawRect = CGRect(x: window.midX - drawW / 2, y: window.midY - drawH / 2, width: drawW, height: drawH)
        image.draw(in: drawRect)
        cg.restoreGState()
        // Thin gold frame.
        gold.setStroke()
        cg.setLineWidth(3)
        cg.stroke(rect.insetBy(dx: 1.5, dy: 1.5))
    }

    private static func drawTextPane(_ pairing: Pairing, in rect: CGRect, cg: CGContext) {
        bone.setFill()
        cg.fill(rect)
        oxblood.setStroke()
        cg.setLineWidth(2)
        cg.stroke(rect.insetBy(dx: 18, dy: 18))
        let inner = rect.insetBy(dx: 40, dy: 40)
        let para = NSMutableParagraphStyle(); para.alignment = .center; para.lineBreakMode = .byWordWrapping
        let s = "« \(pairing.title) »\n\(pairing.artist)"
        let attr: [NSAttributedString.Key: Any] = [
            .font: serif(26, .regular), .foregroundColor: ink, .paragraphStyle: para,
        ]
        let size = (s as NSString).boundingRect(with: CGSize(width: inner.width, height: inner.height),
                                                options: [.usesLineFragmentOrigin], attributes: attr, context: nil)
        (s as NSString).draw(in: CGRect(x: inner.minX, y: inner.midY - size.height / 2, width: inner.width, height: size.height), withAttributes: attr)
    }

    private static func drawCaption(_ text: String, under rect: CGRect) {
        drawCentered(text, in: CGRect(x: rect.minX, y: rect.maxY + 8, width: rect.width, height: 26),
                     font: sans(13, .semibold), color: bone.withAlphaComponent(0.7), tracking: 3)
    }

    private static func drawCartel(_ pairing: Pairing, in rect: CGRect) {
        var y = rect.minY
        // Title (serif, gold).
        y += drawWrapped("« \(pairing.title) »", x: rect.minX, y: y, width: rect.width,
                         font: serif(34, .semibold), color: gold)
        y += 6
        // Attribution + movement.
        let sub = "\(pairing.attribution)  ·  \(pairing.movement)"
        y += drawWrapped(sub, x: rect.minX, y: y, width: rect.width,
                         font: sans(20, .regular), color: bone.withAlphaComponent(0.82))
        y += 16
        // The why.
        _ = drawWrapped(pairing.why, x: rect.minX, y: y, width: rect.width,
                        font: serifItalic(21), color: bone.withAlphaComponent(0.92))
    }

    // MARK: text utilities

    @discardableResult
    private static func drawWrapped(_ text: String, x: CGFloat, y: CGFloat, width: CGFloat,
                                    font: UIFont, color: UIColor) -> CGFloat {
        let para = NSMutableParagraphStyle(); para.lineBreakMode = .byWordWrapping; para.alignment = .left
        let attr: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color, .paragraphStyle: para]
        let bounds = (text as NSString).boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude),
                                                      options: [.usesLineFragmentOrigin], attributes: attr, context: nil)
        (text as NSString).draw(in: CGRect(x: x, y: y, width: width, height: ceil(bounds.height)), withAttributes: attr)
        return ceil(bounds.height)
    }

    private static func drawCentered(_ text: String, in rect: CGRect, font: UIFont, color: UIColor, tracking: CGFloat) {
        let para = NSMutableParagraphStyle(); para.alignment = .center
        let attr: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: color, .paragraphStyle: para, .kern: tracking,
        ]
        let bounds = (text as NSString).boundingRect(with: rect.size, options: [.usesLineFragmentOrigin], attributes: attr, context: nil)
        (text as NSString).draw(in: CGRect(x: rect.minX, y: rect.midY - bounds.height / 2, width: rect.width, height: bounds.height), withAttributes: attr)
    }

    // MARK: fonts

    private static func serif(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        if let d = base.fontDescriptor.withDesign(.serif) { return UIFont(descriptor: d, size: size) }
        return base
    }
    private static func serifItalic(_ size: CGFloat) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: .regular)
        if let d = base.fontDescriptor.withDesign(.serif)?.withSymbolicTraits(.traitItalic) {
            return UIFont(descriptor: d, size: size)
        }
        return base
    }
    private static func sans(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: weight)
    }
}
