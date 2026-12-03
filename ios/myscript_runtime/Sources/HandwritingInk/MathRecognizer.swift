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
    private var math = false

    private init() {}

    /// `configurationDirectory` is the folder that contains `math2.conf`.
    public func open(certificate: Data, configurationDirectory: String) throws {
        lock.lock()
        defer { lock.unlock() }
        if recognizer != nil { return }
        let mathConf = (configurationDirectory as NSString).appendingPathComponent("math2.conf")
        guard FileManager.default.fileExists(atPath: mathConf) else {
            throw MathRecognizerError.assets(configurationDirectory)
        }
        guard let engine = IINKEngine(certificate: certificate) else {
            throw MathRecognizerError.certificate
        }
        let temp = (NSTemporaryDirectory() as NSString).appendingPathComponent("myscript")
        try? FileManager.default.createDirectory(
            atPath: temp,
            withIntermediateDirectories: true
        )
        _ = try engine.configuration.set(string: temp, forKey: "content-package.temp-folder")
        _ = try engine.configuration.set(boolean: false, forKey: "math.solver.enable")
        _ = try engine.configuration.set(string: "en_US", forKey: "recognizer.lang")
        _ = try engine.configuration.set(string: "math2", forKey: "recognizer.math.configuration.bundle")
        _ = try engine.configuration.set(string: "standard", forKey: "recognizer.math.configuration.name")
        _ = try engine.configuration.set(
            stringArray: [configurationDirectory],
            forKey: "recognizer.configuration-manager.search-path"
        )
        self.engine = engine
        self.recognizer = try openRecognizer(engine)
    }

    public func recognize(_ strokes: [[MathInkPoint]]) throws -> String {
        lock.lock()
        defer { lock.unlock() }
        return try recognizeLocked(strokes)
    }

    private func recognizeLocked(_ strokes: [[MathInkPoint]]) throws -> String {
        try reset()
        guard let recognizer else {
            throw MathRecognizerError.failed("Handwriting is not open.")
        }
        try replay(strokes, on: recognizer)
        recognizer.waitForIdle()
        let value = try recognizer.result(mimeType: math ? .laTeX : .text)
        if !math || !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return value
        }
        return try textFallback(strokes, emptyMath: value)
    }

    private func replay(_ strokes: [[MathInkPoint]], on recognizer: IINKRecognizer) throws {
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
    }

    /// Math owns the page. Text is only a second look when Math returns nothing,
    /// so a stray word cannot hide a digit.
    private func textFallback(_ strokes: [[MathInkPoint]], emptyMath: String) throws -> String {
        guard let engine, engine.supportedRecognizerTypes.contains("Text") else {
            return emptyMath
        }
        let scale = Float(25.4 / 160.0)
        let textRecognizer: IINKRecognizer
        do {
            textRecognizer = try engine.createRecognizer(scaleX: scale, scaleY: scale, type: "Text")
        } catch {
            return emptyMath
        }
        try replay(strokes, on: textRecognizer)
        textRecognizer.waitForIdle()
        let text = try textRecognizer.result(mimeType: .text)
        return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? emptyMath : text
    }

    private func openRecognizer(_ engine: IINKEngine) throws -> IINKRecognizer {
        let scale = Float(25.4 / 160.0)
        if engine.supportedRecognizerTypes.contains("Math") {
            do {
                math = true
                return try engine.createRecognizer(scaleX: scale, scaleY: scale, type: "Math")
            } catch {
                math = false
            }
        }
        math = false
        return try engine.createRecognizer(scaleX: scale, scaleY: scale, type: "Text")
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
            self.recognizer = try openRecognizer(engine)
        }
    }
}
