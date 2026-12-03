import Flutter
import Foundation
import HandwritingInk
import Network
import UIKit

private enum ActivationError: Error {
    case offline
}

enum HandwritingChannel {
    static let name = "app.stepmath/handwriting"

    static func register(messenger: FlutterBinaryMessenger) {
        let channel = FlutterMethodChannel(name: name, binaryMessenger: messenger)
        channel.setMethodCallHandler { call, result in
            switch call.method {
            case "open":
                work(result) {
                    guard online() else { throw ActivationError.offline }
                    try MathRecognizer.shared.open(
                        certificate: certificateData(),
                        configurationDirectory: configurationDirectory()
                    )
                    return nil
                }
            case "recognize":
                work(result) {
                    try MathRecognizer.shared.recognize(strokes(from: call.arguments))
                }
            default:
                result(FlutterMethodNotImplemented)
            }
        }
    }

    private static func work(
        _ result: @escaping FlutterResult,
        _ job: @escaping () throws -> Any?
    ) {
        DispatchQueue.global(qos: .userInitiated).async {
            do {
                let value = try job()
                DispatchQueue.main.async { result(value) }
            } catch {
                let offline = error is ActivationError
                DispatchQueue.main.async {
                    result(FlutterError(
                        code: offline ? "HANDWRITING_OFFLINE" : "HANDWRITING",
                        message: offline
                            ? "Handwriting activation needs a network connection."
                            : "\(error)",
                        details: nil
                    ))
                }
            }
        }
    }

    /// The first path update is the current route. Activation needs that route.
    private static func online() -> Bool {
        let monitor = NWPathMonitor()
        let ready = DispatchSemaphore(value: 0)
        var connected = false
        monitor.pathUpdateHandler = { path in
            connected = path.status == .satisfied
            ready.signal()
            monitor.cancel()
        }
        monitor.start(queue: DispatchQueue(label: "myscript-network"))
        _ = ready.wait(timeout: .now() + 2)
        return connected
    }

    private static func certificateData() -> Data {
        Data(bytes: myCertificate.bytes, count: myCertificate.length)
    }

    private static func configurationDirectory() -> String {
        Bundle.main.bundleURL
            .appendingPathComponent("recognition-assets/conf", isDirectory: true)
            .path
    }

    private static func strokes(from arguments: Any?) -> [[MathInkPoint]] {
        guard let body = arguments as? [String: Any],
              let rawStrokes = body["strokes"] as? [Any] else {
            return []
        }
        return rawStrokes.compactMap { stroke in
            guard let points = stroke as? [Any] else { return nil }
            let ink = points.compactMap { item -> MathInkPoint? in
                guard let point = item as? [String: Any] else { return nil }
                guard let x = number(point["x"]), let y = number(point["y"]), let t = number(point["t"]) else {
                    return nil
                }
                return MathInkPoint(x: Float(x), y: Float(y), t: Int64(t))
            }
            return ink.isEmpty ? nil : ink
        }
    }

    private static func number(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        return nil
    }
}
