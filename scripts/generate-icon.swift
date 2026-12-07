import AppKit

let size = 1024
let space = CGColorSpace(name: CGColorSpace.sRGB)!
let context = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8,
                        bytesPerRow: 0, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
let blues = [CGColor(srgbRed: 0.04, green: 0.24, blue: 0.77, alpha: 1),
             CGColor(srgbRed: 0.09, green: 0.53, blue: 0.99, alpha: 1)]
let background = CGGradient(colorsSpace: space, colors: blues as CFArray, locations: [0, 1])!
context.drawLinearGradient(background, start: CGPoint(x: 65, y: 0), end: CGPoint(x: 960, y: 1024),
                           options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])

context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
context.move(to: CGPoint(x: 587, y: 798))
context.addLine(to: CGPoint(x: 270, y: 455))
context.addLine(to: CGPoint(x: 473, y: 455))
context.addLine(to: CGPoint(x: 421, y: 224))
context.addLine(to: CGPoint(x: 752, y: 574))
context.addLine(to: CGPoint(x: 552, y: 574))
context.closePath()
context.fillPath()

let bitmap = NSBitmapImageRep(cgImage: context.makeImage()!)
let url = URL(fileURLWithPath: "Thor/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
try bitmap.representation(using: .png, properties: [:])!.write(to: url)
