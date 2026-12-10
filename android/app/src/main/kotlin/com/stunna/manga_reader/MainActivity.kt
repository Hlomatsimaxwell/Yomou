package com.stunna.manga_reader

import android.app.Activity
import android.app.DownloadManager
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.database.Cursor
import android.media.MediaScannerConnection
import android.net.ConnectivityManager
import android.net.NetworkCapabilities
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.StatFs
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import android.view.KeyEvent
import android.view.View
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    private val dirPickerRequestCode = 0xDA1
    private var dirPickerResult: MethodChannel.Result? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Let the reader draw into notch / punch-hole corners as well as under
        // the system bars. Without this some OEMs keep the window frame inset
        // from the top even when Flutter reports edge-to-edge insets.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            window.attributes = window.attributes.apply {
                layoutInDisplayCutoutMode =
                    WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_SHORT_EDGES
            }
        }
    }

    /** Set by the reader while a chapter is open; see [dispatchKeyEvent]. */
    private lateinit var volumeChannel: MethodChannel
    private var volumeKeysEnabled = false

    /** Request code for the storage permission a pre-Q gallery save needs. */
    private val galleryPermissionCode = 0x6A11

    /** A save waiting on that permission; invoked with whether it was granted. */
    private var pendingSave: ((Boolean) -> Unit)? = null

    /** Lets Dart receive yomou:// links; see [onNewIntent]. */
    private var linksChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/battery"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openBatterySettings" -> {
                    try {
                        startActivity(
                            Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("battery", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/secure"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setScreenshotBlocked" -> {
                    val block = call.arguments as? Boolean ?: false
                    runOnUiThread {
                        if (block) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                    }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/systemUi"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "setReaderImmersive" -> {
                    val immersive = call.argument<Boolean>("immersive") ?: false
                    runOnUiThread { setReaderImmersive(immersive) }
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/saf"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "openDirectoryPicker" -> {
                    dirPickerResult = result
                    val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE)
                    intent.addFlags(
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or
                            Intent.FLAG_GRANT_WRITE_URI_PERMISSION or
                            Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION or
                            Intent.FLAG_GRANT_PREFIX_URI_PERMISSION
                    )
                    startActivityForResult(intent, dirPickerRequestCode)
                }
                "resolveTreeUri" -> {
                    val uriString = call.arguments as? String
                    if (uriString.isNullOrEmpty()) {
                        result.error("uri", "no uri given", null)
                        return@setMethodCallHandler
                    }
                    result.success(treeUriToPath(Uri.parse(uriString)))
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/storage"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getStats" -> {
                    val path = call.arguments as? String
                    if (path.isNullOrEmpty()) {
                        result.error("path", "no path given", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val stat = StatFs(path)
                        result.success(
                            mapOf(
                                "total" to stat.totalBytes,
                                "free" to stat.availableBytes
                            )
                        )
                    } catch (e: Exception) {
                        result.error("statfs", e.message, null)
                    }
                }
                // The real shared Downloads folder. `path_provider`'s
                // getDownloadsDirectory() falls back to the app-scoped external
                // dir on API 29+, which is neither shared nor visible to the
                // user, so settings would label a private folder "Public
                // downloads". Resolving it natively keeps the label honest.
                "getPublicDownloadsPath" -> {
                    result.success(
                        Environment.getExternalStoragePublicDirectory(
                            Environment.DIRECTORY_DOWNLOADS
                        )?.absolutePath
                    )
                }
                // Whether the active network is metered (mobile data), so the
                // "ask about cellular downloads" setting only interrupts the
                // user on mobile data and never on Wi-Fi.
                "isMetered" -> {
                    val cm = getSystemService(Context.CONNECTIVITY_SERVICE)
                        as? ConnectivityManager
                    result.success(
                        cm?.activeNetwork?.let {
                            cm.getNetworkCapabilities(it)
                                ?.hasCapability(
                                    NetworkCapabilities.NET_CAPABILITY_NOT_METERED
                                ) == false
                        } ?: false
                    )
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/display"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                // "Keep screen on": the reader arms this while a chapter is
                // open and disarms it on exit, so the display never sleeps
                // mid-page without leaving the flag set for the whole app.
                "setKeepScreenOn" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    runOnUiThread {
                        if (enabled) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        }
                    }
                    result.success(true)
                }
                // "Only on Wi-Fi" preloading. Reports unmetered, not Wi-Fi by
                // name: an unmetered connection is the thing that actually
                // matters, and Ethernet should behave like Wi-Fi.
                "isUnmetered" -> {
                    try {
                        val cm = getSystemService(Context.CONNECTIVITY_SERVICE)
                            as? ConnectivityManager
                        val net = cm?.activeNetwork
                        result.success(
                            net == null ||
                                cm.getNetworkCapabilities(net)
                                    ?.hasCapability(
                                        NetworkCapabilities.NET_CAPABILITY_NOT_METERED
                                    ) == true
                        )
                    } catch (e: Exception) {
                        result.error("connectivity", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/volume"
        ).also { volumeChannel = it }.setMethodCallHandler { call, result ->
            when (call.method) {
                // Armed by the reader only while a chapter is open and the
                // setting asks for it, so volume keys keep working normally
                // everywhere else in the app.
                "setEnabled" -> {
                    volumeKeysEnabled = call.argument<Boolean>("enabled") ?: false
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/gallery"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                // A cover was expanded and the reader asked to keep it. The
                // bytes arrive from Dart, which already fetched them through
                // the cache with the source's referer, so this only has to
                // land them in the system gallery.
                "saveImage" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val name = call.argument<String>("name") ?: "cover.jpg"
                    val mime = call.argument<String>("mime") ?: "image/jpeg"
                    if (bytes == null || bytes.isEmpty()) {
                        result.error("bytes", "no image data", null)
                        return@setMethodCallHandler
                    }
                    saveImageToGallery(bytes, name, mime, result)
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/links"
        ).also { linksChannel = it }.setMethodCallHandler { call, result ->
            when (call.method) {
                // A yomou:// link shared from the manga share sheet launched
                // the app: hand back the launch intent's data so Dart can open
                // the manga it names.
                "getInitialUri" -> result.success(intent?.data?.toString())
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/widget"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                // The widget owns its data: it reads the reading history from
                // the app database and downloads covers itself. The app only
                // needs to ask it to reload.
                "updateWidget" -> {
                    try {
                        val manager = android.appwidget.AppWidgetManager.getInstance(this)
                        val component = android.content.ComponentName(this, MangaDeckWidgetReceiver::class.java)
                        val ids = manager.getAppWidgetIds(component)
                        val intent = Intent(this, MangaDeckWidgetReceiver::class.java).apply {
                            action = android.appwidget.AppWidgetManager.ACTION_APPWIDGET_UPDATE
                            putExtra(android.appwidget.AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
                        }
                        sendBroadcast(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("widget", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/share"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                // A share row was tapped: hand the chosen link to the system
                // share sheet (ACTION_SEND) so the user can send it to
                // WhatsApp, email, or anywhere else in one tap.
                "shareText" -> {
                    val text = call.argument<String>("text")
                    if (text.isNullOrEmpty()) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val send = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        startActivity(Intent.createChooser(send, null))
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("share", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/app_update"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "download" -> {
                    try {
                        val url = call.argument<String>("url")
                        val fileName = call.argument<String>("fileName") ?: "yomou-update.apk"
                        val title = call.argument<String>("title") ?: "Yomou update"
                        val description = call.argument<String>("description") ?: "Downloading update"
                        if (url.isNullOrEmpty()) {
                            result.error("url", "missing url", null)
                            return@setMethodCallHandler
                        }
                        val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                        val request = DownloadManager.Request(Uri.parse(url))
                            .setTitle(title)
                            .setDescription(description)
                            .setMimeType("application/vnd.android.package-archive")
                            .setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                            .setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, fileName)
                        // Allow over metered; user explicitly asked to download.
                        request.setAllowedOverMetered(true)
                        request.setAllowedOverRoaming(true)
                        val id = dm.enqueue(request)
                        result.success(id)
                    } catch (e: Exception) {
                        result.error("download", e.message, null)
                    }
                }
                "query" -> {
                    try {
                        val id = (call.argument<Number>("id") ?: -1L).toLong()
                        if (id <= 0L) { result.success(null); return@setMethodCallHandler }
                        val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                        val cursor = dm.query(DownloadManager.Query().setFilterById(id))
                        cursor.use {
                            if (!it.moveToFirst()) {
                                result.success(mapOf("status" to "missing"))
                                return@setMethodCallHandler
                            }
                            result.success(downloadCursorToMap(it))
                        }
                    } catch (e: Exception) {
                        result.error("query", e.message, null)
                    }
                }
                "cancel" -> {
                    try {
                        val id = (call.argument<Number>("id") ?: -1L).toLong()
                        if (id > 0L) {
                            val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                            dm.remove(id)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("cancel", e.message, null)
                    }
                }
                "install" -> {
                    try {
                        val id = (call.argument<Number>("id") ?: -1L).toLong()
                        if (id <= 0L) { result.success(false); return@setMethodCallHandler }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && !packageManager.canRequestPackageInstalls()) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        val dm = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                        val cursor = dm.query(DownloadManager.Query().setFilterById(id))
                        var localUri: String? = null
                        var status: Int = -1
                        cursor.use {
                            if (it.moveToFirst()) {
                                status = it.getInt(it.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
                                localUri = it.getString(it.getColumnIndexOrThrow(DownloadManager.COLUMN_LOCAL_URI))
                            }
                        }
                        if (status != DownloadManager.STATUS_SUCCESSFUL) { result.success(false); return@setMethodCallHandler }
                        val dmUri = dm.getUriForDownloadedFile(id)?.toString()
                        val file = resolveDownloadedApk(localUri) ?: resolveDownloadedApk(dmUri)
                        if (file == null || !file.exists()) { result.success(false); return@setMethodCallHandler }
                        val apkUri = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                            FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
                        } else {
                            Uri.fromFile(file)
                        }
                        val intent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(apkUri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("install", e.message, null)
                    }
                }
                "canInstallPackages" -> {
                    val ok = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) packageManager.canRequestPackageInstalls() else true
                    result.success(ok)
                }
                "openInstallSettings" -> {
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            val intent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
                            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(intent)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("openInstallSettings", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.hlomatsi.yomou/app_icon"
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                // Toggle the launcher icon between gold (default, MAIN
                // activity) and the blue / white / B&W aliases. Some launchers
                // cache the old icon for a while after the toggle, so the UI
                // may take a few seconds or a launcher restart to catch up --
                // that is an OS limitation, not a bug here.
                "setAlias" -> {
                    val alias = call.argument<String>("alias") ?: "gold"
                    val wanted = when (alias) {
                        "blue" -> "com.stunna.manga_reader.AliasBlue"
                        "white" -> "com.stunna.manga_reader.AliasWhite"
                        "bw" -> "com.stunna.manga_reader.AliasBW"
                        "white_blue" -> "com.stunna.manga_reader.AliasWhiteBlue"
                        "aurora" -> "com.stunna.manga_reader.AliasAurora"
                        "cyan" -> "com.stunna.manga_reader.AliasCyan"
                        "deep_orange" -> "com.stunna.manga_reader.AliasDeepOrange"
                        "deep_red" -> "com.stunna.manga_reader.AliasDeepRed"
                        "dreamy" -> "com.stunna.manga_reader.AliasDreamy"
                        "lime" -> "com.stunna.manga_reader.AliasLime"
                        "mint" -> "com.stunna.manga_reader.AliasMint"
                        "purple_glass" -> "com.stunna.manga_reader.AliasPurpleGlass"
                        "sunset" -> "com.stunna.manga_reader.AliasSunset"
                        "violet" -> "com.stunna.manga_reader.AliasViolet"
                        "yellow" -> "com.stunna.manga_reader.AliasYellow"
                        else -> "com.stunna.manga_reader.MainActivity"
                    }
                    try {
                        val pm = packageManager
                        // Every component that can own the launcher entry,
                        // including the retired AliasLight, so exactly one is
                        // enabled afterwards.
                        val components = listOf(
                            "com.stunna.manga_reader.MainActivity",
                            "com.stunna.manga_reader.AliasBlue",
                            "com.stunna.manga_reader.AliasWhite",
                            "com.stunna.manga_reader.AliasBW",
                            "com.stunna.manga_reader.AliasWhiteBlue",
                            "com.stunna.manga_reader.AliasAurora",
                            "com.stunna.manga_reader.AliasCyan",
                            "com.stunna.manga_reader.AliasDeepOrange",
                            "com.stunna.manga_reader.AliasDeepRed",
                            "com.stunna.manga_reader.AliasDreamy",
                            "com.stunna.manga_reader.AliasLime",
                            "com.stunna.manga_reader.AliasMint",
                            "com.stunna.manga_reader.AliasPurpleGlass",
                            "com.stunna.manga_reader.AliasSunset",
                            "com.stunna.manga_reader.AliasViolet",
                            "com.stunna.manga_reader.AliasYellow",
                            "com.stunna.manga_reader.AliasLight"
                        )
                        for (name in components) {
                            pm.setComponentEnabledSetting(
                                ComponentName(packageName, name),
                                if (name == wanted)
                                    PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                                else
                                    PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                                PackageManager.DONT_KILL_APP
                            )
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("app_icon", e.message, null)
                    }
                }
                "getAlias" -> {
                    try {
                        val pm = packageManager
                        fun isEnabled(name: String) =
                            pm.getComponentEnabledSetting(
                                ComponentName(packageName, name)
                            ) == PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                        val value = when {
                            isEnabled("com.stunna.manga_reader.AliasBlue") -> "blue"
                            isEnabled("com.stunna.manga_reader.AliasWhite") -> "white"
                            isEnabled("com.stunna.manga_reader.AliasBW") -> "bw"
                            isEnabled("com.stunna.manga_reader.AliasWhiteBlue") -> "white_blue"
                            isEnabled("com.stunna.manga_reader.AliasAurora") -> "aurora"
                            isEnabled("com.stunna.manga_reader.AliasCyan") -> "cyan"
                            isEnabled("com.stunna.manga_reader.AliasDeepOrange") -> "deep_orange"
                            isEnabled("com.stunna.manga_reader.AliasDeepRed") -> "deep_red"
                            isEnabled("com.stunna.manga_reader.AliasDreamy") -> "dreamy"
                            isEnabled("com.stunna.manga_reader.AliasLime") -> "lime"
                            isEnabled("com.stunna.manga_reader.AliasMint") -> "mint"
                            isEnabled("com.stunna.manga_reader.AliasPurpleGlass") -> "purple_glass"
                            isEnabled("com.stunna.manga_reader.AliasSunset") -> "sunset"
                            isEnabled("com.stunna.manga_reader.AliasViolet") -> "violet"
                            isEnabled("com.stunna.manga_reader.AliasYellow") -> "yellow"
                            // Legacy dark/light picker: treat the old light
                            // alias as the white variant it now renders.
                            isEnabled("com.stunna.manga_reader.AliasLight") -> "white"
                            else -> "gold"
                        }
                        result.success(value)
                    } catch (e: Exception) {
                        result.error("app_icon", e.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Hides or restores the platform system bars for the reader's immersive
     * mode. Flutter's `SystemUiMode.immersiveSticky` is a no-op from target SDK
     * 36, where edge-to-edge is enforced, so the strip where the status bar sat
     * was left painted black. Hiding the bars here and re-applying insets lets
     * the page reclaim that space. Mirrors Yomou-Lite's SystemUiController.
     */
    @Suppress("DEPRECATION")
    private fun setReaderImmersive(immersive: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val controller = window.decorView.windowInsetsController
            if (controller != null) {
                if (immersive) {
                    controller.systemBarsBehavior =
                        WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
                    controller.hide(WindowInsets.Type.systemBars())
                } else {
                    controller.systemBarsBehavior = WindowInsetsController.BEHAVIOR_DEFAULT
                    controller.show(WindowInsets.Type.systemBars())
                }
            }
        } else {
            val flags = window.decorView.systemUiVisibility
            window.decorView.systemUiVisibility = if (immersive) {
                flags or
                    View.SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN or
                    View.SYSTEM_UI_FLAG_LAYOUT_HIDE_NAVIGATION or
                    View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                    View.SYSTEM_UI_FLAG_FULLSCREEN or
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
            } else {
                flags and
                    View.SYSTEM_UI_FLAG_HIDE_NAVIGATION.inv() and
                    View.SYSTEM_UI_FLAG_FULLSCREEN.inv() and
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY.inv()
            }
        }
        window.decorView.requestApplyInsets()
    }

    /**
     * Lands [bytes] in the shared gallery. Android 10 and up go through
     * MediaStore, which needs no permission; older releases (this app still
     * targets 9) write to the public Pictures folder and ask for
     * WRITE_EXTERNAL_STORAGE first, resuming here once the reader answers.
     */
    private fun saveImageToGallery(
        bytes: ByteArray,
        name: String,
        mime: String,
        result: MethodChannel.Result
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q &&
            checkSelfPermission(android.Manifest.permission.WRITE_EXTERNAL_STORAGE) !=
                PackageManager.PERMISSION_GRANTED
        ) {
            pendingSave = { granted ->
                if (granted) {
                    performSave(bytes, name, mime, result)
                } else {
                    result.error("permission", "storage permission denied", null)
                }
            }
            requestPermissions(
                arrayOf(android.Manifest.permission.WRITE_EXTERNAL_STORAGE),
                galleryPermissionCode
            )
            return
        }
        performSave(bytes, name, mime, result)
    }

    private fun performSave(
        bytes: ByteArray,
        name: String,
        mime: String,
        result: MethodChannel.Result
    ) {
        try {
            result.success(writeImage(bytes, name, mime)?.toString())
        } catch (e: Exception) {
            result.error("save", e.message, null)
        }
    }

    private fun writeImage(bytes: ByteArray, name: String, mime: String): Uri? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, name)
                put(MediaStore.Images.Media.MIME_TYPE, mime)
                put(
                    MediaStore.Images.Media.RELATIVE_PATH,
                    Environment.DIRECTORY_PICTURES + "/Yomou"
                )
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val uri = contentResolver.insert(
                MediaStore.Images.Media.EXTERNAL_CONTENT_URI,
                values
            ) ?: return null
            contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
            values.clear()
            values.put(MediaStore.Images.Media.IS_PENDING, 0)
            contentResolver.update(uri, values, null, null)
            return uri
        }
        val dir = File(
            Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_PICTURES
            ),
            "Yomou"
        )
        if (!dir.exists()) dir.mkdirs()
        val file = uniqueFile(dir, name)
        file.writeBytes(bytes)
        MediaScannerConnection.scanFile(
            this,
            arrayOf(file.absolutePath),
            arrayOf(mime),
            null
        )
        return Uri.fromFile(file)
    }

    /** `<name>.jpg`, then `<name> (1).jpg`, ... so a repeat never clobbers. */
    private fun uniqueFile(dir: File, name: String): File {
        var file = File(dir, name)
        if (!file.exists()) return file
        val dot = name.lastIndexOf('.')
        val base = if (dot > 0) name.substring(0, dot) else name
        val ext = if (dot > 0) name.substring(dot) else ""
        var i = 1
        while (file.exists()) {
            file = File(dir, "$base ($i)$ext")
            i++
        }
        return file
    }

    @Deprecated("Deprecated in Java")
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != galleryPermissionCode) return
        val pending = pendingSave
        pendingSave = null
        pending?.invoke(
            grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
        )
    }

    /**
     * Routes volume presses to the reader instead of the system volume panel.
     * Returns true to swallow the event once the reader is handling it; when
     * the reader is closed or the setting is off the key travels on untouched.
     */
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        if (volumeKeysEnabled && event.action == KeyEvent.ACTION_DOWN) {
            when (event.keyCode) {
                KeyEvent.KEYCODE_VOLUME_UP -> {
                    volumeChannel.invokeMethod("volumeKey", mapOf("up" to true))
                    return true
                }
                KeyEvent.KEYCODE_VOLUME_DOWN -> {
                    volumeChannel.invokeMethod("volumeKey", mapOf("up" to false))
                    return true
                }
            }
        }
        return super.dispatchKeyEvent(event)
    }

    /**
     * A yomou:// link tapped while the app is already open lands here: the
     * activity is singleTop, so a second launch becomes a new intent instead
     * of a fresh activity. Forward it to Dart, which is already listening.
     */
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        linksChannel?.let { channel ->
            try {
                channel.invokeMethod("onNewIntent", intent.data?.toString())
            } catch (_: Exception) {
                // Dart wasn't registered yet (shouldn't happen with singleTop);
                // the cold-start launch-intent path covers that case.
            }
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != dirPickerRequestCode) return
        val pending = dirPickerResult ?: return
        dirPickerResult = null
        val uri = if (resultCode == Activity.RESULT_OK) data?.data else null
        if (uri != null) {
            try {
                contentResolver.takePersistableUriPermission(
                    uri,
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_GRANT_WRITE_URI_PERMISSION
                )
            } catch (_: Exception) {
                // Grant may only cover this session; the picked URI is still useful.
            }
            pending.success(uri.toString())
        } else {
            pending.success(null)
        }
    }

    /**
     * Turns a `content://…/tree/<docId>` URI picked through
     * ACTION_OPEN_DOCUMENT_TREE into a real file-system path (for example
     * `/storage/emulated/0/Download`) so settings can show a readable location
     * instead of the raw URI. Returns null when the volume can't be matched,
     * e.g. an unmounted SD card.
     */
    private fun treeUriToPath(uri: Uri): String? {
        val docId = try {
            DocumentsContract.getTreeDocumentId(uri)
        } catch (_: Exception) {
            return null
        }
        // Some providers (Downloads, MediaStore) encode an absolute path in
        // the document id itself, e.g. "raw:/storage/emulated/0/Download/saves".
        if (docId.startsWith("/")) return docId
        if (docId.startsWith("raw:/", ignoreCase = true)) return docId.substring(4)
        val volumeId = docId.substringBefore(":").removePrefix("uuid:")
        val relative = docId.substringAfter(":", "")
        val base = if (volumeId.equals("primary", ignoreCase = true)) {
            Environment.getExternalStorageDirectory()?.absolutePath
        } else {
            volumeRoots().firstOrNull {
                it.substringAfterLast("/").equals(volumeId, ignoreCase = true)
            }
        } ?: return null
        return if (relative.isEmpty()) base else "$base/$relative"
    }

    /** Mount points of every mounted external volume (e.g. `/storage/1AEF-2A03`). */
    private fun volumeRoots(): List<String> {
        val roots = ArrayList<String>()
        for (dir in getExternalFilesDirs(null)) {
            if (dir == null) continue
            try {
                // .../Android/data/<pkg>/files -> up to the volume root.
                val root = File(dir, "../../..").canonicalFile.absolutePath
                roots.add(root)
            } catch (_: Exception) {
                // Ignore volumes we can't resolve.
            }
        }
        return roots.distinct()
    }

    private fun downloadCursorToMap(cursor: Cursor): Map<String, Any?> {
        val statusInt = cursor.getInt(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_STATUS))
        val status = when (statusInt) {
            DownloadManager.STATUS_SUCCESSFUL -> "successful"
            DownloadManager.STATUS_RUNNING -> "running"
            DownloadManager.STATUS_PENDING -> "pending"
            DownloadManager.STATUS_PAUSED -> "paused"
            DownloadManager.STATUS_FAILED -> "failed"
            else -> "unknown"
        }
        val bytes = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_BYTES_DOWNLOADED_SO_FAR))
        val total = cursor.getLong(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_TOTAL_SIZE_BYTES))
        val localUri = cursor.getString(cursor.getColumnIndexOrThrow(DownloadManager.COLUMN_LOCAL_URI))
        val reasonIdx = cursor.getColumnIndex(DownloadManager.COLUMN_REASON)
        val reason = if (reasonIdx >= 0) cursor.getInt(reasonIdx) else -1
        return mapOf(
            "status" to status,
            "bytesDownloaded" to bytes,
            "bytesTotal" to total,
            "localUri" to localUri,
            "reason" to reason.toString(),
        )
    }

    private fun resolveDownloadedApk(localUri: String?): File? {
        if (localUri.isNullOrEmpty()) return null
        try {
            val uri = Uri.parse(localUri)
            if (uri.scheme == "file") {
                val f = File(uri.path ?: "")
                if (f.exists()) return f
            }
            if (uri.scheme == "content") {
                val out = File(cacheDir, "yomou-update.apk")
                contentResolver.openInputStream(uri)?.use { input ->
                    out.outputStream().use { output -> input.copyTo(output) }
                }
                if (out.exists()) return out
            }
        } catch (_: Exception) {}
        return null
    }
}