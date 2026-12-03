// Generate the demo's model footage with glTF Inspector's Metal renderer.
// Run from the repository root via demo-video/turntable.sh.
import AppKit
import GLTFCore
import Renderer

@main struct DemoTurntable {
    @MainActor static func main() async throws {
        let view = try ModelView(renderer: MetalRenderer())
        // Hi-res Retina canvas (2× the on-screen 744×668 slot) at 120 fps for the 15 s demo.
        let width = 1488, height = 1336, frames = 1800
        view.frame = CGRect(x: 0, y: 0, width: width, height: height)
        var options = ViewOptions(fieldOfView: 35, showsFloor: true)
        options.look.background = .init(red: 0.92, green: 0.94, blue: 0.94, alpha: 1)
        try await view.load(URL(fileURLWithPath: CommandLine.arguments[1]), options: options)
        view.show(.isometric)
        view.zoom(by: 0.48)
        var cachedPNG: Data?
        for index in 0..<frames {
            var changed = index == 0
            let t = Double(index) / 120
            var next = options
            next.viewMode = t >= 6 && t < 7.2 ? .wireframe : .shaded
            next.isOrthographic = t >= 10.5
            next.look.background = t >= 8 && t < 9.5
                ? .init(red: 0.12, green: 0.12, blue: 0.13, alpha: 1)
                : .init(red: 0.92, green: 0.94, blue: 0.94, alpha: 1)
            next.look.environment = t >= 13.7 ? .colorfulStudio : (t >= 12.2 ? .field : .studioNeutral)
            if next != options { try await view.apply(next); options = next; changed = true }
            // Same sine-eased drag windows as the cursor; no idle auto-orbit.
            for (start, dx, dy) in [(0.6, 70.0, -12.0), (14.0, -42.0, 8.0)] {
                func progress(_ time: Double) -> Double {
                    let p = min(1, max(0, (time - start) / 0.7))
                    return (1 - cos(p * .pi)) / 2
                }
                let delta = progress(t) - progress(t - 1 / 120)
                if delta != 0 {
                    view.orbit(dx: dx * delta * 0.005, dy: dy * delta * 0.005)
                    changed = true
                }
            }
            if changed || cachedPNG == nil {
                let image = try view.image(width: width, height: height)
                cachedPNG = try autoreleasepool {
                    guard let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
                    else { throw CocoaError(.fileWriteUnknown) }
                    return data
                }
            }
            try FileHandle.standardOutput.write(contentsOf: cachedPNG!)
        }
    }
}
