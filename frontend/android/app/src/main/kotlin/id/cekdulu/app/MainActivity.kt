package id.cekdulu.app

import android.content.Intent
import android.os.Handler
import android.os.Looper
import id.cekdulu.app.apk.ApkInspector
import id.cekdulu.app.intake.SharedIntake
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val io = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var intake: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, "cekdulu/apk").setMethodCallHandler { call, result ->
            if (call.method != "inspect") return@setMethodCallHandler result.notImplemented()
            val path = call.argument<String>("path")
                ?: return@setMethodCallHandler result.error("ARG", "path missing", null)
            val name = call.argument<String>("originalName") ?: File(path).name
            io.execute {
                val report = ApkInspector.inspect(applicationContext, path, name)
                main.post { result.success(report) }
            }
        }

        intake = MethodChannel(messenger, "cekdulu/intake").apply {
            setMethodCallHandler { call, result ->
                if (call.method != "initial") return@setMethodCallHandler result.notImplemented()
                // Cold start: hand over the launch intent once, then forget it.
                val launch = intent
                setIntent(Intent(Intent.ACTION_MAIN))
                io.execute {
                    SharedIntake.purgeOld(applicationContext)
                    val payload = SharedIntake.read(applicationContext, launch)
                    main.post { result.success(payload) }
                }
            }
        }
    }

    // Warm start: a new share while the app is open.
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        io.execute {
            val payload = SharedIntake.read(applicationContext, intent) ?: return@execute
            main.post { intake?.invokeMethod("shared", payload) }
        }
    }

    override fun onDestroy() {
        io.shutdown()
        super.onDestroy()
    }
}
