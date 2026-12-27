// render-app-icon.swift — Apple Music-inspired Kumone app icon, drawn with CoreGraphics.
//
// Usage:
//   xcrun swift Scripts/render-app-icon.swift <outdir>
//
// Writes three 1024x1024 PNGs:
//   Background.png  opaque coral-crimson gradient   -> AppIcon.icon/Assets/
//   Mark.png        transparent white beamed note   -> AppIcon.icon/Assets/
//   AppIcon.png     opaque composite, no alpha      -> ios/KumoneIOS/Assets.xcassets/AppIcon.appiconset/
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let size = 1024
let out = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ".")
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

func srgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat = 1) -> CGColor {
    CGColor(colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, components: [r, g, b, a])!
}
func hex(_ v: UInt32, _ a: CGFloat = 1) -> CGColor {
    srgb(CGFloat((v >> 16) & 0xff) / 255, CGFloat((v >> 8) & 0xff) / 255, CGFloat(v & 0xff) / 255, a)
}

func context(opaque: Bool) -> CGContext {
    let info: CGImageAlphaInfo = opaque ? .noneSkipLast : .premultipliedLast
    let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info.rawValue)!
    ctx.translateBy(x: 0, y: CGFloat(size))
    ctx.scaleBy(x: 1, y: -1)
    ctx.setAllowsAntialiasing(true)
    ctx.setShouldAntialias(true)
    return ctx
}

func drawBackground(_ ctx: CGContext) {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    // Apple Music style vibrant pink-coral to crimson gradient
    let base = CGGradient(
        colorsSpace: space,
        colors: [hex(0xFC5C7D), hex(0xFA233B), hex(0xD91636)] as CFArray,
        locations: [0.0, 0.52, 1.0]
    )!
    ctx.drawLinearGradient(base, start: CGPoint(x: 512, y: 0), end: CGPoint(x: 512, y: CGFloat(size)), options: [])
    // Subtle top sheen
    let sheen = CGGradient(
        colorsSpace: space,
        colors: [hex(0xFFFFFF, 0.14), hex(0xFFFFFF, 0.0)] as CFArray,
        locations: [0.0, 0.45]
    )!
    ctx.drawLinearGradient(sheen, start: CGPoint(x: 512, y: 0), end: CGPoint(x: 512, y: CGFloat(size)), options: [])
}

func makeBeamedNotePath() -> CGPath {
    // Classic Apple Music double beamed eighth-note proportions on 1024x1024 grid.
    // Visual bounding box roughly x: 220..760, y: 205..820 (slightly left-shifted for optical balance).
    let path = CGMutablePath()

    let stemWidth: CGFloat = 68
    let leftStemRightX: CGFloat = 436
    let leftStemLeftX: CGFloat = leftStemRightX - stemWidth

    let rightStemRightX: CGFloat = 758
    let rightStemLeftX: CGFloat = rightStemRightX - stemWidth

    // Slanted top beam (rises from left to right)
    let beamHeight: CGFloat = 112
    let beamTopLeftY: CGFloat = 266
    let beamTopRightY: CGFloat = 198
    let cornerR: CGFloat = 24

    // Stem bottoms tuck smoothly inside the right edge of each notehead
    let leftHeadCenter = CGPoint(x: 322, y: 726)
    let rightHeadCenter = CGPoint(x: 644, y: 660)
    let headRx: CGFloat = 114
    let headRy: CGFloat = 88
    let headAngle: CGFloat = -0.26 // ~ -15 degrees

    // 1. Draw the unified top beam + two stems as one crisp polygon with rounded top corners
    let framePath = CGMutablePath()
    // Start at bottom-left of left stem (tucked cleanly inside notehead)
    framePath.move(to: CGPoint(x: leftStemLeftX, y: leftHeadCenter.y - 12))
    // Up left outer edge to top-left corner of beam
    framePath.addArc(
        tangent1End: CGPoint(x: leftStemLeftX, y: beamTopLeftY),
        tangent2End: CGPoint(x: rightStemRightX, y: beamTopRightY),
        radius: cornerR
    )
    // Across top of beam to top-right corner
    framePath.addArc(
        tangent1End: CGPoint(x: rightStemRightX, y: beamTopRightY),
        tangent2End: CGPoint(x: rightStemRightX, y: rightHeadCenter.y - 12),
        radius: cornerR
    )
    // Down right outer edge of right stem
    framePath.addLine(to: CGPoint(x: rightStemRightX, y: rightHeadCenter.y - 12))
    // Bottom of right stem
    framePath.addLine(to: CGPoint(x: rightStemLeftX, y: rightHeadCenter.y - 12))
    // Up inner edge of right stem to underside of beam
    let rightBeamBottomY = beamTopRightY + beamHeight + (rightStemRightX - rightStemLeftX) * ((beamTopLeftY - beamTopRightY) / (rightStemRightX - leftStemLeftX))
    let leftBeamBottomY = beamTopLeftY + beamHeight - (leftStemRightX - leftStemLeftX) * ((beamTopLeftY - beamTopRightY) / (rightStemRightX - leftStemLeftX))
    framePath.addArc(
        tangent1End: CGPoint(x: rightStemLeftX, y: rightBeamBottomY),
        tangent2End: CGPoint(x: leftStemRightX, y: leftBeamBottomY),
        radius: 14
    )
    framePath.addArc(
        tangent1End: CGPoint(x: leftStemRightX, y: leftBeamBottomY),
        tangent2End: CGPoint(x: leftStemRightX, y: leftHeadCenter.y - 12),
        radius: 14
    )
    // Down inner edge of left stem
    framePath.addLine(to: CGPoint(x: leftStemRightX, y: leftHeadCenter.y - 12))
    framePath.closeSubpath()

    path.addPath(framePath)

    // 2. Left tilted oval notehead
    var tLeft = CGAffineTransform(translationX: leftHeadCenter.x, y: leftHeadCenter.y)
        .rotated(by: headAngle)
    let leftOval = CGPath(
        ellipseIn: CGRect(x: -headRx, y: -headRy, width: headRx * 2, height: headRy * 2),
        transform: &tLeft
    )
    path.addPath(leftOval)

    // 3. Right tilted oval notehead
    var tRight = CGAffineTransform(translationX: rightHeadCenter.x, y: rightHeadCenter.y)
        .rotated(by: headAngle)
    let rightOval = CGPath(
        ellipseIn: CGRect(x: -headRx, y: -headRy, width: headRx * 2, height: headRy * 2),
        transform: &tRight
    )
    path.addPath(rightOval)

    return path
}

func drawMusicNote(_ ctx: CGContext, withShadow: Bool) {
    let notePath = makeBeamedNotePath()
    ctx.saveGState()
    if withShadow {
        ctx.setShadow(offset: CGSize(width: 0, height: 14), blur: 28, color: hex(0x6E0014, 0.24))
    }
    ctx.addPath(notePath)
    ctx.setFillColor(hex(0xFFFFFF))
    ctx.fillPath()
    ctx.restoreGState()
}

func write(_ ctx: CGContext, _ name: String) {
    let image = ctx.makeImage()!
    let url = out.appendingPathComponent(name)
    let dest = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
    CGImageDestinationAddImage(dest, image, nil)
    CGImageDestinationFinalize(dest)
    print("wrote \(url.path)")
}

let bg = context(opaque: true); drawBackground(bg); write(bg, "Background.png")
let mark = context(opaque: false); drawMusicNote(mark, withShadow: false); write(mark, "Mark.png")
let composite = context(opaque: true); drawBackground(composite); drawMusicNote(composite, withShadow: true); write(composite, "AppIcon.png")
