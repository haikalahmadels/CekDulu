package id.cekdulu.app.apk

import android.content.Context
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.os.Build
import java.io.File
import java.security.MessageDigest

/** Reads an APK without installing it (ARCHITECTURE §6.5). Never throws. */
object ApkInspector {
    private const val FLAGS =
        PackageManager.GET_PERMISSIONS or PackageManager.GET_SERVICES or PackageManager.GET_RECEIVERS

    fun inspect(context: Context, path: String, originalName: String): Map<String, Any?> {
        val file = File(path)
        val result = mutableMapOf<String, Any?>(
            "parseable" to false,
            "originalName" to originalName,
            "sizeBytes" to file.length(),
            "sha256" to sha256(file),
            "permissions" to emptyList<String>(),
            "services" to emptyList<Map<String, String?>>(),
            "receivers" to emptyList<Map<String, String?>>(),
        )
        try {
            val pm = context.packageManager
            val info = archiveInfo(pm, path) ?: return result
            val app = info.applicationInfo
            // Needed so the label and icon resolve from the archive itself.
            app?.sourceDir = path
            app?.publicSourceDir = path
            result["parseable"] = true
            result["packageName"] = info.packageName
            result["label"] = app?.let { pm.getApplicationLabel(it).toString() }
            result["versionName"] = info.versionName
            result["minSdk"] = app?.minSdkVersion
            result["targetSdk"] = app?.targetSdkVersion
            result["permissions"] = info.requestedPermissions?.toList() ?: emptyList<String>()
            result["services"] = info.services?.map { mapOf("name" to it.name, "permission" to it.permission) }
                ?: emptyList<Map<String, String?>>()
            result["receivers"] = info.receivers?.map { mapOf("name" to it.name, "permission" to it.permission) }
                ?: emptyList<Map<String, String?>>()
        } catch (_: Throwable) {
            result["parseable"] = false
        }
        return result
    }

    private fun archiveInfo(pm: PackageManager, path: String): PackageInfo? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.getPackageArchiveInfo(path, PackageManager.PackageInfoFlags.of(FLAGS.toLong()))
        } else {
            @Suppress("DEPRECATION")
            pm.getPackageArchiveInfo(path, FLAGS)
        }

    /** Streaming SHA-256 (64 KB buffer) so large APKs never sit in memory. */
    private fun sha256(file: File): String = try {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(64 * 1024)
            while (true) {
                val n = input.read(buffer)
                if (n < 0) break
                digest.update(buffer, 0, n)
            }
        }
        digest.digest().joinToString("") { "%02x".format(it) }
    } catch (_: Throwable) {
        ""
    }
}
