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
      let args = call.arguments as? [String: Any]
      let source = args?["source"] as? String ?? "camera"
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
  }

  func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
  ) {
    picker.dismiss(animated: true)
    guard let image = info[.originalImage] as? UIImage else {
      pendingPhotoResult?(nil)
      pendingPhotoResult = nil
      return
    }
    let resized = resizeImage(image: image, maxSide: 720)
    if let data = resized.jpegData(compressionQuality: 0.65) {
      pendingPhotoResult?("data:image/jpeg;base64,\(data.base64EncodedString())")
    } else {
      pendingPhotoResult?(nil)
    }
    pendingPhotoResult = nil
  }

  private func resizeImage(image: UIImage, maxSide: CGFloat) -> UIImage {
    let size = image.size
    let maxDim = max(size.width, size.height)
    guard maxDim > maxSide else { return image }
    let scale = maxSide / maxDim
    let newSize = CGSize(width: size.width * scale, height: size.height * scale)
    return UIGraphicsImageRenderer(size: newSize).image { _ in
      image.draw(in: CGRect(origin: .zero, size: newSize))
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
