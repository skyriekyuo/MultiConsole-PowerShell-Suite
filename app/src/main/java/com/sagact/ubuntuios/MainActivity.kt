package com.sagact.ubuntuios

import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Bundle
import android.os.VibrationEffect
import android.os.Vibrator
import android.provider.AlarmClock
import android.provider.MediaStore
import android.provider.Settings
import android.webkit.JavascriptInterface
import android.webkit.WebChromeClient
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : Activity() {
    private lateinit var webView: WebView
    private var torchOn = false

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        webView = WebView(this)
        setContentView(webView)

        val settings: WebSettings = webView.settings
        settings.javaScriptEnabled = true
        settings.domStorageEnabled = true
        settings.allowFileAccess = true
        settings.allowContentAccess = true
        settings.mixedContentMode = WebSettings.MIXED_CONTENT_ALWAYS_ALLOW
        settings.mediaPlaybackRequiresUserGesture = false

        webView.webViewClient = WebViewClient()
        webView.webChromeClient = WebChromeClient()
        webView.addJavascriptInterface(AndroidBridge(this), "AndroidBridge")
        webView.loadUrl("file:///android_asset/saga_dual_core.html")
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        webView.evaluateJavascript("if(window.handleHardwareBack){window.handleHardwareBack();}", null)
    }

    inner class AndroidBridge(private val ctx: Context) {

        @JavascriptInterface
        fun haptic() {
            try {
                val v = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    v.vibrate(VibrationEffect.createOneShot(18, VibrationEffect.DEFAULT_AMPLITUDE))
                } else {
                    @Suppress("DEPRECATION")
                    v.vibrate(18)
                }
            } catch (_: Exception) {}
        }

        @JavascriptInterface
        fun getBatteryLevel(): Int {
            val bm = getSystemService(Context.BATTERY_SERVICE) as BatteryManager
            return bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        }

        @JavascriptInterface
        fun isCharging(): Boolean {
            val intent = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            val status = intent?.getIntExtra(BatteryManager.EXTRA_STATUS, -1) ?: -1
            return status == BatteryManager.BATTERY_STATUS_CHARGING || status == BatteryManager.BATTERY_STATUS_FULL
        }

        @JavascriptInterface
        fun launchSystemApp(appKey: String) {
            haptic()
            runOnUiThread {
                try {
                    val intent: Intent? = when (appKey.lowercase()) {
                        "phone" -> Intent(Intent.ACTION_DIAL)
                        "messages" -> Intent(Intent.ACTION_MAIN).apply { addCategory(Intent.CATEGORY_APP_MESSAGING) }
                        "safari" -> Intent(Intent.ACTION_VIEW, Uri.parse("https://google.com"))
                        "camera" -> Intent(MediaStore.INTENT_ACTION_STILL_IMAGE_CAMERA)
                        "photos" -> Intent(Intent.ACTION_VIEW).apply { type = "image/*" }
                        "settings" -> Intent(Settings.ACTION_SETTINGS)
                        "maps" -> Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q="))
                        "mail" -> Intent(Intent.ACTION_MAIN).apply { addCategory(Intent.CATEGORY_APP_EMAIL) }
                        "music" -> Intent(Intent.ACTION_MAIN).apply { addCategory(Intent.CATEGORY_APP_MUSIC) }
                        "clock" -> Intent(AlarmClock.ACTION_SHOW_ALARMS)
                        "calculator" -> findFirstInstalled(listOf(
                            "com.google.android.calculator",
                            "com.sec.android.app.popupcalculator",
                            "com.android.calculator2"
                        )) ?: Intent(Intent.ACTION_MAIN).apply { addCategory(Intent.CATEGORY_APP_CALCULATOR) }
                        "notes" -> findFirstInstalled(listOf(
                            "com.google.android.keep",
                            "com.samsung.android.app.notes",
                            "com.miui.notes",
                            "com.oneplus.note"
                        )) ?: Intent(Intent.ACTION_VIEW, Uri.parse("https://google.com"))
                        "appstore" -> Intent(Intent.ACTION_VIEW, Uri.parse("market://search?q=apps"))
                        "terminal" -> findFirstInstalled(listOf("com.termux"))
                            ?: Intent(Intent.ACTION_VIEW, Uri.parse("https://f-droid.org"))
                        else -> packageManager.getLaunchIntentForPackage(appKey)
                    }

                    if (intent != null) {
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        ctx.startActivity(intent)
                    } else {
                        Toast.makeText(ctx, "No handler found for $appKey", Toast.LENGTH_SHORT).show()
                    }
                } catch (e: Exception) {
                    Toast.makeText(ctx, "Launch error ($appKey): ${e.message}", Toast.LENGTH_SHORT).show()
                }
            }
        }

        private fun findFirstInstalled(packages: List<String>): Intent? {
            for (pkg in packages) {
                val launch = packageManager.getLaunchIntentForPackage(pkg)
                if (launch != null) return launch
            }
            return null
        }

        @JavascriptInterface
        fun getInstalledApps(): String {
            val pm = packageManager
            val mainIntent = Intent(Intent.ACTION_MAIN, null).apply { addCategory(Intent.CATEGORY_LAUNCHER) }
            val apps = pm.queryIntentActivities(mainIntent, PackageManager.MATCH_ALL)
            val arr = JSONArray()
            for (info in apps) {
                val pkg = info.activityInfo.packageName
                if (pkg == packageName) continue
                val obj = JSONObject()
                obj.put("label", info.loadLabel(pm).toString())
                obj.put("package", pkg)
                arr.put(obj)
            }
            return arr.toString()
        }

        @JavascriptInterface
        fun toggleFlashlight(): Boolean {
            haptic()
            return try {
                val camManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
                val camId = camManager.cameraIdList[0]
                torchOn = !torchOn
                camManager.setTorchMode(camId, torchOn)
                torchOn
            } catch (e: Exception) {
                runOnUiThread {
                    Toast.makeText(ctx, "Grant Camera permission in Android Settings for Flashlight", Toast.LENGTH_LONG).show()
                }
                false
            }
        }

        @JavascriptInterface
        fun setVolume(percent: Int) {
            val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            val max = audio.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
            val target = ((percent.coerceIn(0, 100) / 100.0) * max).toInt()
            audio.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
        }

        @JavascriptInterface
        fun setBrightness(percent: Int) {
            runOnUiThread {
                val lp = window.attributes
                lp.screenBrightness = (percent.coerceIn(5, 100) / 100.0f)
                window.attributes = lp
            }
        }

        @JavascriptInterface
        fun openConnectivityPanel(panel: String) {
            haptic()
            runOnUiThread {
                val action = when (panel.lowercase()) {
                    "wifi" -> Settings.ACTION_WIFI_SETTINGS
                    "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
                    "airplane" -> Settings.ACTION_AIRPLANE_MODE_SETTINGS
                    "home" -> Settings.ACTION_HOME_SETTINGS
                    else -> Settings.ACTION_SETTINGS
                }
                startActivity(Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
        }
    }
}
