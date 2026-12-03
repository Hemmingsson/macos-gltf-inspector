// Generate the demo's model footage with glTF Inspector's Metal renderer.
import AppKit
import GLTFCore
import Renderer
import simd

@main struct DemoTurntable {
    @MainActor static func main() async throws {
        let renderer = try MetalRenderer()
        let source = URL(fileURLWithPath: CommandLine.arguments[1])
        try await renderer.load(url: source)
        guard let originalScene = renderer.scene else { throw CocoaError(.fileReadCorruptFile) }
        let originalCenter = (originalScene.boundsMin + originalScene.boundsMax) / 2
        // Stage a copy at the floor origin; the supplied model and renderer stay unchanged.
        let staged = try centeredCopy(source, offset: SIMD3(-originalCenter.x, 0, -originalCenter.z))
        defer { try? FileManager.default.removeItem(at: staged) }
        try await renderer.load(url: staged)
        guard let scene = renderer.scene else { throw CocoaError(.fileReadCorruptFile) }
        let width = 1488, height = 1336, fps = 60, frames = 900
        let bounds = (min: SIMD3<Double>(scene.boundsMin), max: SIMD3<Double>(scene.boundsMax))
        let center = (bounds.min + bounds.max) / 2
        guard simd_length(SIMD2(center.x, center.z)) < 0.0001 else { throw CocoaError(.coderInvalidValue) }
        let extent = bounds.max - bounds.min
        let aspect = Double(width) / Double(height)
        let yfov = 35.0 * .pi / 180
        let pitch = -18.0 * .pi / 180
        let corners = (0..<8).map { i in
            SIMD3<Double>(i & 1 == 0 ? bounds.min.x : bounds.max.x,
                          i & 2 == 0 ? bounds.min.y : bounds.max.y,
                          i & 4 == 0 ? bounds.min.z : bounds.max.z)
        }
        // One fixed distance fits the complete turn; it never pumps in and out.
        let distance = (0..<360).map { angle in
            let yaw = Double(angle) * .pi / 180
            return MetalUserCamera.sharedFitDistance(extent: extent,
                toCamera: SIMD3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch)),
                aspect: aspect, fieldOfViewDegrees: 35)
        }.max()! * 1.08
        var camera = MetalUserCamera()
        camera.yfov = yfov
        let fitDistance = camera.fit(extents: bounds, centered: true, aspect: aspect) ?? distance
        var maxCenterError = 0.0
        let sampleTime = ProcessInfo.processInfo.environment["GLTF_DEMO_SAMPLE_TIME"].flatMap(Double.init)
        let frameIndices = sampleTime.map { [Int($0 * Double(fps))] } ?? Array(0..<frames)
        for index in frameIndices {
            let t = Double(index) / Double(fps)
            let azimuth = 35 + 360 * t / 15
            let yaw = azimuth * .pi / 180
            let right = SIMD3(cos(yaw), 0, -sin(yaw))
            let up = SIMD3(sin(yaw) * sin(pitch), cos(pitch), cos(yaw) * sin(pitch))
            let back = SIMD3(sin(yaw) * cos(pitch), -sin(pitch), cos(yaw) * cos(pitch))
            let orthographic = t >= 10.5
            // Centre the projected bounds, rather than the authored origin or whole window.
            var target = center
            func projectedCenter(_ target: SIMD3<Double>) -> SIMD2<Double> {
                var low = SIMD2<Double>(repeating: .infinity)
                var high = SIMD2<Double>(repeating: -.infinity)
                for corner in corners {
                    let relative = corner - target
                    let depth = orthographic ? distance : distance - simd_dot(relative, back)
                    let p = SIMD2(simd_dot(relative, right) / (depth * tan(yfov / 2) * aspect),
                                  simd_dot(relative, up) / (depth * tan(yfov / 2)))
                    low = simd_min(low, p); high = simd_max(high, p)
                }
                return (low + high) / 2
            }
            for _ in 0..<12 {
                let offset = projectedCenter(target)
                target += right * offset.x * distance * tan(yfov / 2) * aspect
                    + up * offset.y * distance * tan(yfov / 2)
            }
            maxCenterError = max(maxCenterError, simd_length(projectedCenter(target)))
            let pose = MetalCameraPose(azimuth: azimuth, elevation: -18, distance: distance,
                target: SIMD3<Float>(target), yfov: yfov, znear: camera.znear, zfar: camera.zfar)
            var options = ViewOptions(viewMode: t >= 6 && t < 7.2 ? .wireframe : .shaded,
                                      isOrthographic: orthographic, fieldOfView: 35, showsFloor: true)
            options.look.environment = t >= 13.7 ? .colorfulStudio : (t >= 12.2 ? .field : .studioNeutral)
            let image = try renderer.image(options, pose: pose, width: width, height: height)
            try autoreleasepool {
                guard let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
                else { throw CocoaError(.fileWriteUnknown) }
                try FileHandle.standardOutput.write(contentsOf: data)
            }
        }
        guard maxCenterError < 0.0001 else { throw CocoaError(.coderInvalidValue) }
        if CommandLine.arguments.count > 2 {
            let metrics: [String: Double] = ["width": extent.x, "height": extent.y, "depth": extent.z,
                "zoomPercent": (fitDistance / distance * 100).rounded(), "maxProjectedCenterError": maxCenterError,
                "floorCenterX": center.x, "floorCenterZ": center.z]
            let data = try JSONSerialization.data(withJSONObject: metrics, options: [.prettyPrinted, .sortedKeys])
            try data.write(to: URL(fileURLWithPath: CommandLine.arguments[2]))
        }
    }

    /// Add a translated staging root to the default glTF scene, preserving binary chunks.
    private static func centeredCopy(_ source: URL, offset: SIMD3<Float>) throws -> URL {
        let original = try Data(contentsOf: source)
        func word(_ position: Int) -> UInt32 {
            original.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: position, as: UInt32.self).littleEndian }
        }
        guard original.count >= 20, word(0) == 0x46546C67, word(4) == 2,
              word(16) == 0x4E4F534A else { throw CocoaError(.fileReadCorruptFile) }
        let jsonEnd = 20 + Int(word(12))
        guard jsonEnd <= original.count,
              var json = try JSONSerialization.jsonObject(with: original[20..<jsonEnd]) as? [String: Any],
              var nodes = json["nodes"] as? [[String: Any]],
              var scenes = json["scenes"] as? [[String: Any]] else { throw CocoaError(.fileReadCorruptFile) }
        let sceneIndex = json["scene"] as? Int ?? 0
        guard scenes.indices.contains(sceneIndex), let roots = scenes[sceneIndex]["nodes"] as? [Int]
        else { throw CocoaError(.fileReadCorruptFile) }
        let rootIndex = nodes.count
        nodes.append(["name": "Demo stage", "children": roots,
                      "translation": [Double(offset.x), Double(offset.y), Double(offset.z)]])
        scenes[sceneIndex]["nodes"] = [rootIndex]
        json["nodes"] = nodes; json["scenes"] = scenes
        var chunk = try JSONSerialization.data(withJSONObject: json, options: [.sortedKeys])
        while chunk.count % 4 != 0 { chunk.append(0x20) }
        var result = Data()
        func appendWord(_ value: UInt32) {
            var little = value.littleEndian
            withUnsafeBytes(of: &little) { result.append(contentsOf: $0) }
        }
        appendWord(0x46546C67); appendWord(2)
        appendWord(UInt32(20 + chunk.count + original.count - jsonEnd))
        appendWord(UInt32(chunk.count)); appendWord(0x4E4F534A)
        result.append(chunk); result.append(original[jsonEnd...])
        let staged = source.deletingLastPathComponent().appendingPathComponent(".demo-centered-\(UUID().uuidString).glb")
        try result.write(to: staged)
        return staged
    }

}
