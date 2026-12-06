import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: "microart/native",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      guard call.method == "extractPreviewFrames" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let args = call.arguments as? [String: Any],
        let path = args["path"] as? String,
        let startMs = (args["startMs"] as? NSNumber)?.int64Value,
        (0...600_000).contains(startMs),
        let frameCount = (args["frameCount"] as? NSNumber)?.intValue,
        frameCount == 3 || frameCount == 10
      else {
        result(FlutterError(code: "invalid_preview", message: "Invalid preview settings.", details: nil))
        return
      }

      DispatchQueue.global(qos: .userInitiated).async {
        let frames = Self.previewFrames(path: path, startMs: startMs, frameCount: frameCount)
        DispatchQueue.main.async {
          if let frames = frames {
            result(frames)
          } else {
            result(FlutterError(
              code: "preview_failed",
              message: "The video must be long enough to extract all preview frames.",
              details: nil
            ))
          }
        }
      }
    }
  }

  private static func previewFrames(
    path: String, startMs: Int64, frameCount: Int
  ) -> [FlutterStandardTypedData]? {
    let asset = AVURLAsset(url: URL(fileURLWithPath: path))
    let offsets: [Int64] = frameCount == 3
      ? [4_000, 5_000, 6_000]
      : (0..<frameCount).map { Int64(500 + 1_000 * $0) }
    guard let last = offsets.last, asset.duration.seconds > Double(startMs + last) / 1_000 else {
      return nil
    }

    let generator = AVAssetImageGenerator(asset: asset)
    generator.appliesPreferredTrackTransform = true
    generator.maximumSize = CGSize(width: 640, height: 640)
    generator.requestedTimeToleranceBefore = .zero
    generator.requestedTimeToleranceAfter = .zero

    var frames: [FlutterStandardTypedData] = []
    for offset in offsets {
      let time = CMTime(value: startMs + offset, timescale: 1_000)
      guard let image = try? generator.copyCGImage(at: time, actualTime: nil),
        let jpeg = UIImage(cgImage: image).jpegData(compressionQuality: 0.8)
      else {
        return nil
      }
      frames.append(FlutterStandardTypedData(bytes: jpeg))
    }
    return frames
  }
}
