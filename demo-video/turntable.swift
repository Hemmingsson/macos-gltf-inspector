// Generate the demo's model footage with glTF Inspector's Metal renderer.
// Run from the repository root via demo-video/turntable.sh.
import AppKit
import GLTFCore
import Renderer

@main struct DemoTurntable {
    @MainActor static func main() async throws {
        let view = try ModelView(renderer: MetalRenderer())
        // Hi-res Retina canvas (2× the on-screen 744×668 slot) at 120 fps for a 15 s orbit.
        let width = 1488, height = 1336, frames = 1800
        view.frame = CGRect(x: 0, y: 0, width: width, height: height)
        var options = ViewOptions(fieldOfView: 35, showsFloor: true)
        options.look.background = .init(red: 0.92, green: 0.94, blue: 0.94, alpha: 1)
        try await view.load(URL(fileURLWithPath: CommandLine.arguments[1]), options: options)
        view.show(.isometric)
        view.zoom(by: 0.48)
        // Match the demo timeline: wireframe at 7.2 s, shaded again at 10.7 s.
        let wireframeAt = Int(7.2 / 15.0 * Double(frames))
        let shadedAt = Int(10.7 / 15.0 * Double(frames))
        for index in 0..<frames {
            if index == wireframeAt || index == shadedAt {
                options.viewMode = index == wireframeAt ? .wireframe : .shaded
                try await view.apply(options)
            }
            let image = try view.image(width: width, height: height)
            try autoreleasepool {
                guard let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
                else { throw CocoaError(.fileWriteUnknown) }
                try FileHandle.standardOutput.write(contentsOf: data)
            }
            view.orbit(dx: -360 * .pi / Double(frames), dy: 0)
        }
    }
}
