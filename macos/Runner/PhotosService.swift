import Foundation
import Photos
import AppKit
import Vision


final class PhotosService {

  private let isoFormatter: ISO8601DateFormatter = {
    let f = ISO8601DateFormatter()
    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return f
  }()

  func requestAuthorization(completion: @escaping (Bool) -> Void) {
    print("Bundle ID:", Bundle.main.bundleIdentifier ?? "nil")

    let currentStatus = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    print("Photos auth raw status:", currentStatus.rawValue, "status:", currentStatus)

    switch currentStatus {
    case .authorized, .limited:
      completion(true)
    case .denied, .restricted:
      completion(false)
    case .notDetermined:
      PHPhotoLibrary.requestAuthorization(for: .readWrite) { newStatus in
        DispatchQueue.main.async {
          completion(newStatus == .authorized || newStatus == .limited)
        }
      }
    @unknown default:
      completion(false)
    }
  }
    
    // MARK: - Vision Similarity (Feature Print)

    private struct DSU {
      var parent: [Int: Int] = [:]

      mutating func find(_ x: Int) -> Int {
        if parent[x] == nil { parent[x] = x }
        if parent[x] == x { return x }
        parent[x] = find(parent[x]!)
        return parent[x]!
      }

      mutating func union(_ a: Int, _ b: Int) {
        let ra = find(a)
        let rb = find(b)
        if ra != rb { parent[rb] = ra }
      }
    }

    private func featurePrint(for asset: PHAsset) -> VNFeaturePrintObservation? {
      let opts = PHImageRequestOptions()
      opts.isSynchronous = true
      opts.deliveryMode = .highQualityFormat
      opts.resizeMode = .exact
      opts.isNetworkAccessAllowed = true

      // Bigger improves stability
      let target = CGSize(width: 256, height: 256)

      var out: VNFeaturePrintObservation?

      PHImageManager.default().requestImage(
        for: asset,
        targetSize: target,
        contentMode: .aspectFit, // keep aspect stable
        options: opts
      ) { image, _ in
        guard
          let image,
          let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil)
        else { return }

        let req = VNGenerateImageFeaturePrintRequest()
        let handler = VNImageRequestHandler(cgImage: cg, options: [:])

        do {
          try handler.perform([req])
          if let obs = req.results?.first as? VNFeaturePrintObservation {
            out = obs
          }
        } catch {
          // swallow: return nil
          out = nil
        }
      }

