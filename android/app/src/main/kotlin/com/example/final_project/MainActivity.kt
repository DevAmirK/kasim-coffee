package com.example.final_project

import android.app.AlertDialog
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.Bundle
import android.widget.Toast
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import org.json.JSONObject
import java.io.File
import java.net.URL
import java.security.DigestInputStream
import java.security.MessageDigest
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    private val releases = "https://github.com/DevAmirK/kasim-coffee/releases/download"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null ||
            applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0) return

        thread {
            // An offline check must never block startup.
            runCatching {
                val api = "https://api.github.com/repos/DevAmirK/kasim-coffee/releases/latest"
                val release = JSONObject(stream(api).bufferedReader().use { it.readText() })
                val tag = release.getString("tag_name")
                val build = tag.removePrefix("android-").toInt()
                val installed = packageManager.getPackageInfo(packageName, 0).versionCode
                if (build <= installed) return@thread
                val assets = release.getJSONArray("assets")
                val apk = (0 until assets.length()).map { assets.getJSONObject(it) }
                    .first { it.getString("name") == "KasimCoffee.apk" }
                val digest = apk.getString("digest")
                runOnUiThread {
                    if (!isFinishing && !isDestroyed) {
                        AlertDialog.Builder(this)
                            .setTitle("Kasim Coffee")
                            .setMessage("Доступна новая версия приложения (сборка $build).")
                            .setNegativeButton("Позже", null)
                            .setPositiveButton("Обновить") { _, _ -> download(tag, digest) }
                            .show()
                    }
                }
            }
        }
    }

    private fun stream(url: String) = URL(url).openConnection().apply {
        connectTimeout = 15000
        readTimeout = 60000
        setRequestProperty("User-Agent", "KasimCoffee-Android")
    }.getInputStream()

    private fun download(tag: String, digest: String) {
        val progress = AlertDialog.Builder(this)
            .setMessage("Загрузка обновления…").setCancelable(false).show()
        thread {
            val result = runCatching {
                val dir = File(cacheDir, "updates").apply { mkdirs() }
                val file = File(dir, "KasimCoffee.apk")
                val hash = MessageDigest.getInstance("SHA-256")
                DigestInputStream(stream("$releases/$tag/KasimCoffee.apk"), hash).use { input ->
                    file.outputStream().use { input.copyTo(it) }
                }
                check("sha256:" + hash.digest().joinToString("") { "%02x".format(it) } == digest)
                val uri = FileProvider.getUriForFile(this, "$packageName.updates", file)
                Intent(Intent.ACTION_VIEW).apply {
                    setDataAndType(uri, "application/vnd.android.package-archive")
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
            }
            runOnUiThread {
                if (isFinishing || isDestroyed) return@runOnUiThread
                progress.dismiss()
                runCatching { startActivity(result.getOrThrow()) }.onFailure {
                    Toast.makeText(this, "Обновление не удалось. Перезапустите приложение для повтора.", Toast.LENGTH_LONG).show()
                }
            }
        }
    }
}
