import AppKit
import CoreGraphics
import CoreText
import Foundation
import ImageIO
import UniformTypeIdentifiers

let display = "Iowan Old Style" as CFString
let displayBold = "Iowan Old Style Bold" as CFString

func rgb ( _ r: CGFloat, _ g: CGFloat, _ b: CGFloat ) -> CGColor {
    CGColor ( red: r, green: g, blue: b, alpha: 1 )
}

let ground = rgb ( 0.078, 0.055, 0.035 )
let ivory = rgb ( 0.94, 0.90, 0.82 )
let gold = rgb ( 0.78, 0.64, 0.32 )
let muted = rgb ( 0.62, 0.54, 0.42 )
let chips = [
    rgb ( 0.42, 0.20, 0.55 ),
    rgb ( 0.93, 0.90, 0.82 ),
    rgb ( 0.70, 0.12, 0.12 ),
    rgb ( 0.16, 0.40, 0.24 ),
    rgb ( 0.78, 0.64, 0.32 ),
    rgb ( 0.12, 0.10, 0.10 ),
    rgb ( 0.76, 0.38, 0.55 )
]

func makeContext ( width: Int, height: Int ) -> CGContext {
    guard let ctx = CGContext (
        data: nil,
        width: width,
        height: height,
        bitsPerComponent: 8,
        bytesPerRow: 0,
        space: CGColorSpaceCreateDeviceRGB ( ),
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
    ) else {
        fputs ( "context failed\n", stderr )
        exit ( 1 )
    }
    return ctx
}

func drawCentered ( _ string: String, fontName: CFString, size: CGFloat, color: CGColor, top: CGFloat, width: CGFloat, ctx: CGContext ) -> CGFloat {
    let font = CTFontCreateWithName ( fontName, size, nil )
    let style = NSMutableParagraphStyle ( )
    style.alignment = .center
    let attrs: [ NSAttributedString.Key: Any ] = [
        .font: font,
        .foregroundColor: NSColor ( cgColor: color ) ?? NSColor.white,
        .paragraphStyle: style,
        .kern: size * 0.08
    ]
    let text = NSAttributedString ( string: string, attributes: attrs )
    let framesetter = CTFramesetterCreateWithAttributedString ( text )
    let bounds = CTFramesetterSuggestFrameSizeWithConstraints (
        framesetter,
        CFRange ( location: 0, length: text.length ),
        nil,
        CGSize ( width: width - 200, height: 2000 ),
        nil
    )
    let height = ceil ( bounds.height )
    let path = CGPath ( rect: CGRect ( x: 100, y: top - height, width: width - 200, height: height ), transform: nil )
    let frame = CTFramesetterCreateFrame ( framesetter, CFRange ( location: 0, length: text.length ), path, nil )
    CTFrameDraw ( frame, ctx )
    return height
}

func colorBand ( midY: CGFloat, canvasWidth: CGFloat, ctx: CGContext ) {
    let chip: CGFloat = 44
    let gap: CGFloat = 16
    let total = CGFloat ( chips.count ) * chip + CGFloat ( chips.count - 1 ) * gap
    var x = ( canvasWidth - total ) / 2
    for color in chips {
        ctx.setFillColor ( color )
        ctx.fill ( CGRect ( x: x, y: midY, width: chip, height: 10 ) )
        x += chip + gap
    }
}

func render ( width: Int, height: Int, _ body: ( CGContext, CGFloat ) -> Void ) -> CGImage {
    let ctx = makeContext ( width: width, height: height )
    ctx.setFillColor ( ground )
    ctx.fill ( CGRect ( x: 0, y: 0, width: width, height: height ) )
    body ( ctx, CGFloat ( height ) )
    guard let image = ctx.makeImage ( ) else {
        fputs ( "image failed\n", stderr )
        exit ( 1 )
    }
    return image
}

func writePNG ( _ image: CGImage, to url: URL ) {
    guard let dest = CGImageDestinationCreateWithURL ( url as CFURL, UTType.png.identifier as CFString, 1, nil ) else {
        fputs ( "destination failed\n", stderr )
        exit ( 1 )
    }
    CGImageDestinationAddImage ( dest, image, nil )
    if !CGImageDestinationFinalize ( dest ) {
        fputs ( "finalize failed\n", stderr )
        exit ( 1 )
    }
}

let out = URL ( fileURLWithPath: CommandLine.arguments [ 1 ] )
try FileManager.default.createDirectory ( at: out, withIntermediateDirectories: true )

let header = render ( width: 3840, height: 1646 ) { ctx, height in
    let kicker = "TRADITIONAL LATIN MASS"
    let title = "1962 Liturgical Ordo"
    let sub = "The daily ordo and the Mass propers."
    let kickerH = 50.0
    let titleH = 170.0
    let subH = 80.0
    let block = kickerH + 40 + titleH + 56 + 10 + 48 + subH
    var top = ( height + block ) / 2
    top -= drawCentered ( kicker, fontName: display, size: 36, color: gold, top: top, width: 3840, ctx: ctx )
    top -= 40
    top -= drawCentered ( title, fontName: displayBold, size: 148, color: ivory, top: top, width: 3840, ctx: ctx )
    top -= 56
    colorBand ( midY: top - 10, canvasWidth: 3840, ctx: ctx )
    top -= 58
    _ = drawCentered ( sub, fontName: display, size: 58, color: muted, top: top, width: 3840, ctx: ctx )
}

let search = render ( width: 3840, height: 2560 ) { ctx, height in
    let block: CGFloat = 70 + 30 + 230 + 64 + 10 + 56 + 90
    var top = ( height + block ) / 2
    top -= drawCentered ( "1962", fontName: display, size: 58, color: gold, top: top, width: 3840, ctx: ctx )
    top -= 30
    top -= drawCentered ( "Latin Mass", fontName: displayBold, size: 210, color: ivory, top: top, width: 3840, ctx: ctx )
    top -= 64
    colorBand ( midY: top - 10, canvasWidth: 3840, ctx: ctx )
    top -= 66
    _ = drawCentered ( "The ordo and the propers.", fontName: display, size: 68, color: muted, top: top, width: 3840, ctx: ctx )
}

writePNG ( header, to: out.appendingPathComponent ( "header.png" ) )
writePNG ( search, to: out.appendingPathComponent ( "search-results.png" ) )
print ( out.path )
