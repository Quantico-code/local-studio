import Darwin
import Foundation

/// Headless probe for the Forge pipeline. It runs every authored direction to the
/// end on this Mac, then checks the artifacts, the review history and the measured
/// comparison. Rendering is real, so this also proves the renderer works headless.
@main
struct ForgeProbe {
    static var failures = 0

    static func check(_ condition: @autoclosure () -> Bool, _ name: String) {
        if condition() {
            print("PASS  \(name)")
        } else {
            failures += 1
            print("FAIL  \(name)")
        }
    }

    static func main() {
        let fileManager = FileManager.default
        var acceptedTotal = 0
        var captureTotal = 0

        for direction in ForgeCatalogue.directions {
            let root = fileManager.temporaryDirectory
                .appendingPathComponent("forge-probe-\(direction.id)-\(UUID().uuidString)", isDirectory: true)
            defer { try? fileManager.removeItem(at: root) }

            var runner = ForgeRunner(direction: direction, root: root)
            runner.start()
            var ticks = 0
            while !runner.isFinished && ticks < 4_000 {
                _ = runner.tick()
                ticks += 1
            }

            check(runner.run.phase == .complete, "\(direction.id): run completes")
            check(runner.run.assets.count == 4, "\(direction.id): four assets")
            check(runner.run.assets.filter { $0.status == .accepted }.count == 4, "\(direction.id): all four accepted")
            check(Set(runner.run.assets.map(\.round)) == [1, 2], "\(direction.id): both rounds ran")
            check(runner.run.assets.contains { $0.attempt > 1 }, "\(direction.id): at least one asset needed a revision")
            check(runner.run.assets.allSatisfy { !$0.reviews.isEmpty }, "\(direction.id): every asset was reviewed")
            check(runner.run.summaryPath != nil, "\(direction.id): contact sheet written")

            for asset in runner.run.assets {
                acceptedTotal += 1
                guard let first = asset.reviews.first, let last = asset.reviews.last else { continue }
                check(last.verdict == .accepted, "\(direction.id)/\(asset.name): final verdict accepted")
                check(last.score >= first.score, "\(direction.id)/\(asset.name): score did not go backwards")
                check(!last.findings.contains { $0.severity != .minor }, "\(direction.id)/\(asset.name): no major findings remain")
                check(asset.steps.allSatisfy { $0.status != .done || $0.finishedAt != nil }, "\(direction.id)/\(asset.name): finished steps carry timestamps")

                let reference = asset.steps
                    .last { $0.kind == .concept }?
                    .artifacts.first { $0.kind == .concept }?
                    .path
                check(reference != nil, "\(direction.id)/\(asset.name): approved frame exists")
                if let reference {
                    let size = (try? fileManager.attributesOfItem(atPath: reference)[.size] as? Int) ?? 0
                    check(size > 5_000, "\(direction.id)/\(asset.name): approved frame is a real PNG")
                }

                let captures = asset.steps
                    .last { $0.kind == .captures }?
                    .artifacts.filter { $0.kind == .capture } ?? []
                captureTotal += captures.count
                check(captures.count == ForgeRender.captures.count, "\(direction.id)/\(asset.name): every camera captured")
                check(captures.allSatisfy { fileManager.fileExists(atPath: $0.path ?? "") }, "\(direction.id)/\(asset.name): capture files exist")

                let obj = asset.steps
                    .last { $0.kind == .mesh }?
                    .artifacts.first { $0.kind == .proxyMesh }?
                    .path
                if let obj, let text = try? String(contentsOfFile: obj, encoding: .utf8) {
                    check(text.contains("\nf "), "\(direction.id)/\(asset.name): OBJ has faces")
                } else {
                    check(false, "\(direction.id)/\(asset.name): OBJ readable")
                }

                let hero = asset.review?.capturePath
                if let hero, let metrics = ForgeImageAnalysis.analyzeFile(URL(fileURLWithPath: hero)) {
                    check(metrics.coverage > 0.05, "\(direction.id)/\(asset.name): hero capture has a subject")
                    check(!metrics.palette.isEmpty, "\(direction.id)/\(asset.name): hero palette sampled")
                } else {
                    check(false, "\(direction.id)/\(asset.name): hero capture analysable")
                }
            }

            let reloaded = ForgeRunner.load(root: root)
            check(reloaded?.assets.count == 4, "\(direction.id): run reloads from disk")
            check(reloaded?.assets.first?.reviews.count == runner.run.assets.first?.reviews.count, "\(direction.id): review history survives a reload")
        }

        // The comparison must separate a good capture from a wrong object, otherwise
        // the review would accept anything.
        let direction = ForgeCatalogue.defaultDirection
        let target = direction.assets[0].target
        let mesh = ForgeGeometry.mesh(for: target, materials: direction.materials)
        let style = ForgeRenderStyle(width: 320, height: 320)
        if let image = ForgeRender.image(mesh: mesh, materials: direction.materials, style: style) {
            let metrics = ForgeImageAnalysis.analyze(image)
            check(metrics.coverage > 0.05 && metrics.coverage < 0.85, "renderer: silhouette coverage in range")
            check(ForgeImageAnalysis.paletteDistance(metrics.palette, metrics.palette) < 0.001, "analysis: identical frames have zero palette distance")
            let other = ForgeGeometry.mesh(for: direction.assets[1].target, materials: direction.materials)
            if let wrong = ForgeRender.image(mesh: other, materials: direction.materials, style: style) {
                let otherMetrics = ForgeImageAnalysis.analyze(wrong)
                check(
                    ForgeImageAnalysis.paletteDistance(metrics.palette, otherMetrics.palette) > 0.001
                        || abs(metrics.coverage - otherMetrics.coverage) > 0.02
                        || abs(metrics.aspect - otherMetrics.aspect) > 0.05,
                    "analysis: different assets do not compare as identical"
                )
            }
        } else {
            check(false, "renderer: offscreen image")
        }

        check(acceptedTotal == 12, "probe: 12 assets accepted")
        check(captureTotal == 12 * ForgeRender.captures.count, "probe: 5 captures per asset")
        print("forge probe: \(ForgeCatalogue.directions.count) directions, \(acceptedTotal) assets, \(captureTotal) captures")
        exit(failures == 0 ? 0 : 1)
    }
}
