import Cocoa
import FlutterMacOS

public class FlutterAppSecurityPlugin: NSObject, FlutterPlugin {
    private var screenChannel: FlutterMethodChannel?
    private var tamperingChannel: FlutterMethodChannel?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let instance = FlutterAppSecurityPlugin()

        // Screen security channel
        let screenChannel = FlutterMethodChannel(
            name: "flutter_app_security/screen",
            binaryMessenger: registrar.messenger
        )
        screenChannel.setMethodCallHandler(instance.handleScreenMethod)
        instance.screenChannel = screenChannel

        // Tampering detection channel
        let tamperingChannel = FlutterMethodChannel(
            name: "flutter_app_security/tampering",
            binaryMessenger: registrar.messenger
        )
        tamperingChannel.setMethodCallHandler(instance.handleTamperingMethod)
        instance.tamperingChannel = tamperingChannel

        registrar.addMethodCallDelegate(instance, channel: screenChannel)
    }

    private func handleScreenMethod(call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "enableScreenProtection":
            enableScreenProtection(result: result)
        case "disableScreenProtection":
            disableScreenProtection(result: result)
        case "isScreenBeingCaptured":
            isScreenBeingCaptured(result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    private func handleTamperingMethod(call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "verifyCodeSignature":
            verifyCodeSignature(result: result)
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Screen Security

    private func enableScreenProtection(result: @escaping FlutterResult) {
        // macOS doesn't have a direct equivalent to FLAG_SECURE
        // We can set the window's sharing type to none
        DispatchQueue.main.async {
            if let window = NSApplication.shared.mainWindow {
                window.sharingType = .none
            }
            result(true)
        }
    }

    private func disableScreenProtection(result: @escaping FlutterResult) {
        DispatchQueue.main.async {
            if let window = NSApplication.shared.mainWindow {
                window.sharingType = .readOnly
            }
            result(true)
        }
    }

    private func isScreenBeingCaptured(result: @escaping FlutterResult) {
        if #available(macOS 10.15, *) {
            let isCaptured = CGDisplayStream.isRunning
            result(isCaptured)
        } else {
            // On older macOS, check if any screen recording is active
            result(false)
        }
    }

    // MARK: - Tampering Detection

    private func verifyCodeSignature(result: @escaping FlutterResult) {
        // Verify the app's code signature
        let task = Process()
        task.launchPath = "/usr/bin/codesign"
        task.arguments = ["-v", Bundle.main.bundlePath]

        let pipe = Pipe()
        task.standardError = pipe

        do {
            try task.run()
            task.waitUntilExit()
            result(task.terminationStatus == 0)
        } catch {
            result(false)
        }
    }
}

// Extension to check if screen capture is running
@available(macOS 10.15, *)
extension CGDisplayStream {
    static var isRunning: Bool {
        // Check if screen is being captured
        // This is a simplified check - in production, you might want more sophisticated detection
        let runningApplications = NSWorkspace.shared.runningApplications
        let screenRecordingApps = ["QuickTime Player", "Screen Recording", "OBS", "Loom"]

        for app in runningApplications {
            if let name = app.localizedName,
               screenRecordingApps.contains(where: { name.contains($0) }) {
                return true
            }
        }
        return false
    }
}
