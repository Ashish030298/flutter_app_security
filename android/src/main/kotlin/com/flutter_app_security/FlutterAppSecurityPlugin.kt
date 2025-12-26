package com.flutter_app_security

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import java.io.BufferedReader
import java.io.File
import java.io.InputStreamReader
import java.security.MessageDigest

/**
 * Flutter App Security Plugin for Android
 *
 * Provides native security features:
 * - Root detection
 * - Screen security (FLAG_SECURE)
 * - App tampering detection
 * - Hooking framework detection
 */
class FlutterAppSecurityPlugin : FlutterPlugin, MethodCallHandler, ActivityAware {

    private lateinit var rootChannel: MethodChannel
    private lateinit var screenChannel: MethodChannel
    private lateinit var tamperingChannel: MethodChannel
    private var activity: Activity? = null
    private var context: Context? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext

        rootChannel = MethodChannel(binding.binaryMessenger, "flutter_app_security/root")
        rootChannel.setMethodCallHandler(this)

        screenChannel = MethodChannel(binding.binaryMessenger, "flutter_app_security/screen")
        screenChannel.setMethodCallHandler(this)

        tamperingChannel = MethodChannel(binding.binaryMessenger, "flutter_app_security/tampering")
        tamperingChannel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        rootChannel.setMethodCallHandler(null)
        screenChannel.setMethodCallHandler(null)
        tamperingChannel.setMethodCallHandler(null)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        when (call.method) {
            // Root Detection
            "checkBuildTags" -> result.success(checkBuildTags())
            "isRooted" -> result.success(isDeviceRooted())

            // Screen Security
            "enableSecureFlag" -> enableSecureFlag(result)
            "disableSecureFlag" -> disableSecureFlag(result)

            // Tampering Detection
            "getAppSignature" -> result.success(getAppSignature())
            "isDebugCertificate" -> result.success(isDebugCertificate())
            "getInstallerPackage" -> result.success(getInstallerPackage())
            "isPackageInstalled" -> {
                val packageName = call.argument<String>("packageName")
                result.success(isPackageInstalled(packageName ?: ""))
            }
            "getPackageName" -> result.success(context?.packageName)

            else -> result.notImplemented()
        }
    }

    // ==================== ROOT DETECTION ====================

    private fun checkBuildTags(): Boolean {
        val buildTags = Build.TAGS
        return buildTags != null && buildTags.contains("test-keys")
    }

    private fun isDeviceRooted(): Boolean {
        return checkBuildTags() || checkRootPaths() || checkSuBinary()
    }

    private fun checkRootPaths(): Boolean {
        val paths = arrayOf(
            "/system/app/Superuser.apk",
            "/system/xbin/su",
            "/system/bin/su",
            "/sbin/su",
            "/data/local/xbin/su",
            "/data/local/bin/su",
            "/data/local/su",
            "/su/bin/su",
            "/magisk/.core",
            "/sbin/.magisk",
            "/data/adb/magisk"
        )

        for (path in paths) {
            if (File(path).exists()) {
                return true
            }
        }
        return false
    }

    private fun checkSuBinary(): Boolean {
        return try {
            val process = Runtime.getRuntime().exec(arrayOf("/system/xbin/which", "su"))
            val reader = BufferedReader(InputStreamReader(process.inputStream))
            val line = reader.readLine()
            reader.close()
            line != null
        } catch (e: Exception) {
            false
        }
    }

    // ==================== SCREEN SECURITY ====================

    private fun enableSecureFlag(result: Result) {
        try {
            activity?.runOnUiThread {
                activity?.window?.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
            result.success(true)
        } catch (e: Exception) {
            result.error("SCREEN_ERROR", e.message, null)
        }
    }

    private fun disableSecureFlag(result: Result) {
        try {
            activity?.runOnUiThread {
                activity?.window?.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
            }
            result.success(true)
        } catch (e: Exception) {
            result.error("SCREEN_ERROR", e.message, null)
        }
    }

    // ==================== TAMPERING DETECTION ====================

    private fun getAppSignature(): String? {
        return try {
            val ctx = context ?: return null
            val packageName = ctx.packageName

            val signatures: Array<Signature> = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val packageInfo = ctx.packageManager.getPackageInfo(
                    packageName,
                    PackageManager.GET_SIGNING_CERTIFICATES
                )
                packageInfo.signingInfo?.apkContentsSigners ?: arrayOf()
            } else {
                @Suppress("DEPRECATION")
                val packageInfo = ctx.packageManager.getPackageInfo(
                    packageName,
                    PackageManager.GET_SIGNATURES
                )
                @Suppress("DEPRECATION")
                packageInfo.signatures ?: arrayOf()
            }

            if (signatures.isNotEmpty()) {
                val md = MessageDigest.getInstance("SHA-256")
                md.update(signatures[0].toByteArray())
                bytesToHex(md.digest())
            } else {
                null
            }
        } catch (e: Exception) {
            null
        }
    }

    private fun isDebugCertificate(): Boolean {
        return try {
            val ctx = context ?: return false
            val appInfo = ctx.applicationInfo
            (appInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0
        } catch (e: Exception) {
            false
        }
    }

    private fun getInstallerPackage(): String? {
        return try {
            val ctx = context ?: return null
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                ctx.packageManager.getInstallSourceInfo(ctx.packageName).installingPackageName
            } else {
                @Suppress("DEPRECATION")
                ctx.packageManager.getInstallerPackageName(ctx.packageName)
            }
        } catch (e: Exception) {
            null
        }
    }

    private fun isPackageInstalled(packageName: String): Boolean {
        return try {
            val ctx = context ?: return false
            ctx.packageManager.getPackageInfo(packageName, 0)
            true
        } catch (e: PackageManager.NameNotFoundException) {
            false
        }
    }

    private fun bytesToHex(bytes: ByteArray): String {
        val hexChars = CharArray(bytes.size * 2)
        for (i in bytes.indices) {
            val v = bytes[i].toInt() and 0xFF
            hexChars[i * 2] = "0123456789ABCDEF"[v ushr 4]
            hexChars[i * 2 + 1] = "0123456789ABCDEF"[v and 0x0F]
        }
        return String(hexChars)
    }
}
