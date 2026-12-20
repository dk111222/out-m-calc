import Flutter
import Photos
import UIKit

enum PhotoAlbum {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "app.stepmath/album", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "saveJpeg" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let args = call.arguments as? [String: Any],
            let bytes = args["bytes"] as? FlutterStandardTypedData,
            let image = UIImage(data: bytes.data) else {
        result(FlutterError(code: "album", message: "The graded photo is empty.", details: nil))
        return
      }
      save(image, result: result)
    }
  }

  private static func save(_ image: UIImage, result: @escaping FlutterResult) {
    let finish: (PHAuthorizationStatus) -> Void = { status in
      guard status == .authorized || status == .limited else {
        result(FlutterError(code: "album", message: "Photo access was not allowed.", details: nil))
        return
      }
      PHPhotoLibrary.shared().performChanges({
        PHAssetChangeRequest.creationRequestForAsset(from: image)
      }, completionHandler: { ok, _ in
        DispatchQueue.main.async {
          if ok {
            result(nil)
          } else {
            result(FlutterError(code: "album", message: "The photo could not be saved.", details: nil))
          }
        }
      })
    }
    if #available(iOS 14, *) {
      PHPhotoLibrary.requestAuthorization(for: .addOnly, handler: finish)
    } else {
      PHPhotoLibrary.requestAuthorization(finish)
    }
  }
}
