import Flutter
import UIKit

/**
 * Flutter App Security Plugin for iOS
 *
 * Provides native security features:
 * - Jailbreak detection
 * - Screen security (secure text field overlay)
 * - Code signing verification
 * - Screen recording detection
 */
public class FlutterAppSecurityPlugin: NSObject, FlutterPlugin {

    private var secureTextField: UITextField?

    public static func register(with registrar: FlutterPluginRegistrar) {
        let rootChannel = FlutterMethodChannel(
            name: "flutter_app_security/root",
            binaryMessenger: registrar.messenger()
        )
        let screenChannel = FlutterMethodChannel(
            name: "flutter_app_security/screen",
            binaryMessenger: registrar.messenger()
        )
        let tamperingChannel = FlutterMethodChannel(
            name: "flutter_app_security/tampering",
            binaryMessenger: registrar.messenger()
        )

        let instance = FlutterAppSecurityPlugin()
        registrar.addMethodCallDelegate(instance, channel: rootChannel)
        registrar.addMethodCallDelegate(instance, channel: screenChannel)
        registrar.addMethodCallDelegate(instance, channel: tamperingChannel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        // Jailbreak Detection
        case "canOpenCydiaUrl":
            result(canOpenCydiaUrl())
        case "isJailbroken":
            result(isDeviceJailbroken())

        // Screen Security
        case "enableScreenProtection":
            enableScreenProtection(result: result)
        case "disableScreenProtection":
            disableScreenProtection(result: result)
        case "isScreenBeingCaptured":
            result(isScreenBeingCaptured())

        // Tampering Detection
        case "verifyCodeSignature":
            result(verifyCodeSignature())

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Jailbreak Detection

    private func canOpenCydiaUrl() -> Bool {
        if let url = URL(string: "cydia://package/com.example.package") {
            return UIApplication.shared.canOpenURL(url)
        }
        return false
    }

    private func isDeviceJailbroken() -> Bool {
        #if targetEnvironment(simulator)
        return false
        #else

        // Check for jailbreak files
        let jailbreakPaths = [
            "/Applications/Cydia.app",
            "/Applications/Sileo.app",
            "/Applications/Zebra.app",
            "/Library/MobileSubstrate/MobileSubstrate.dylib",
            "/bin/bash",
            "/usr/sbin/sshd",
            "/etc/apt",
            "/private/var/lib/apt/",
            "/private/var/lib/cydia",
            "/private/var/stash",
            "/usr/libexec/sftp-server",
            "/usr/bin/ssh",
            "/.installed_unc0ver",
            "/.bootstrapped_electra",
            "/usr/lib/libjailbreak.dylib"
        ]

        for path in jailbreakPaths {
            if FileManager.default.fileExists(atPath: path) {
                return true
            }
        }

        // Check if can write outside sandbox
        let testPath = "/private/jailbreak_test"
        do {
            try "test".write(toFile: testPath, atomically: true, encoding: .utf8)
            try FileManager.default.removeItem(atPath: testPath)
            return true
        } catch {
            // Expected - cannot write outside sandbox
        }

        // Check for symbolic links
        let symlinks = ["/Applications", "/Library/Ringtones", "/Library/Wallpaper"]
        for path in symlinks {
            var s = stat()
            if lstat(path, &s) == 0 {
                if (s.st_mode & S_IFLNK) == S_IFLNK {
                    return true
                }
            }
        }

        // Check Cydia URL
        if canOpenCydiaUrl() {
            return true
        }

        return false
        #endif
    }

    // MARK: - Screen Security

    private func enableScreenProtection(result: @escaping FlutterResult) {
        DispatchQueue.main.async { [weak self] in
            guard let window = UIApplication.shared.windows.first else {
                result(false)
                return
            }

            // Create secure text field overlay
            let secureField = UITextField()
            secureField.isSecureTextEntry = true
            secureField.isUserInteractionEnabled = false
            secureField.frame = window.bounds
            secureField.alpha = 0.01

            window.addSubview(secureField)

            if let sublayers = secureField.layer.sublayers {
                for layer in sublayers {
                    layer.addSublayer(window.layer)
                }
            }

            self?.secureTextField = secureField

            // Listen for screen capture
            NotificationCenter.default.addObserver(
                self as Any,
                selector: #selector(self?.screenCaptureChanged),
                name: UIScreen.capturedDidChangeNotification,
                object: nil
            )

            result(true)
        }
    }

    private func disableScreenProtection(result: @escaping FlutterResult) {
        DispatchQueue.main.async { [weak self] in
            self?.secureTextField?.removeFromSuperview()
            self?.secureTextField = nil

            NotificationCenter.default.removeObserver(
                self as Any,
                name: UIScreen.capturedDidChangeNotification,
                object: nil
            )

            result(true)
        }
    }

    @objc private func screenCaptureChanged() {
        // Screen recording state changed
    }

    private func isScreenBeingCaptured() -> Bool {
        return UIScreen.main.isCaptured
    }

    // MARK: - Tampering Detection

    private func verifyCodeSignature() -> Bool {
        guard let bundlePath = Bundle.main.bundlePath as NSString? else {
            return false
        }

        // Check Info.plist
        let infoPlistPath = bundlePath.appendingPathComponent("Info.plist")
        if !FileManager.default.fileExists(atPath: infoPlistPath) {
            return false
        }

        // Check _CodeSignature
        let codeSignaturePath = bundlePath.appendingPathComponent("_CodeSignature")
        if !FileManager.default.fileExists(atPath: codeSignaturePath) {
            return false
        }

        return true
    }
}
