#!/usr/bin/swift
import AppKit

// Use the source PNG to generate AppIcon.icns
let scriptDir = URL(fileURLWithPath: CommandLine.arguments[0]).deletingLastPathComponent()
let projectRoot = scriptDir.deletingLastPathComponent()
let sourcePNG = projectRoot.appendingPathComponent("image-sync.png")

guard let sourceImage = NSImage(contentsOf: sourcePNG) else {
    print("Error: Could not load \(sourcePNG.path)")
    exit(1)
}

let iconSet = NSTemporaryDirectory() + "AppIcon.iconset/"
try? FileManager.default.createDirectory(atPath: iconSet, withIntermediateDirectories: true)

let sizes: [(Int, String)] = [
    (16,   "icon_16x16"),
    (32,   "icon_16x16@2x"),
    (32,   "icon_32x32"),
    (64,   "icon_32x32@2x"),
    (128,  "icon_128x128"),
    (256,  "icon_128x128@2x"),
    (256,  "icon_256x256"),
    (512,  "icon_256x256@2x"),
    (512,  "icon_512x512"),
    (1024, "icon_512x512@2x"),
]

for (size, name) in sizes {
    let s = CGFloat(size)
    let resized = NSImage(size: NSSize(width: s, height: s))
    resized.lockFocus()
    sourceImage.draw(in: NSRect(x: 0, y: 0, width: s, height: s),
                     from: .zero, operation: .copy, fraction: 1.0)
    resized.unlockFocus()
    guard let cgImg = resized.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
    let rep = NSBitmapImageRep(cgImage: cgImg)
    rep.size = NSSize(width: s, height: s)
    guard let png = rep.representation(using: .png, properties: [:]) else { continue }
    try! png.write(to: URL(fileURLWithPath: iconSet + name + ".png"))
}

let outPath = scriptDir.appendingPathComponent("AppIcon.icns").path
let task = Process()
task.launchPath = "/usr/bin/iconutil"
task.arguments = ["-c", "icns", iconSet, "-o", outPath]
task.launch()
task.waitUntilExit()

if task.terminationStatus == 0 {
    print("OK: \(outPath)")
} else {
    print("Error: iconutil failed")
    exit(1)
}
