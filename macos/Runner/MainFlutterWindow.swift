import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {

  private let photosService = PhotosService()

  override func awakeFromNib() {
    print("🔥 MainFlutterWindow awakeFromNib called")

    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    // ✅ Register your custom channel on the SAME engine used by this window
    let channel = FlutterMethodChannel(
      name: "photos_cleaner/photos",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(FlutterError(code: "NO_SELF", message: "Window deallocated", details: nil))
        return
      }

      switch call.method {
      case "requestAuthorization":
        self.photosService.requestAuthorization { ok in
          result(ok)
        }

      case "fetchAssets":
        guard let args = call.arguments as? [String: Any] else {
          result(FlutterError(code: "BAD_ARGS", message: "Missing args", details: nil))
          return
        }
        let offset = args["offset"] as? Int ?? 0
        let limit = args["limit"] as? Int ?? 200
        let assets = self.photosService.fetchAssets(offset: offset, limit: limit)
        result(assets)

      case "fetchThumbnail":
        guard let args = call.arguments as? [String: Any] else {
          result(FlutterError(code: "BAD_ARGS", message: "Missing args", details: nil))
          return
        }
        let assetId = args["assetId"] as? String ?? ""
        let size = args["size"] as? Int ?? 220
        if assetId.isEmpty { result(nil); return }

        self.photosService.fetchThumbnail(assetId: assetId, size: size) { data in
          result(data) // Uint8List in Dart
        }
          
      case "fetchPerceptualHash":
        guard
          let args = call.arguments as? [String: Any],
          let assetId = args["assetId"] as? String
        else {
          result(FlutterError(code: "BAD_ARGS", message: "assetId missing", details: nil))
          return
        }

        if let hex = self.photosService.fetchPerceptualHashHex(assetId: assetId) {
          result(hex)
        } else {
          result(nil)
        }
          
      case "findSimilarGroups":
        guard
          let args = call.arguments as? [String: Any],
          let ids = args["assetIds"] as? [String]
        else {
          result(FlutterError(code: "bad_args", message: "assetIds missing", details: nil))
          return
        }

        let threshold = (args["threshold"] as? Double) ?? 0.22
        let groups = self.photosService.findSimilarGroups(assetIds: ids, threshold: Float(threshold))
        result(groups)


      case "listAllAlbums":
        result(self.photosService.listAllAlbums())

      case "listUserAlbums":
        result(self.photosService.listUserAlbums())
          
      case "listSharedAlbums":
        let albums = self.photosService.listSharedAlbums()
        result(albums)
          
      case "fetchAssetInfo":
        guard let args = call.arguments as? [String: Any] else {
          result(FlutterError(code: "BAD_ARGS", message: "Missing args", details: nil))
          return
        }
        let ids = args["assetIds"] as? [String] ?? []
        result(self.photosService.fetchAssetInfo(assetIds: ids))

      case "fetchAssetsInAlbum":
        guard let args = call.arguments as? [String: Any] else {
          result(FlutterError(code: "BAD_ARGS", message: "Missing args", details: nil))
          return
        }
        let albumId = args["albumId"] as? String ?? ""
        let offset = args["offset"] as? Int ?? 0
        let limit = args["limit"] as? Int ?? 200
        if albumId.isEmpty { result([]); return }

        let assets = self.photosService.fetchAssetsInAlbum(albumId: albumId, offset: offset, limit: limit)
        result(assets)

      default:
        result(FlutterMethodNotImplemented)
      }
    }

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