      return out
    }

    func findSimilarGroups(assetIds: [String], threshold: Float) -> [[String]] {
      // 1) Fetch assets
      let fetch = PHAsset.fetchAssets(withLocalIdentifiers: assetIds, options: nil)
      if fetch.count == 0 { return [] }

      // Keep stable ordering aligned to assetIds
      var assets: [PHAsset] = []
      assets.reserveCapacity(fetch.count)

      // Map id -> PHAsset using requested order
      var byId: [String: PHAsset] = [:]
      fetch.enumerateObjects { a, _, _ in byId[a.localIdentifier] = a }
      for id in assetIds {
        if let a = byId[id] { assets.append(a) }
      }
      if assets.count < 2 { return [] }

      // 2) Build feature prints
      var prints: [VNFeaturePrintObservation?] = Array(repeating: nil, count: assets.count)

      for i in 0..<assets.count {
        autoreleasepool {
          prints[i] = self.featurePrint(for: assets[i])
        }
      }

      // Indices that have prints
      var valid: [Int] = []
      for i in 0..<prints.count {
        if prints[i] != nil { valid.append(i) }
      }
      if valid.count < 2 { return [] }

      // 3) Pairwise distance + union-find clustering
      var dsu = DSU()

      for aIndexPos in 0..<valid.count {
        for bIndexPos in (aIndexPos + 1)..<valid.count {
          let i = valid[aIndexPos]
          let j = valid[bIndexPos]
          guard let pi = prints[i], let pj = prints[j] else { continue }

          var dist: Float = 0
          do {
            try pi.computeDistance(&dist, to: pj)
          } catch {
            continue
          }

          if dist <= threshold {
            dsu.union(i, j)
          }
        }
      }

      // 4) Convert DSU sets -> groups of ids
      var groupsMap: [Int: [String]] = [:]
      for i in valid {
        let root = dsu.find(i)
        groupsMap[root, default: []].append(assets[i].localIdentifier)
      }

      // Only groups with 2+ items
      let groups = groupsMap.values.filter { $0.count >= 2 }

      // Optional: sort largest first
      return groups.sorted { $0.count > $1.count }
    }


    
    func dHash64(for image: NSImage) -> UInt64? {
      // dHash uses 9x8
      let w = 9
      let h = 8

      // Render NSImage -> CGImage
      guard let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }

      // Create 8-bit grayscale context
      let colorSpace = CGColorSpaceCreateDeviceGray()
      let bytesPerRow = w
      var pixels = [UInt8](repeating: 0, count: w * h)

      guard let ctx = CGContext(
        data: &pixels,
        width: w,
        height: h,
        bitsPerComponent: 8,
        bytesPerRow: bytesPerRow,
        space: colorSpace,
        bitmapInfo: CGImageAlphaInfo.none.rawValue
      ) else { return nil }

      // Draw scaled into 9x8
      ctx.interpolationQuality = .high
      ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))

      // Compare horizontally
      var hash: UInt64 = 0
      var bit: UInt64 = 1 << 63

      for y in 0..<h {
        let row = y * w
        for x in 0..<8 {
          let left = pixels[row + x]
          let right = pixels[row + x + 1]
          if left > right { hash |= bit }
          bit >>= 1
        }
      }

      return hash
    }

  func fetchAssets(offset: Int, limit: Int) -> [[String: Any]] {
    let options = PHFetchOptions()
    options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
    let result = PHAsset.fetchAssets(with: options)

    let total = result.count
    let start = max(0, min(offset, total))
    let end = max(start, min(offset + limit, total))
    if start >= end { return [] }

    var items: [[String: Any]] = []
    items.reserveCapacity(end - start)

    for i in start..<end {
      let asset = result.object(at: i)

      var creationStr: String? = nil
      if let dt = asset.creationDate {
        creationStr = isoFormatter.string(from: dt)
      }

      items.append([
        "id": asset.localIdentifier,
        "creationDate": creationStr as Any,
        "isVideo": (asset.mediaType == .video)
      ])
    }

    return items
  }
  
    func listUserAlbums() -> [[String: Any]] {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "localizedTitle", ascending: true)]

        // Regular user albums (My Albums)
        let collections = PHAssetCollection.fetchAssetCollections(
          with: .album,
          subtype: .albumRegular,
          options: options
        )

        var out: [[String: Any]] = []
        collections.enumerateObjects { c, _, _ in
          out.append([
            "id": c.localIdentifier,
            "title": c.localizedTitle ?? "Album",
            "estimatedCount": c.estimatedAssetCount,
            "kind": "regular"
          ])
        }
        return out
      }
    
    func fetchAssetInfo(assetIds: [String]) -> [[String: Any]] {
      let assets = PHAsset.fetchAssets(withLocalIdentifiers: assetIds, options: nil)

      var out: [[String: Any]] = []
      out.reserveCapacity(assets.count)

      assets.enumerateObjects { asset, _, _ in
        var creationStr: String? = nil
        if let dt = asset.creationDate {
            creationStr = self.isoFormatter.string(from: dt)

        }

        // Best-effort file size via PHAssetResource KVC
        var fileSize: Int64 = -1
        if let res = PHAssetResource.assetResources(for: asset).first {
          if let size = res.value(forKey: "fileSize") as? Int64 {
            fileSize = size
          }
        }

        out.append([
          "id": asset.localIdentifier,
          "creationDate": creationStr as Any,
          "isVideo": (asset.mediaType == .video),
          "pixelWidth": asset.pixelWidth,
          "pixelHeight": asset.pixelHeight,
          "fileSizeBytes": fileSize
        ])
      }

      return out
    }



      func listAllAlbums() -> [[String: Any]] {
        // Combine + sort by title
        var all = listUserAlbums() + listSharedAlbums()
        all.sort { (a, b) -> Bool in
          let ta = (a["title"] as? String ?? "").lowercased()
          let tb = (b["title"] as? String ?? "").lowercased()
          return ta < tb
        }
        return all
      }

  func listSharedAlbums() -> [[String: Any]] {
    let options = PHFetchOptions()
    options.sortDescriptors = [NSSortDescriptor(key: "localizedTitle", ascending: true)]

    let collections = PHAssetCollection.fetchAssetCollections(
      with: .album,
      subtype: .albumCloudShared,
      options: options
    )

    var out: [[String: Any]] = []
    collections.enumerateObjects { c, _, _ in
      out.append([
        "id": c.localIdentifier,
        "title": c.localizedTitle ?? "Shared Album",
        "estimatedCount": c.estimatedAssetCount,
        "kind": "shared"
      ])
    }
    return out
  }

  func fetchAssetsInAlbum(albumId: String, offset: Int, limit: Int) -> [[String: Any]] {
    let collections = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [albumId], options: nil)
    guard let collection = collections.firstObject else { return [] }

    let options = PHFetchOptions()
    options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]

    let result = PHAsset.fetchAssets(in: collection, options: options)

    let total = result.count
    let start = max(0, min(offset, total))
    let end = max(start, min(offset + limit, total))
    if start >= end { return [] }

    var items: [[String: Any]] = []
    items.reserveCapacity(end - start)

    for i in start..<end {
      let asset = result.object(at: i)
      var creationStr: String? = nil
      if let dt = asset.creationDate {
        creationStr = isoFormatter.string(from: dt)
      }
      items.append([
        "id": asset.localIdentifier,
        "creationDate": creationStr as Any,
        "isVideo": (asset.mediaType == .video)
      ])
    }

    return items
  }
    
    func fetchPerceptualHashHex(assetId: String) -> String? {
      let fetch = PHAsset.fetchAssets(withLocalIdentifiers: [assetId], options: nil)
      guard let asset = fetch.firstObject else { return nil }

      let options = PHImageRequestOptions()
      options.isSynchronous = true
      options.deliveryMode = .highQualityFormat
      options.resizeMode = .exact
      options.isNetworkAccessAllowed = true

      // We only need a small image for hashing (fast)
      let target = CGSize(width: 64, height: 64)

      var output: String?
      PHImageManager.default().requestImage(
        for: asset,
        targetSize: target,
        contentMode: .aspectFit,
        options: options
      ) { image, _ in
        guard let image else { return }
          guard let hash = self.dHash64(for: image) else { return }

        output = String(format: "%016llx", hash)
      }

      return output
    }


  func fetchThumbnail(assetId: String, size: Int, completion: @escaping (Data?) -> Void) {
    let assets = PHAsset.fetchAssets(withLocalIdentifiers: [assetId], options: nil)
    guard let asset = assets.firstObject else {
      completion(nil); return
    }

      let options = PHImageRequestOptions()
      options.isSynchronous = true
      options.deliveryMode = .highQualityFormat
      options.resizeMode = .exact
      options.isNetworkAccessAllowed = true


      let scale = NSScreen.main?.backingScaleFactor ?? 2.0
      let target = CGSize(width: Double(size) * scale, height: Double(size) * scale)


    PHImageManager.default().requestImage(
        for: asset,
         targetSize: target,
         contentMode: .aspectFill,
         options: options
    ) { image, _ in
      guard let image = image else { completion(nil); return }

      guard
        let tiff = image.tiffRepresentation,
        let rep = NSBitmapImageRep(data: tiff),
        let jpeg = rep.representation(using: .jpeg, properties: [.compressionFactor: 0.85])
      else {
        completion(nil); return
      }

      completion(jpeg)
    }
  }
   
}



extension NSImage {
  func resized(to newSize: NSSize) -> NSImage? {
    let img = NSImage(size: newSize)
    img.lockFocus()
    defer { img.unlockFocus() }
    self.draw(in: NSRect(origin: .zero, size: newSize),
              from: NSRect(origin: .zero, size: self.size),
              operation: .copy,
              fraction: 1.0)
    return img
  }
}

