package com.quartzwrt.quartzwrt_app

import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private var multicastLock: WifiManager.MulticastLock? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // mDNS 局域网发现：Android 的 Wi-Fi 栈默认过滤组播包，必须持有
        // WifiManager.MulticastLock 才能收到 224.0.0.251:5353。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "quartz/multicast")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "acquire" -> {
                        try {
                            val lock = multicastLock ?: run {
                                val wifi = applicationContext
                                    .getSystemService(Context.WIFI_SERVICE) as WifiManager
                                wifi.createMulticastLock("quartz-mdns").apply {
                                    setReferenceCounted(false)
                                }.also { multicastLock = it }
                            }
                            if (!lock.isHeld) lock.acquire()
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("multicast_lock_failed", e.message, null)
                        }
                    }

                    "release" -> {
                        try {
                            multicastLock?.let { if (it.isHeld) it.release() }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("multicast_unlock_failed", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }

        // WP-19 App 自更新：校验下载的 APK 并通过 FileProvider 拉起系统安装器。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "quartz/updater")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canInstall" -> result.success(canInstall())

                    "openInstallSettings" -> {
                        try {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                                startActivity(
                                    Intent(
                                        Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                        Uri.parse("package:$packageName"),
                                    ),
                                )
                            }
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("open_settings_failed", e.message, null)
                        }
                    }

                    "abi" -> result.success(Build.SUPPORTED_ABIS.firstOrNull() ?: "")

                    "verifyApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrEmpty()) {
                            result.error("bad_args", "path required", null)
                        } else {
                            try {
                                result.success(verifyApk(path))
                            } catch (e: Exception) {
                                result.error("verify_failed", e.message, null)
                            }
                        }
                    }

                    "install" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrEmpty()) {
                            result.error("bad_args", "path required", null)
                        } else {
                            try {
                                installApk(path)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("install_failed", e.message, null)
                            }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun canInstall(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }

    /** 解析下载 APK，校验包名与签名证书与已安装 App 一致。 */
    private fun verifyApk(path: String): Map<String, Any> {
        val pm = packageManager
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }
        val archive = pm.getPackageArchiveInfo(path, flags)
            ?: return mapOf("ok" to false, "error" to "parse_failed")
        if (archive.packageName != packageName) {
            return mapOf(
                "ok" to false,
                "error" to "package_mismatch",
                "packageName" to (archive.packageName ?: ""),
            )
        }
        val archiveCerts = signerCerts(archive, flags)
        val currentCerts = try {
            signerCerts(pm.getPackageInfo(packageName, flags), flags)
        } catch (_: Exception) {
            emptySet()
        }
        val ok = archiveCerts.isNotEmpty() && archiveCerts == currentCerts
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            archive.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            archive.versionCode.toLong()
        }
        return mapOf(
            "ok" to ok,
            "error" to if (ok) "" else "signature_mismatch",
            "packageName" to (archive.packageName ?: ""),
            "versionName" to (archive.versionName ?: ""),
            "versionCode" to versionCode,
        )
    }

    private fun signerCerts(info: PackageInfo, flags: Int): Set<String> {
        val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.apkContentsSigners
        } else {
            @Suppress("DEPRECATION")
            info.signatures
        }
        return (signatures ?: emptyArray()).map { sha256(it.toByteArray()) }.toSet()
    }

    private fun sha256(bytes: ByteArray): String =
        MessageDigest.getInstance("SHA-256").digest(bytes)
            .joinToString("") { "%02x".format(it.toInt() and 0xff) }

    private fun installApk(path: String) {
        val file = File(path)
        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            clipData = ClipData.newRawUri("", uri)
        }
        startActivity(intent)
    }

    override fun onDestroy() {
        try {
            multicastLock?.let { if (it.isHeld) it.release() }
        } catch (_: Exception) {
            // ignore
        }
        multicastLock = null
        super.onDestroy()
    }
}
