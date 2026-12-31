import Cocoa
import UniformTypeIdentifiers
import AVFoundation
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  // Ask Flutter before closing this single-window application, while the
  // editor is still on screen and able to show the save dialog.
  override func performClose(_ sender: Any?) {
    guard attachedSheet == nil else { NSSound.beep(); return }
    NSApp.terminate(sender)
  }

  private var player: AVAudioPlayer?
  // Flutter maps horizontal and vertical cursors on macOS. Use a native
  // double-ended arrow for each diagonal as well.
  private static func cornerCursor(_ reverse: Bool) -> NSCursor {
    let image = NSImage(size: NSSize(width: 22, height: 22), flipped: true) { _ in
      let arrow = NSBezierPath()
      func point(_ x: CGFloat, _ y: CGFloat) -> NSPoint {
        return NSPoint(x: reverse ? 22 - x : x, y: y)
      }
      arrow.move(to: point(3, 3))
      arrow.line(to: point(19, 19))
      arrow.move(to: point(3, 10))
      arrow.line(to: point(3, 3))
      arrow.line(to: point(10, 3))
      arrow.move(to: point(12, 19))
      arrow.line(to: point(19, 19))
      arrow.line(to: point(19, 12))
      arrow.lineJoinStyle = .round
      arrow.lineCapStyle = .round
      NSColor.white.setStroke()
      arrow.lineWidth = 4
      arrow.stroke()
      NSColor.black.setStroke()
      arrow.lineWidth = 2
      arrow.stroke()
      return true
    }
    return NSCursor(image: image, hotSpot: NSPoint(x: 11, y: 11))
  }

  private static let diagonals = [cornerCursor(false), cornerCursor(true)]

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
    self.title = "모눈"
    let audio = FlutterMethodChannel(name: "monun/audio",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    audio.setMethodCallHandler { [weak self] call, result in
      guard let window = self else { result(false); return }
      if call.method == "mail" {
        guard let text = call.arguments as? String, let url = URL(string: text), url.scheme == "mailto" else { result(false); return }
        result(NSWorkspace.shared.open(url)); return
      }
      if call.method == "project" || call.method == "picture" || call.method == "font" {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = call.method == "project"
          ? [UTType(filenameExtension: "monun") ?? UTType(importedAs: "com.studiomonun.project", conformingTo: .data)]
          : call.method == "font"
            ? [UTType(filenameExtension: "ttf") ?? .data, UTType(filenameExtension: "otf") ?? .data]
            : [.png, .jpeg]
        panel.allowsMultipleSelection = false
        panel.beginSheetModal(for: window) { response in
          guard response == .OK, let url = panel.url else { result(nil); return }
          do {
            let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            guard size <= (call.method == "project" ? 67108864 : call.method == "font" ? 16777216 : 8388608) else {
              result(FlutterError(code:"size",message:"파일이 너무 큽니다.",details:nil)); return
            }
            result(FlutterStandardTypedData(bytes: try Data(contentsOf: url)))
          } catch { result(FlutterError(code:"read",message:error.localizedDescription,details:nil)) }
        }
        return
      }
      if call.method == "jpeg" {
        guard let png = call.arguments as? FlutterStandardTypedData,
          let image = NSBitmapImageRep(data: png.data),
          let data = image.representation(using: .jpeg, properties: [.compressionFactor: 0.96])
        else { result(FlutterError(code:"jpeg",message:"JPG 변환 실패",details:nil)); return }
        result(FlutterStandardTypedData(bytes: data)); return
      }
      if ["play","stop"].contains(call.method) {
      window.player?.stop()
      window.player = nil
      }
      if call.method == "stop" { result(nil); return }
      guard let bytes = call.arguments as? FlutterStandardTypedData else {
        result(FlutterMethodNotImplemented); return
      }
      do {
        if call.method == "play" {
          let sound = try AVAudioPlayer(data: bytes.data)
          window.player = sound
          if sound.play() { result(nil) }
          else { result(FlutterError(code: "audio", message: "재생 실패", details: nil)) }
          return
        }
        guard ["wav","mid","pdf","png","jpg","svg","hwpx","monun","zip","eml"].contains(call.method) else {
          result(FlutterMethodNotImplemented); return
        }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "MONUN." + call.method
        if let type = UTType(filenameExtension: call.method) {
          panel.allowedContentTypes = [type]
        } else {
          panel.allowedContentTypes = [UTType(importedAs: "com.studiomonun.file.\(call.method)", conformingTo: .data)]
        }
        panel.beginSheetModal(for: window) { response in
          guard response == .OK, let url = panel.url else { result(false); return }
          do {
            try bytes.data.write(to: url, options: .atomic)
            result(true)
          } catch {
            result(FlutterError(code: "save", message: error.localizedDescription, details: nil))
          }
        }
      } catch {
        result(FlutterError(code: "audio", message: error.localizedDescription, details: nil))
      }
    }
    let channel = FlutterMethodChannel(
      name: "jeongganbo/window", binaryMessenger: flutterViewController.engine.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      if call.method == "cornerCursor", let direction = call.arguments as? String {
        MainFlutterWindow.diagonals[direction == "nesw" ? 1 : 0].set()
        result(nil)
        return
      }
      guard call.method == "appearance", let look = call.arguments as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      if look == "system" {
        self?.appearance = nil
      } else {
        self?.appearance = NSAppearance(named: look == "muk" ? .darkAqua : .aqua)
      }
      result(nil)
    }
  }
}
