// Offscreen source footage for the Finder demo compositions.
import AppKit
import GLTFCore
import Renderer

@main struct FinderModels {
    @MainActor static func main() async throws {
        let source = URL(fileURLWithPath: CommandLine.arguments[1])
        let output = URL(fileURLWithPath: CommandLine.arguments[2])
        let view = try ModelView(renderer: MetalRenderer())
        view.frame = CGRect(x: 0, y: 0, width: 1040, height: 760)
        var options = ViewOptions(fieldOfView: 35, showsFloor: false)
        try await view.load(source, options: options)
        view.show(source.lastPathComponent == "punsch-roll.glb" ? .right : .isometric)
        view.zoom(by: source.lastPathComponent == "punsch-roll.glb" ? 0.95 : 0.65)
        let thumbnail = try view.image(width: 1040, height: 760)
        try NSBitmapImageRep(cgImage: thumbnail).representation(using: .png, properties: [:])!.write(to: output)
        options.showsFloor = true
        try await view.apply(options)
        var cachedPNG: Data?
        for frame in 0..<180 {
            let t = Double(frame) / 60
            let moving = t >= 0.6 && t < 1.4
            if moving { view.orbit(dx: 0.003, dy: 0) }
            if cachedPNG == nil || moving {
                let image = try view.image(width: 1040, height: 760)
                cachedPNG = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])!
            }
            try FileHandle.standardOutput.write(contentsOf: cachedPNG!)
        }
    }
}
