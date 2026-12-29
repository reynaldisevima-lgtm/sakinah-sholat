import AudioToolbox
import AuthenticationServices
import AVFoundation
import CoreLocation
import Flutter
import Photos
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var nativeBridge: SakinahNativeBridge?
  private var compassHandler: SakinahCompassStreamHandler?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let messenger = engineBridge.applicationRegistrar.messenger()
    let methodChannel = FlutterMethodChannel(
      name: "sakinah/native",
      binaryMessenger: messenger
    )
    let bridge = SakinahNativeBridge()
    self.nativeBridge = bridge
    methodChannel.setMethodCallHandler { [weak bridge] call, result in
      bridge?.handle(call: call, result: result)
    }

    let eventChannel = FlutterEventChannel(
      name: "sakinah/compass",
      binaryMessenger: messenger
    )
    let compass = SakinahCompassStreamHandler()
    self.compassHandler = compass
    eventChannel.setStreamHandler(compass)
  }
}

final class SakinahNativeBridge: NSObject,
  UIImagePickerControllerDelegate,
  UINavigationControllerDelegate,
  ASWebAuthenticationPresentationContextProviding,
  CLLocationManagerDelegate
{
  private var pendingPhotoResult: FlutterResult?
  private var pendingPhotoMeta: [String: Any] = [:]
  private var webAuthSession: ASWebAuthenticationSession?
  private var audioPlayer: AVAudioPlayer?
  private var locationManager: CLLocationManager?
  private var pendingLocationResult: FlutterResult?
  private var locationTimeoutWorkItem: DispatchWorkItem?

  func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getCurrentLocation":
      requestCurrentLocation(result: result)
    case "capturePrayerPhoto":
      let args = call.arguments as? [String: Any] ?? [:]
      let source = args["source"] as? String ?? "camera"
      pendingPhotoMeta = args
      presentImagePicker(source: source, result: result)
    case "startWebAuth":
      let args = call.arguments as? [String: Any]
      let urlString = args?["url"] as? String ?? ""
      let scheme = args?["callbackScheme"] as? String ?? "sakinah"
      startWebAuth(urlString: urlString, scheme: scheme, result: result)
    case "schedulePrayerNotifications":
      let args = call.arguments as? [String: Any]
      let items = args?["items"] as? [[String: Any]] ?? []
      scheduleNotifications(items: items, result: result)
    case "playTestAlarmSound":
      playBundledAdzan(result: result)
    case "setWallpaper":
      let args = call.arguments as? [String: Any]
      let target = args?["target"] as? String ?? "both"
      if let typedData = args?["bytes"] as? FlutterStandardTypedData,
         let img = UIImage(data: typedData.data) {
        if target == "share" {
          presentImageShareSheet(image: img, result: result)
        } else {
          saveImageToPhotos(image: img, result: result)
        }
      } else {
        result(nil)
      }
    case "openLiveMakkahWallpaper":
      result("ios_photos_hint")
    case "syncWallpaperConfig":
      result(true)
    case "openAndroidScreensaverSettings":
      result("ios_in_app_screensaver")
    case "setKeepScreenOn":
      let args = call.arguments as? [String: Any]
      let enabled = args?["enabled"] as? Bool ?? false
      DispatchQueue.main.async {
        UIApplication.shared.isIdleTimerDisabled = enabled
      }
      result(true)
    case "hasOverlayPermission":
      result(false)
    case "requestOverlayPermission":
      result(false)
    case "openAppSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url)
        result(true)
      } else {
        result(false)
      }
    case "openExternalUrl":
      let args = call.arguments as? [String: Any]
      if let urlStr = args?["url"] as? String, let url = URL(string: urlStr) {
        UIApplication.shared.open(url)
        result(true)
      } else {
        result(false)
      }
    case "shareText":
      let args = call.arguments as? [String: Any]
      let text = args?["text"] as? String ?? ""
      shareText(text: text, result: result)
    case "setLockTaskMode":
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func saveImageToPhotos(image: UIImage, result: @escaping FlutterResult) {
    let performSave: () -> Void = {
      PHPhotoLibrary.shared().performChanges({
        PHAssetChangeRequest.creationRequestForAsset(from: image)
      }) { success, _ in
        DispatchQueue.main.async {
          result(success ? "saved_to_photos" : "error:photos_save_failed")
        }
      }
    }

    if #available(iOS 14, *) {
      let status = PHPhotoLibrary.authorizationStatus(for: .addOnly)
      if status == .authorized || status == .limited {
        performSave()
      } else if status == .notDetermined {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { newStatus in
          if newStatus == .authorized || newStatus == .limited {
            performSave()
          } else {
            DispatchQueue.main.async { result("error:photos_permission_denied") }
          }
        }
      } else {
        result("error:photos_permission_denied")
      }
    } else {
      UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
      result("saved_to_photos")
    }
  }

  private func presentImageShareSheet(image: UIImage, result: @escaping FlutterResult) {
    guard let presenter = topViewController() else {
      result(nil)
      return
    }
    let activity = UIActivityViewController(activityItems: [image], applicationActivities: nil)
    if let popover = activity.popoverPresentationController {
      popover.sourceView = presenter.view
      popover.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
    }
    presenter.present(activity, animated: true)
    result("shared_ios")
  }

  private func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let keyWindow = scenes.flatMap { $0.windows }.first { $0.isKeyWindow }
    var top = keyWindow?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }

  private func presentImagePicker(source: String, result: @escaping FlutterResult) {
    guard pendingPhotoResult == nil, let presenter = topViewController() else {
      result(nil)
      return
    }

    let launchPicker: (UIImagePickerController.SourceType) -> Void = { [weak self] sourceType in
      guard let self = self else { return }
      self.pendingPhotoResult = result
      let picker = UIImagePickerController()
      picker.delegate = self
      picker.sourceType = sourceType
      presenter.present(picker, animated: true)
    }

    if source == "camera" && UIImagePickerController.isSourceTypeAvailable(.camera) {
      let authStatus = AVCaptureDevice.authorizationStatus(for: .video)
      switch authStatus {
      case .authorized:
        launchPicker(.camera)
      case .notDetermined:
        AVCaptureDevice.requestAccess(for: .video) { granted in
          DispatchQueue.main.async {
            if granted {
              launchPicker(.camera)
            } else {
              result("error:camera_permission_denied")
            }
          }
        }
      default:
        result("error:camera_permission_denied")
      }
    } else {
      launchPicker(.photoLibrary)
    }
  }

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    picker.dismiss(animated: true)
    pendingPhotoResult?(nil)
    pendingPhotoResult = nil
    pendingPhotoMeta = [:]
  }

  func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
  ) {
    picker.dismiss(animated: true)
    let meta = pendingPhotoMeta
    pendingPhotoMeta = [:]
    guard let image = info[.originalImage] as? UIImage else {
      pendingPhotoResult?(nil)
      pendingPhotoResult = nil
      return
    }
    let stamped = stampVerificationWatermark(
      image: image,
      meta: meta,
      isLiveCamera: picker.sourceType == .camera
    )
    if let data = stamped.jpegData(compressionQuality: 0.74) {
      pendingPhotoResult?("data:image/jpeg;base64,\(data.base64EncodedString())")
    } else {
      pendingPhotoResult?(nil)
    }
    pendingPhotoResult = nil
  }

  private func stampVerificationWatermark(
    image: UIImage,
    meta: [String: Any],
    isLiveCamera: Bool
  ) -> UIImage {
    let origSize = image.size
    let maxDim = max(origSize.width, origSize.height)
    let targetMax = min(max(maxDim, 720), 960)
    let scale = maxDim > 0 ? (targetMax / maxDim) : 1.0
    let dstW = max(480, (origSize.width * scale).rounded())
    let dstH = max(480, (origSize.height * scale).rounded())
    let newSize = CGSize(width: dstW, height: dstH)

    let now = Date()
    let fmt = DateFormatter()
    fmt.locale = Locale(identifier: "id_ID")
    fmt.dateFormat = "EEE, dd MMM yyyy • HH:mm:ss"
    let tzHours = Int((Double(TimeZone.current.secondsFromGMT()) / 3600.0).rounded())
    let tzShort: String
    switch tzHours {
    case 7: tzShort = "WIB"
    case 8: tzShort = "WITA"
    case 9: tzShort = "WIT"
    default: tzShort = TimeZone.current.abbreviation() ?? "GMT"
    }
    let dateStr = "\(fmt.string(from: now)) \(tzShort)"

    let idFmt = DateFormatter()
    idFmt.locale = Locale(identifier: "en_US_POSIX")
    idFmt.dateFormat = "yyMMdd"
    let idDate = idFmt.string(from: now)

    let prayerName = (meta["prayerName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
    let prayerLabel = (prayerName?.isEmpty == false ? prayerName! : "Sholat")
    let cityRaw = (meta["cityName"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines)
    let cityLabel = (cityRaw?.isEmpty == false ? cityRaw! : "Lokasi Perangkat")
    let hijriDate = (meta["hijriDate"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

    let liveCoord = locationManager?.location?.coordinate
    let lat = liveCoord?.latitude ?? (meta["latitude"] as? Double)
    let lng = liveCoord?.longitude ?? (meta["longitude"] as? Double)
    let locStr: String
    if let lat = lat, let lng = lng {
      locStr = String(format: "%@  •  GPS %.4f, %.4f", cityLabel, lat, lng)
    } else {
      locStr = cityLabel
    }

    let prayerCode = String(prayerLabel.prefix(2)).uppercased()
    let seedStr = "\(Int(now.timeIntervalSince1970)):\(prayerLabel):\(lat ?? 0):\(lng ?? 0):\(isLiveCamera)"
    var hashVal: UInt32 = 5381
    for b in seedStr.utf8 {
      hashVal = ((hashVal << 5) &+ hashVal) &+ UInt32(b)
    }
    let verifyId = String(format: "ID: SKN-%@-%@-%04X", idDate, prayerCode, hashVal & 0xFFFF)

    let rendererFormat = UIGraphicsImageRendererFormat()
    rendererFormat.scale = 1.0
    rendererFormat.opaque = true

    return UIGraphicsImageRenderer(size: newSize, format: rendererFormat).image { ctx in
      image.draw(in: CGRect(origin: .zero, size: newSize))

      let pad = dstW * 0.032
      let baseFont = min(max(dstW * 0.026, 14), 24)
      let bannerH = baseFont * 6.6 + pad * 1.4
      let rect = CGRect(x: pad, y: dstH - bannerH - pad, width: dstW - pad * 2, height: bannerH)

      let path = UIBezierPath(roundedRect: rect, cornerRadius: 18)
      UIColor(red: 6/255, green: 28/255, blue: 21/255, alpha: 0.84).setFill()
      path.fill()
      UIColor(red: 246/255, green: 220/255, blue: 163/255, alpha: 0.70).setStroke()
      path.lineWidth = 2.0
      path.stroke()

      let innerX = rect.minX + pad * 0.9
      let maxTextW = rect.width - pad * 1.8
      let para = NSMutableParagraphStyle()
      para.lineBreakMode = .byTruncatingTail

      // Line 1: Header + Source Badge
      let titleY = rect.minY + pad * 0.65
      let badgeText = isLiveCamera ? "✓ KAMERA LANGSUNG" : "⚠ GALERI"
      let badgeAttrs: [NSAttributedString.Key: Any] = [
        .font: UIFont.systemFont(ofSize: baseFont * 0.76, weight: .bold),
        .foregroundColor: isLiveCamera
          ? UIColor(red: 11/255, green: 42/255, blue: 30/255, alpha: 1)
          : UIColor(red: 43/255, green: 26/255, blue: 5/255, alpha: 1),
      ]
      let badgeSize = (badgeText as NSString).size(withAttributes: badgeAttrs)
      let badgeW = badgeSize.width + baseFont * 1.0
      let badgeH = badgeSize.height + baseFont * 0.35
      let badgeRect = CGRect(
        x: rect.maxX - pad * 0.8 - badgeW,
        y: titleY,
        width: badgeW,
        height: badgeH
      )
      let badgePath = UIBezierPath(roundedRect: badgeRect, cornerRadius: 9)
      (isLiveCamera
        ? UIColor(red: 190/255, green: 242/255, blue: 100/255, alpha: 1)
        : UIColor(red: 251/255, green: 191/255, blue: 36/255, alpha: 1)
      ).setFill()
      badgePath.fill()
      (badgeText as NSString).draw(
        at: CGPoint(x: badgeRect.minX + baseFont * 0.5, y: badgeRect.minY + baseFont * 0.16),
        withAttributes: badgeAttrs
      )

      let headerText = "SAKINAH • BUKTI SHOLAT \(prayerLabel.uppercased())"
      let headerAttrs: [NSAttributedString.Key: Any] = [
        .font: UIFont.systemFont(ofSize: baseFont * 0.94, weight: .heavy),
        .foregroundColor: UIColor(red: 246/255, green: 220/255, blue: 163/255, alpha: 1),
        .paragraphStyle: para,
      ]
      (headerText as NSString).draw(
        in: CGRect(x: innerX, y: titleY, width: max(60, maxTextW - badgeW - 8), height: baseFont * 1.4),
        withAttributes: headerAttrs
      )

      // Line 2: Real-time Date & Clock (+ Hijri)
      let line2Y = titleY + baseFont * 1.65
      let fullTimeLine = hijriDate.isEmpty ? dateStr : "\(dateStr) • \(hijriDate)"
      let timeAttrs: [NSAttributedString.Key: Any] = [
        .font: UIFont.systemFont(ofSize: baseFont * 1.0, weight: .bold),
        .foregroundColor: UIColor.white,
        .paragraphStyle: para,
      ]
      (fullTimeLine as NSString).draw(
        in: CGRect(x: innerX, y: line2Y, width: maxTextW, height: baseFont * 1.4),
        withAttributes: timeAttrs
      )

      // Line 3: Location + GPS Coordinates
      let line3Y = line2Y + baseFont * 1.48
      let locAttrs: [NSAttributedString.Key: Any] = [
        .font: UIFont.systemFont(ofSize: baseFont * 0.90, weight: .medium),
        .foregroundColor: UIColor(red: 216/255, green: 243/255, blue: 232/255, alpha: 1),
        .paragraphStyle: para,
      ]
      (locStr as NSString).draw(
        in: CGRect(x: innerX, y: line3Y, width: maxTextW, height: baseFont * 1.4),
        withAttributes: locAttrs
      )

      // Line 4: Verification ID
      let line4Y = line3Y + baseFont * 1.38
      let footAttrs: [NSAttributedString.Key: Any] = [
        .font: UIFont.systemFont(ofSize: baseFont * 0.78, weight: .semibold),
        .foregroundColor: UIColor(red: 246/255, green: 220/255, blue: 163/255, alpha: 0.82),
        .paragraphStyle: para,
      ]
      let footText = "\(verifyId)  •  Terverifikasi Perangkat"
      (footText as NSString).draw(
        in: CGRect(x: innerX, y: line4Y, width: maxTextW, height: baseFont * 1.3),
        withAttributes: footAttrs
      )
    }
  }

  private func startWebAuth(urlString: String, scheme: String, result: @escaping FlutterResult) {
    guard let url = URL(string: urlString) else {
      result(FlutterError(code: "INVALID_URL", message: "URL login tidak valid.", details: nil))
      return
    }
    let session = ASWebAuthenticationSession(url: url, callbackURLScheme: scheme) {
      [weak self] callbackURL, error in
      self?.webAuthSession = nil
      if let callbackURL = callbackURL {
        result(callbackURL.absoluteString)
      } else if let error = error {
        result(FlutterError(code: "AUTH_ERROR", message: error.localizedDescription, details: nil))
      } else {
        result(nil)
      }
    }
    session.presentationContextProvider = self
    session.prefersEphemeralWebBrowserSession = false
    webAuthSession = session
    session.start()
  }

  func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    if let win = scenes.flatMap({ $0.windows }).first(where: { $0.isKeyWindow }) {
      return win
    }
    return ASPresentationAnchor()
  }

  private func scheduleNotifications(items: [[String: Any]], result: @escaping FlutterResult) {
    let center = UNUserNotificationCenter.current()
    center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
      guard granted else {
        DispatchQueue.main.async { result(false) }
        return
      }
      center.removeAllPendingNotificationRequests()

      for item in items {
        guard let key = item["key"] as? String,
              let title = item["title"] as? String,
              let body = item["body"] as? String,
              let hour = item["hour"] as? Int,
              let minute = item["minute"] as? Int
        else { continue }

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: "adzan_sakinah.wav"))

        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
        center.add(UNNotificationRequest(identifier: "sakinah_prayer_\(key)", content: content, trigger: trigger))
      }
      DispatchQueue.main.async { result(true) }
    }
  }

  private func playBundledAdzan(result: @escaping FlutterResult) {
    if let existing = audioPlayer, existing.isPlaying {
      existing.stop()
      audioPlayer = nil
      result(true)
      return
    }
    guard let url = Bundle.main.url(forResource: "adzan_sakinah", withExtension: "wav") else {
      AudioServicesPlaySystemSound(1005)
      result(true)
      return
    }
    do {
      try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
      try AVAudioSession.sharedInstance().setActive(true)
      let player = try AVAudioPlayer(contentsOf: url)
      player.prepareToPlay()
      player.play()
      self.audioPlayer = player
      result(true)
    } catch {
      AudioServicesPlaySystemSound(1005)
      result(true)
    }
  }

  private func shareText(text: String, result: @escaping FlutterResult) {
    guard let presenter = topViewController(), !text.isEmpty else {
      result(false)
      return
    }
    let activity = UIActivityViewController(activityItems: [text], applicationActivities: nil)
    if let popover = activity.popoverPresentationController {
      popover.sourceView = presenter.view
      popover.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
    }
    presenter.present(activity, animated: true)
    result(true)
  }

  private func requestCurrentLocation(result: @escaping FlutterResult) {
    guard pendingLocationResult == nil else {
      result(nil)
      return
    }
    pendingLocationResult = result
    let manager = locationManager ?? CLLocationManager()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyKilometer
    self.locationManager = manager

    let status: CLAuthorizationStatus
    if #available(iOS 14.0, *) {
      status = manager.authorizationStatus
    } else {
      status = CLLocationManager.authorizationStatus()
    }

    switch status {
    case .authorizedWhenInUse, .authorizedAlways:
      startSingleLocationFix()
    case .notDetermined:
      scheduleLocationTimeout(seconds: 12)
      manager.requestWhenInUseAuthorization()
    default:
      finishLocation(payload: nil)
    }
  }

  private func startSingleLocationFix() {
    if let cached = locationManager?.location,
       abs(cached.timestamp.timeIntervalSinceNow) < 1800 {
      reverseGeocodeAndFinish(location: cached)
      return
    }
    scheduleLocationTimeout(seconds: 7)
    locationManager?.requestLocation()
  }

  private func scheduleLocationTimeout(seconds: Double) {
    locationTimeoutWorkItem?.cancel()
    let work = DispatchWorkItem { [weak self] in
      guard let self = self, self.pendingLocationResult != nil else { return }
      if let cached = self.locationManager?.location {
        self.reverseGeocodeAndFinish(location: cached)
      } else {
        self.finishLocation(payload: nil)
      }
    }
    locationTimeoutWorkItem = work
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
  }

  private func finishLocation(payload: [String: Any]?) {
    locationTimeoutWorkItem?.cancel()
    locationTimeoutWorkItem = nil
    guard let callback = pendingLocationResult else { return }
    pendingLocationResult = nil
    DispatchQueue.main.async {
      callback(payload)
    }
  }

  private func reverseGeocodeAndFinish(location: CLLocation) {
    locationTimeoutWorkItem?.cancel()
    locationTimeoutWorkItem = nil
    let lat = location.coordinate.latitude
    let lng = location.coordinate.longitude
    let tzOffset = Int((Double(TimeZone.current.secondsFromGMT()) / 3600.0).rounded())

    CLGeocoder().reverseGeocodeLocation(location) { [weak self] placemarks, _ in
      let place = placemarks?.first
      let rawName = place?.locality ?? place?.subAdministrativeArea ?? place?.administrativeArea ?? ""
      let cleaned = rawName
        .replacingOccurrences(of: "Kota ", with: "")
        .replacingOccurrences(of: "City of ", with: "")
        .trimmingCharacters(in: .whitespacesAndNewlines)
      let payload: [String: Any] = [
        "latitude": lat,
        "longitude": lng,
        "cityName": cleaned,
        "tzOffsetHours": tzOffset,
      ]
      self?.finishLocation(payload: payload)
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    guard pendingLocationResult != nil else { return }
    let status: CLAuthorizationStatus
    if #available(iOS 14.0, *) {
      status = manager.authorizationStatus
    } else {
      status = CLLocationManager.authorizationStatus()
    }
    if status == .authorizedWhenInUse || status == .authorizedAlways {
      startSingleLocationFix()
    } else if status != .notDetermined {
      finishLocation(payload: nil)
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    guard pendingLocationResult != nil, let loc = locations.last else { return }
    reverseGeocodeAndFinish(location: loc)
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    guard pendingLocationResult != nil else { return }
    if let cached = manager.location {
      reverseGeocodeAndFinish(location: cached)
    } else {
      finishLocation(payload: nil)
    }
  }
}

final class SakinahCompassStreamHandler: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private let locationManager = CLLocationManager()
  private var eventSink: FlutterEventSink?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    self.eventSink = events
    locationManager.delegate = self
    if CLLocationManager.headingAvailable() {
      locationManager.headingFilter = 2
      locationManager.startUpdatingHeading()
    }
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    locationManager.stopUpdatingHeading()
    eventSink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    let deg = newHeading.trueHeading >= 0 ? newHeading.trueHeading : newHeading.magneticHeading
    eventSink?(deg)
  }
}
