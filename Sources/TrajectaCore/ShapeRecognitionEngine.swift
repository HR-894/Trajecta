import Foundation
/// Original, direction-sensitive arc-length recognizer. No rotation invariance: left and right remain distinct.
public enum ShapeRecognitionEngine {
    public static func normalize(_ points: [Point], count: Int = 64) -> [Point]? {
        guard points.count >= 2, count >= 2, points.allSatisfy(\.isValid) else { return nil }
        var lengths = [0.0]
        for i in 1..<points.count { lengths.append(lengths.last! + points[i].distance(to: points[i-1])) }
        guard let total = lengths.last, total >= 0.08 else { return nil }
        var result: [Point] = []; var segment = 1
        for i in 0..<count {
            let target = total * Double(i) / Double(count - 1)
            while segment < lengths.count - 1 && lengths[segment] < target { segment += 1 }
            let span = lengths[segment] - lengths[segment-1]
            let t = span > 0 ? (target - lengths[segment-1]) / span : 0
            let a = points[segment-1], b = points[segment]
            result.append(Point(a.x + (b.x-a.x)*t, a.y + (b.y-a.y)*t))
        }
        let minX = result.map(\.x).min()!, maxX = result.map(\.x).max()!
        let minY = result.map(\.y).min()!, maxY = result.map(\.y).max()!
        let size = max(maxX-minX,maxY-minY)
        guard size >= 0.08 else { return nil }
        return result.map { Point(($0.x-minX)/size, ($0.y-minY)/size) }
    }
    public static func similarity(_ a: [Point], _ b: [Point]) -> Double {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        return max(0, 1 - zip(a,b).map { $0.distance(to: $1) }.reduce(0,+) / Double(a.count))
    }
    public struct Match: Sendable { public let template: GestureTemplate; public let confidence: Double }
    public static func recognize(_ path: [Point], templates: [GestureTemplate], threshold: Double, margin: Double) -> Match? {
        guard let normalized = normalize(path) else { return nil }
        let ranked = templates.map { template in
            Match(template: template, confidence: template.samples.map { similarity(normalized,$0) }.max() ?? 0)
        }.sorted { $0.confidence > $1.confidence }
        guard let best = ranked.first, best.confidence >= threshold,
              ranked.count < 2 || best.confidence - ranked[1].confidence >= margin else { return nil }
        return best
    }
}
