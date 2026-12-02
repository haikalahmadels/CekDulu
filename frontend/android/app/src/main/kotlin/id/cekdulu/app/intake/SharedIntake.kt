package id.cekdulu.app.intake

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import java.io.File

/**
 * Turns SEND / SEND_MULTIPLE / VIEW intents into a payload for Dart and copies
 * every shared file to cacheDir/incoming/, because the sender's URI grant is
 * temporary (ARCHITECTURE §6.4).
 */
object SharedIntake {
    private const val APK_MIME = "application/vnd.android.package-archive"
    private const val MAX_IMAGES = 5
    private const val MAX_AGE_MS = 24 * 60 * 60 * 1000L

    fun read(context: Context, intent: Intent?): Map<String, Any?>? {
        intent ?: return null
        val uris: List<Uri> = when (intent.action) {
            Intent.ACTION_SEND -> listOfNotNull(streamExtra(intent))
            Intent.ACTION_SEND_MULTIPLE -> streamListExtra(intent)
            Intent.ACTION_VIEW -> listOfNotNull(intent.data)
            else -> return null
        }
        if (uris.isEmpty()) {
            val text = intent.getStringExtra(Intent.EXTRA_TEXT) ?: return null
            return mapOf("kind" to "text", "text" to text)
        }

        val files = uris.mapNotNull { copy(context, it, intent.type) }
        if (files.isEmpty()) return mapOf("kind" to "error")
        val kind = when {
            files.all { it["mime"] == APK_MIME || (it["name"] as String).endsWith(".apk", true) } -> "apk"
            files.all { (it["mime"] as String?)?.startsWith("image/") == true } -> "images"
            else -> "unsupported"
        }
        if (kind == "unsupported") files.forEach { File(it["path"] as String).delete() }
        return mapOf(
            "kind" to kind,
            "files" to if (kind == "images") files.take(MAX_IMAGES) else files.take(1),
        )
    }

    /** Deletes incoming files older than 24 hours (PRD F-01 AC5). */
    fun purgeOld(context: Context) {
        val cutoff = System.currentTimeMillis() - MAX_AGE_MS
        incomingDir(context).listFiles()?.filter { it.lastModified() < cutoff }?.forEach { it.delete() }
    }

    private fun incomingDir(context: Context) = File(context.cacheDir, "incoming").apply { mkdirs() }

    private fun copy(context: Context, uri: Uri, fallbackMime: String?): Map<String, Any?>? = try {
        val resolver = context.contentResolver
        val name = displayName(context, uri)
        val target = File(incomingDir(context), "${System.nanoTime()}_$name")
        resolver.openInputStream(uri)!!.use { input -> target.outputStream().use { input.copyTo(it) } }
        mapOf(
            "path" to target.absolutePath,
            "name" to name,
            "mime" to (resolver.getType(uri) ?: fallbackMime),
        )
    } catch (_: Throwable) {
        null
    }

    private fun displayName(context: Context, uri: Uri): String {
        val raw = try {
            context.contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
                if (it.moveToFirst()) it.getString(0) else null
            }
        } catch (_: Throwable) {
            null
        } ?: uri.lastPathSegment ?: "berkas"
        // The name comes from another app: keep it from escaping the incoming dir.
        return raw.substringAfterLast('/').replace(Regex("[\\\\:*?\"<>|]"), "_").ifBlank { "berkas" }
    }

    private fun streamExtra(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_STREAM)
        }

    private fun streamListExtra(intent: Intent): List<Uri> =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM)
        } ?: emptyList()
}
