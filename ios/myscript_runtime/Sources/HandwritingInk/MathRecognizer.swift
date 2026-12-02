import CoreGraphics
import Foundation
import libiink

public struct MathInkPoint {
    public let x: Float
    public let y: Float
    public let t: Int64

    public init(x: Float, y: Float, t: Int64) {
        self.x = x
        self.y = y
        self.t = t
    }
}

public enum MathRecognizerError: Error {
    case certificate
    case assets(String)
    case failed(String)
}

/// One math recognizer for the process. Coordinates are logical pixels.
public final class MathRecognizer {
    public static let shared = MathRecognizer()

    private let lock = NSLock()
    private var engine: IINKEngine?
    private var recognizer: IINKRecognizer?

    private init() {}

    /// `configurationDirectory` is the folder that contains `math2.conf`.
    public func open(certificate: Data, configurationDirectory: String) throws {
        lock.lock()
        defer { lock.unlock() }
        if recognizer != nil { return }
        let conf = (configurationDirectory as NSString).appendingPathComponent("math2.conf")
        guard FileManager.default.fileExists(atPath: conf) else {
            throw MathRecognizerError.assets(configurationDirectory)
        }
        guard let engine = IINKEngine(certificate: certificate) else {
            throw MathRecognizerError.certificate
        }
        _ = try engine.configuration.set(
            stringArray: [configurationDirectory],
            forKey: "recognizer.configuration-manager.search-path"
        )
        let scale = Float(25.4 / 160.0)
        let created = try engine.createRecognizer(scaleX: scale, scaleY: scale, type: "Math")
        self.engine = engine
        self.recognizer = created
    }

    public func recognize(_ strokes: [[MathInkPoint]]) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        try reset()
        guard let recognizer else {
            throw MathRecognizerError.failed("Handwriting is not open.")
        }
        var last: Int64 = 0
        let pressure: Float = 0.8
        for stroke in strokes where !stroke.isEmpty {
            for (index, point) in stroke.enumerated() {
                var time = point.t
                if time <= last { time = last + 1 }
                last = time
                let at = CGPoint(x: CGFloat(point.x), y: CGFloat(point.y))
                if index == 0 {
                    _ = try recognizer.pointerDown(point: at, timestamp: time, force: pressure)
                    if stroke.count == 1 {
                        last = time + 1
                        _ = try recognizer.pointerUp(point: at, timestamp: last, force: pressure)
                    }
                } else if index == stroke.count - 1 {
                    _ = try recognizer.pointerUp(point: at, timestamp: time, force: pressure)
                } else {
                    _ = try recognizer.pointerMove(point: at, timestamp: time, force: pressure)
                }
            }
        }
        recognizer.waitForIdle()
        return try recognizer.result(mimeType: .laTeX)
    }

    private func reset() throws {
        guard let recognizer else {
            throw MathRecognizerError.failed("Handwriting is not open.")
        }
        do {
            if !recognizer.idle { recognizer.waitForIdle() }
            _ = try recognizer.clear()
        } catch {
            guard let engine else { throw error }
            let scale = Float(25.4 / 160.0)
            self.recognizer = try engine.createRecognizer(scaleX: scale, scaleY: scale, type: "Math")
        }
    }
}
