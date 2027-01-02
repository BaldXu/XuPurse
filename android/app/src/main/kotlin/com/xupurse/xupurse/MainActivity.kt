package com.xupurse.xupurse

import android.Manifest
import android.app.Activity
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.DocumentsContract
import android.provider.MediaStore
import android.provider.Settings
import androidx.core.content.FileProvider
import com.xupurse.xupurse.auto.AutoCaptureBridge
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * 定时备份落盘通道。
 *
 * 备份必须写在应用沙箱之外：应用私有目录（app_flutter）会随卸载一起被删，
 * 放在那里等于没有备份。两种落点：
 *  - 默认：MediaStore 写公共 `Download/XuPurse/`（Android 10+ 免运行时权限）。
 *  - 自选目录：用户通过 SAF（ACTION_OPEN_DOCUMENT_TREE）授权任意文件夹，
 *    拿到可持久化的树 URI 后按 DocumentsContract 读写；分区存储下这是
 *    唯一能写任意路径（含 SD 卡、中文目录名）的合规方式。
 */
class MainActivity : FlutterActivity() {
    private val channelName = "xupurse/public_backup"
    private val updateChannelName = "xupurse/update"
    private val hapticChannelName = "xupurse/haptics"
    private val folder = "XuPurse"
    private val v3Folder = "XuPurseBackup"
    private val pickTreeRequest = 0x5150
    private var pendingPick: MethodChannel.Result? = null
    private val storagePermRequest = 0x5151

    /** Android 9 及以下：等权限结果后重试的那次写入。 */
    private var pendingSave: Triple<String, String, MethodChannel.Result>? = null

    /** Android 9 及以下：V3 备份文件夹操作的权限等待回调。 */
    private var pendingV3Action: (() -> Any?)? = null
    private var pendingV3Result: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        // —— 默认位置：公共 Download/XuPurse/ ——
                        "save" -> saveWithPermissionCheck(
                            call.argument<String>("name") ?: "",
                            call.argument<String>("content") ?: "",
                            result,
                        )
                        "read" -> result.success(read(call.argument<String>("name") ?: ""))
                        "list" -> result.success(list())
                        "delete" -> result.success(delete(call.argument<String>("name") ?: ""))
                        "location" -> result.success("Download/$folder/")
                        // —— 自选目录：SAF 树 URI ——
                        "pickTree" -> pickTree(result)
                        "saveTo" -> result.success(
                            saveTo(
                                treeArg(call),
                                call.argument<String>("name") ?: "",
                                call.argument<String>("content") ?: "",
                            ),
                        )
                        "readFrom" -> result.success(readFrom(treeArg(call), call.argument<String>("name") ?: ""))
                        "listIn" -> result.success(listIn(treeArg(call)))
                        "deleteIn" -> result.success(deleteIn(treeArg(call), call.argument<String>("name") ?: ""))
                        "treeLabel" -> result.success(treeLabel(treeArg(call)))
                        // —— V3 备份文件夹：相对路径 + 二进制内容 ——
                        "v3Write" -> {
                            val tree = call.argument<String>("tree")
                            val base = call.argument<String>("base") ?: v3Folder
                            val path = call.argument<String>("path") ?: ""
                            val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                            runV3(result, tree) {
                                if (tree.isNullOrEmpty()) {
                                    writePublicV3(base, path, bytes)
                                } else {
                                    writeTreeV3(Uri.parse(tree), base, path, bytes)
                                }
                            }
                        }
                        "v3Read" -> {
                            val tree = call.argument<String>("tree")
                            val base = call.argument<String>("base") ?: v3Folder
                            val path = call.argument<String>("path") ?: ""
                            runV3(result, tree) {
                                if (tree.isNullOrEmpty()) {
                                    readPublicV3(base, path)
                                } else {
                                    readTreeV3(Uri.parse(tree), base, path)
                                }
                            }
                        }
                        "v3Delete" -> {
                            val tree = call.argument<String>("tree")
                            val base = call.argument<String>("base") ?: v3Folder
                            val path = call.argument<String>("path") ?: ""
                            runV3(result, tree) {
                                if (tree.isNullOrEmpty()) {
                                    deletePublicV3(base, path)
                                } else {
                                    deleteTreeV3(Uri.parse(tree), base, path)
                                }
                            }
                        }
                        "v3List" -> {
                            val tree = call.argument<String>("tree")
                            val base = call.argument<String>("base") ?: v3Folder
                            runV3(result, tree) {
                                if (tree.isNullOrEmpty()) {
                                    listPublicV3(base)
                                } else {
                                    listTreeV3(Uri.parse(tree), base)
                                }
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (t: Throwable) {
                    result.error("public_backup_failed", t.message ?: t.toString(), null)
                }
            }

        // 检查更新：应用内安装（下载在 Dart 侧完成，这里只负责拉起安装器）。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, updateChannelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "install" -> installApk(call.argument<String>("path") ?: "", result)
                        "openUrl" -> openUrl(call.argument<String>("url") ?: "", result)
                        "openInstallSettings" -> {
                            openUnknownSourcesSettings()
                            result.success(true)
                        }
                        "canInstall" -> result.success(canInstall())
                        else -> result.notImplemented()
                    }
                } catch (t: Throwable) {
                    result.error("update_failed", t.message ?: t.toString(), null)
                }
            }

        // 记账键盘按键震动：按振幅（1..255）+ 时长做一次短震。
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, hapticChannelName)
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "vibrate" -> {
                            vibrateKeypress(
                                call.argument<Int>("amplitude") ?: 128,
                                call.argument<Int>("durationMs") ?: 12,
                            )
                            result.success(true)
                        }
                        else -> result.notImplemented()
                    }
                } catch (t: Throwable) {
                    result.error("haptic_failed", t.message ?: t.toString(), null)
                }
            }

        // 自动记账：状态查询 / 配置下发 / 采集队列搬运（业务解析全在 Dart 侧）。
        AutoCaptureBridge(this, flutterEngine.dartExecutor.binaryMessenger).install()
    }

    /** 按振幅（1..255）做一次短震；无振幅控制的设备会按最大力度震。 */
    @Suppress("DEPRECATION")
    private fun vibrateKeypress(amplitude: Int, durationMs: Int) {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            (getSystemService(VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
        } else {
            getSystemService(VIBRATOR_SERVICE) as Vibrator
        }
        if (!vibrator.hasVibrator()) {
            throw IllegalStateException("设备没有振动马达")
        }
        val ms = durationMs.coerceIn(1, 100).toLong()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            vibrator.vibrate(
                VibrationEffect.createOneShot(ms, amplitude.coerceIn(1, 255)),
            )
        } else {
            vibrator.vibrate(ms)
        }
    }

    private fun treeArg(call: MethodCall): Uri =
        Uri.parse(call.argument<String>("tree") ?: throw IllegalArgumentException("tree uri missing"))

    // —— SAF 目录选择 ——

    private fun pickTree(result: MethodChannel.Result) {
        if (pendingPick != null) {
            result.error("pick_in_progress", "已有目录选择窗口在等待", null)
            return
        }
        pendingPick = result
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT_TREE).apply {
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            addFlags(Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION)
            // 让选择器直接暴露内部存储根，方便选 /storage/emulated/0/... 下的目录
            putExtra("android.content.extra.SHOW_ADVANCED", true)
        }
        try {
            startActivityForResult(intent, pickTreeRequest)
        } catch (t: Throwable) {
            pendingPick = null
            result.error("pick_failed", t.message ?: "无法打开目录选择器", null)
        }
    }

    @Deprecated("FlutterActivity 仍走 onActivityResult")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == pickTreeRequest) {
            val result = pendingPick
            pendingPick = null
            val uri = data?.data
            if (resultCode == Activity.RESULT_OK && uri != null) {
                try {
                    contentResolver.takePersistableUriPermission(
                        uri,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                    )
                } catch (_: SecurityException) {
                    // 某些第三方文件管理器不给持久化权限：本次仍可用，重启后需重选
                }
                result?.success(uri.toString())
            } else {
                result?.success(null) // 用户取消
            }
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    /** 树 URI 的可读标签，如 `primary:1111/记账/xupurse`（Dart 侧再美化）。 */
    private fun treeLabel(tree: Uri): String = try {
        DocumentsContract.getTreeDocumentId(tree)
    } catch (_: Throwable) {
        tree.toString()
    }

    private fun childrenUri(tree: Uri): Uri = DocumentsContract.buildChildDocumentsUriUsingTree(
        tree,
        DocumentsContract.getTreeDocumentId(tree),
    )

    /** 在树里按文件名找 document uri；找不到返回 null。 */
    private fun findDoc(tree: Uri, name: String): Uri? {
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
        )
        contentResolver.query(childrenUri(tree), projection, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                if (cursor.getString(1) == name) {
                    return DocumentsContract.buildDocumentUriUsingTree(tree, cursor.getString(0))
                }
            }
        }
        return null
    }

    private fun saveTo(tree: Uri, name: String, content: String): String {
        if (name.isEmpty()) throw IllegalArgumentException("name is empty")
        val target = findDoc(tree, name) ?: run {
            val parent = DocumentsContract.buildDocumentUriUsingTree(
                tree,
                DocumentsContract.getTreeDocumentId(tree),
            )
            DocumentsContract.createDocument(contentResolver, parent, "application/json", name)
                ?: throw IllegalStateException("createDocument failed")
        }
        contentResolver.openOutputStream(target, "wt")?.use { out ->
            out.write(content.toByteArray(Charsets.UTF_8))
            out.flush()
        } ?: throw IllegalStateException("openOutputStream failed")
        return name
    }

    private fun readFrom(tree: Uri, name: String): String? {
        val doc = findDoc(tree, name) ?: return null
        contentResolver.openInputStream(doc)?.use { input ->
            return input.readBytes().toString(Charsets.UTF_8)
        }
        return null
    }

    private fun listIn(tree: Uri): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        val projection = arrayOf(
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        contentResolver.query(childrenUri(tree), projection, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                out.add(
                    mapOf(
                        "name" to (cursor.getString(0) ?: ""),
                        "size" to if (cursor.isNull(1)) 0L else cursor.getLong(1),
                        "modified" to if (cursor.isNull(2)) 0L else cursor.getLong(2),
                    ),
                )
            }
        }
        return out
    }

    private fun deleteIn(tree: Uri, name: String): Boolean {
        val doc = findDoc(tree, name) ?: return false
        return try {
            DocumentsContract.deleteDocument(contentResolver, doc)
        } catch (_: Throwable) {
            false
        }
    }

    // —— V3 备份文件夹（相对路径 + 二进制） ——

    private fun runV3(result: MethodChannel.Result, tree: String?, block: () -> Any?) {
        if (!tree.isNullOrEmpty() || !needsLegacyPermission()) {
            try {
                result.success(block())
            } catch (t: Throwable) {
                result.error("public_backup_failed", t.message ?: t.toString(), null)
            }
            return
        }
        if (pendingV3Action != null) {
            result.error("save_in_progress", "正在等待存储权限授权", null)
            return
        }
        pendingV3Action = block
        pendingV3Result = result
        try {
            requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), storagePermRequest)
        } catch (t: Throwable) {
            pendingV3Action = null
            pendingV3Result = null
            result.error("permission_failed", t.message ?: "无法申请存储权限", null)
        }
    }

    private fun pathSegments(vararg paths: String): List<String> {
        val out = ArrayList<String>()
        for (raw in paths) {
            val trimmed = raw.trim('/')
            if (trimmed.isEmpty()) continue
            for (seg in trimmed.split('/')) {
                if (seg.isEmpty()) continue
                if (seg == "." || seg == "..") throw IllegalArgumentException("bad path")
                out.add(seg)
            }
        }
        return out
    }

    private fun splitPath(path: String): Pair<String, String> {
        if (path.isEmpty() || path.contains("..")) throw IllegalArgumentException("bad path")
        val i = path.lastIndexOf('/')
        if (i < 0) return Pair("", path)
        return Pair(path.substring(0, i), path.substring(i + 1))
    }

    private fun treeRootUri(tree: Uri): Uri =
        DocumentsContract.buildDocumentUriUsingTree(tree, DocumentsContract.getTreeDocumentId(tree))

    private fun treeChildrenUri(tree: Uri, parent: Uri): Uri =
        DocumentsContract.buildChildDocumentsUriUsingTree(tree, DocumentsContract.getDocumentId(parent))

    private fun findTreeChild(tree: Uri, parent: Uri, name: String): Uri? {
        val proj = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
        )
        contentResolver.query(treeChildrenUri(tree, parent), proj, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                if (cursor.getString(1) == name) {
                    return DocumentsContract.buildDocumentUriUsingTree(tree, cursor.getString(0))
                }
            }
        }
        return null
    }

    private fun resolveTreeDir(
        tree: Uri,
        segments: List<String>,
        create: Boolean,
    ): Uri? {
        var cur: Uri = treeRootUri(tree)
        for (seg in segments) {
            val next = findTreeChild(tree, cur, seg) ?: run {
                if (!create) return null
                DocumentsContract.createDocument(
                    contentResolver,
                    cur,
                    DocumentsContract.Document.MIME_TYPE_DIR,
                    seg,
                ) ?: throw IllegalStateException("createDirectory failed: $seg")
            }
            cur = next
        }
        return cur
    }

    private fun resolveTreeFile(tree: Uri, base: String, path: String, create: Boolean): Uri? {
        val (sub, name) = splitPath(path)
        if (name.isEmpty()) throw IllegalArgumentException("name is empty")
        val dirSegs = pathSegments(base, sub)
        val dir = resolveTreeDir(tree, dirSegs, create) ?: return null
        val existing = findTreeChild(tree, dir, name)
        if (existing != null) return existing
        if (!create) return null
        return DocumentsContract.createDocument(contentResolver, dir, "application/octet-stream", name)
            ?: throw IllegalStateException("createFile failed: $name")
    }

    private fun writeTreeV3(tree: Uri, base: String, path: String, bytes: ByteArray): String {
        val target = resolveTreeFile(tree, base, path, create = true)
            ?: throw IllegalStateException("cannot create file: $path")
        contentResolver.openOutputStream(target, "wt")?.use { out ->
            out.write(bytes)
            out.flush()
        } ?: throw IllegalStateException("openOutputStream failed")
        return path
    }

    private fun readTreeV3(tree: Uri, base: String, path: String): ByteArray? {
        val doc = resolveTreeFile(tree, base, path, create = false) ?: return null
        contentResolver.openInputStream(doc)?.use { input -> return input.readBytes() }
        return null
    }

    private fun deleteTreeV3(tree: Uri, base: String, path: String): Boolean {
        val doc = resolveTreeFile(tree, base, path, create = false) ?: return false
        return try {
            DocumentsContract.deleteDocument(contentResolver, doc)
        } catch (_: Throwable) {
            false
        }
    }

    private fun listTreeV3(tree: Uri, base: String): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        val start = resolveTreeDir(tree, pathSegments(base), create = false) ?: return out
        walkTreeFiles(tree, start, "", out)
        return out
    }

    private fun walkTreeFiles(
        tree: Uri,
        dir: Uri,
        prefix: String,
        out: MutableList<Map<String, Any>>,
    ) {
        val proj = arrayOf(
            DocumentsContract.Document.COLUMN_DOCUMENT_ID,
            DocumentsContract.Document.COLUMN_DISPLAY_NAME,
            DocumentsContract.Document.COLUMN_MIME_TYPE,
            DocumentsContract.Document.COLUMN_SIZE,
            DocumentsContract.Document.COLUMN_LAST_MODIFIED,
        )
        contentResolver.query(treeChildrenUri(tree, dir), proj, null, null, null)?.use { cursor ->
            while (cursor.moveToNext()) {
                val docId = cursor.getString(0) ?: continue
                val name = cursor.getString(1) ?: continue
                val mime = cursor.getString(2) ?: ""
                val rel = if (prefix.isEmpty()) name else "$prefix/$name"
                if (mime == DocumentsContract.Document.MIME_TYPE_DIR) {
                    walkTreeFiles(
                        tree,
                        DocumentsContract.buildDocumentUriUsingTree(tree, docId),
                        rel,
                        out,
                    )
                } else {
                    out.add(
                        mapOf(
                            "path" to rel,
                            "size" to (if (cursor.isNull(3)) 0L else cursor.getLong(3)),
                            "modified" to (if (cursor.isNull(4)) 0L else cursor.getLong(4)),
                        ),
                    )
                }
            }
        }
    }

    private fun publicRelDir(base: String, sub: String): String {
        val segs = ArrayList<String>()
        segs.add(Environment.DIRECTORY_DOWNLOADS)
        segs.addAll(pathSegments(base, sub))
        return segs.joinToString("/") + "/"
    }

    private fun publicRoot(base: String): File {
        val downloads = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        val segs = pathSegments(base)
        var cur = downloads
        for (seg in segs) cur = File(cur, seg)
        return cur
    }

    private fun writePublicV3(base: String, path: String, bytes: ByteArray): String {
        val (sub, name) = splitPath(path)
        if (name.isEmpty()) throw IllegalArgumentException("name is empty")
        val relDir = publicRelDir(base, sub)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = collectionUri()
            val where = "${MediaStore.Downloads.DISPLAY_NAME}=? AND ${MediaStore.Downloads.RELATIVE_PATH}=?"
            var uri: Uri? = null
            contentResolver.query(collection, arrayOf(MediaStore.Downloads._ID), where, arrayOf(name, relDir), null)
                ?.use { cursor ->
                    if (cursor.moveToFirst()) uri = ContentUris.withAppendedId(collection, cursor.getLong(0))
                }
            val target = uri ?: run {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, name)
                    put(MediaStore.Downloads.MIME_TYPE, "application/octet-stream")
                    put(MediaStore.Downloads.RELATIVE_PATH, relDir)
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                contentResolver.insert(collection, values) ?: throw IllegalStateException("insert failed")
            }
            contentResolver.openOutputStream(target, "wt")?.use { out ->
                out.write(bytes)
                out.flush()
            } ?: throw IllegalStateException("openOutputStream failed")
            contentResolver.update(
                target,
                ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) },
                null,
                null,
            )
            return "Download/$base/$path"
        }
        val root = publicRoot(base)
        val dir = if (sub.isEmpty()) root else File(root, sub)
        if (!dir.exists() && !dir.mkdirs()) throw IllegalStateException("mkdirs failed: $dir")
        val file = File(dir, name)
        file.writeBytes(bytes)
        return "Download/$base/$path"
    }

    private fun readPublicV3(base: String, path: String): ByteArray? {
        val (sub, name) = splitPath(path)
        if (name.isEmpty()) return null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = collectionUri()
            val relDir = publicRelDir(base, sub)
            val where = "${MediaStore.Downloads.DISPLAY_NAME}=? AND ${MediaStore.Downloads.RELATIVE_PATH}=?"
            contentResolver.query(collection, arrayOf(MediaStore.Downloads._ID), where, arrayOf(name, relDir), null)
                ?.use { cursor ->
                    if (!cursor.moveToFirst()) return null
                    val uri = ContentUris.withAppendedId(collection, cursor.getLong(0))
                    contentResolver.openInputStream(uri)?.use { input -> return input.readBytes() }
                }
            return null
        }
        val root = publicRoot(base)
        val file = if (sub.isEmpty()) File(root, name) else File(File(root, sub), name)
        return if (file.exists()) file.readBytes() else null
    }

    private fun deletePublicV3(base: String, path: String): Boolean {
        val (sub, name) = splitPath(path)
        if (name.isEmpty()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = collectionUri()
            val relDir = publicRelDir(base, sub)
            val where = "${MediaStore.Downloads.DISPLAY_NAME}=? AND ${MediaStore.Downloads.RELATIVE_PATH}=?"
            return contentResolver.delete(collection, where, arrayOf(name, relDir)) > 0
        }
        val root = publicRoot(base)
        val file = if (sub.isEmpty()) File(root, name) else File(File(root, sub), name)
        return file.exists() && file.delete()
    }

    private fun listPublicV3(base: String): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = collectionUri()
            val prefix = publicRelDir(base, "")
            val projection = arrayOf(
                MediaStore.Downloads.DISPLAY_NAME,
                MediaStore.Downloads.RELATIVE_PATH,
                MediaStore.Downloads.SIZE,
                MediaStore.Downloads.DATE_MODIFIED,
            )
            contentResolver.query(
                collection,
                projection,
                "${MediaStore.Downloads.RELATIVE_PATH} LIKE ?",
                arrayOf("$prefix%"),
                null,
            )?.use { cursor ->
                while (cursor.moveToNext()) {
                    val name = cursor.getString(0) ?: continue
                    val relPath = cursor.getString(1) ?: continue
                    if (!relPath.startsWith(prefix)) continue
                    val folder = relPath.substring(prefix.length).trimEnd('/')
                    val rel = if (folder.isEmpty()) name else "$folder/$name"
                    out.add(
                        mapOf(
                            "path" to rel,
                            "size" to cursor.getLong(2),
                            "modified" to cursor.getLong(3) * 1000L,
                        ),
                    )
                }
            }
            return out
        }
        val root = publicRoot(base)
        if (!root.exists()) return out
        fun walk(dir: File, prefix: String) {
            dir.listFiles()?.forEach { f ->
                val rel = if (prefix.isEmpty()) f.name else "$prefix/${f.name}"
                if (f.isDirectory) {
                    walk(f, rel)
                } else if (f.isFile) {
                    out.add(
                        mapOf(
                            "path" to rel,
                            "size" to f.length(),
                            "modified" to f.lastModified(),
                        ),
                    )
                }
            }
        }
        walk(root, "")
        return out
    }

    // —— 默认位置：公共 Download 目录 ——

    /** Android 9 及以下写公共目录需要 legacy 权限，缺就先向用户申请再写。 */
    private fun needsLegacyPermission(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.Q &&
            checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) !=
            PackageManager.PERMISSION_GRANTED

    private fun saveWithPermissionCheck(name: String, content: String, result: MethodChannel.Result) {
        if (!needsLegacyPermission()) {
            result.success(save(name, content))
            return
        }
        if (pendingSave != null) {
            result.error("save_in_progress", "正在等待存储权限授权", null)
            return
        }
        pendingSave = Triple(name, content, result)
        try {
            requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), storagePermRequest)
        } catch (t: Throwable) {
            pendingSave = null
            result.error("permission_failed", t.message ?: "无法申请存储权限", null)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (requestCode == storagePermRequest) {
            val pending = pendingSave
            pendingSave = null
            val granted = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            if (pending != null) {
                if (granted) {
                    try {
                        pending.third.success(save(pending.first, pending.second))
                    } catch (t: Throwable) {
                        pending.third.error("public_backup_failed", t.message ?: t.toString(), null)
                    }
                } else {
                    pending.third.error(
                        "permission_denied",
                        "未授予「存储」权限，自动备份无法写入公共 Download/XuPurse/，请到系统设置里允许",
                        null,
                    )
                }
            }
            val v3 = pendingV3Action
            val v3Result = pendingV3Result
            pendingV3Action = null
            pendingV3Result = null
            if (v3 != null && v3Result != null) {
                if (granted) {
                    try {
                        v3Result.success(v3())
                    } catch (t: Throwable) {
                        v3Result.error("public_backup_failed", t.message ?: t.toString(), null)
                    }
                } else {
                    v3Result.error(
                        "permission_denied",
                        "未授予「存储」权限，无法写入公共 Download/XuPurseBackup/，请到系统设置里允许",
                        null,
                    )
                }
            }
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }

    private fun relativePath(): String = "${Environment.DIRECTORY_DOWNLOADS}/$folder/"

    private fun collectionUri(): Uri =
        MediaStore.Downloads.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)

    /** 写入（同名覆盖）。返回展示路径。 */
    private fun save(name: String, content: String): String {
        if (name.isEmpty()) throw IllegalArgumentException("name is empty")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = collectionUri()
            val where = "${MediaStore.Downloads.DISPLAY_NAME}=? AND ${MediaStore.Downloads.RELATIVE_PATH}=?"
            val args = arrayOf(name, relativePath())
            var uri: Uri? = null
            contentResolver.query(collection, arrayOf(MediaStore.Downloads._ID), where, args, null)
                ?.use { cursor -> if (cursor.moveToFirst()) uri = ContentUris.withAppendedId(collection, cursor.getLong(0)) }

            val target = uri ?: run {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, name)
                    put(MediaStore.Downloads.MIME_TYPE, "application/json")
                    put(MediaStore.Downloads.RELATIVE_PATH, relativePath())
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                contentResolver.insert(collection, values) ?: throw IllegalStateException("insert failed")
            }
            contentResolver.openOutputStream(target, "wt")?.use { out ->
                out.write(content.toByteArray(Charsets.UTF_8))
                out.flush()
            } ?: throw IllegalStateException("openOutputStream failed")
            contentResolver.update(
                target,
                ContentValues().apply { put(MediaStore.Downloads.IS_PENDING, 0) },
                null,
                null,
            )
            return "Download/$folder/$name"
        }

        // Android 9 及以下：直接写公共下载目录（Manifest 已按 maxSdk=28 申请 legacy 权限）
        val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), folder)
        if (!dir.exists() && !dir.mkdirs()) throw IllegalStateException("mkdirs failed: $dir")
        val file = File(dir, name)
        file.writeText(content)
        return file.absolutePath
    }

    /** 读取；不存在返回 null。 */
    private fun read(name: String): String? {
        if (name.isEmpty()) return null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = collectionUri()
            val where = "${MediaStore.Downloads.DISPLAY_NAME}=? AND ${MediaStore.Downloads.RELATIVE_PATH}=?"
            val args = arrayOf(name, relativePath())
            contentResolver.query(collection, arrayOf(MediaStore.Downloads._ID), where, args, null)
                ?.use { cursor ->
                    if (!cursor.moveToFirst()) return null
                    val uri = ContentUris.withAppendedId(collection, cursor.getLong(0))
                    contentResolver.openInputStream(uri)?.use { input ->
                        return input.readBytes().toString(Charsets.UTF_8)
                    }
                }
            return null
        }
        val file = File(
            File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), folder),
            name,
        )
        return if (file.exists()) file.readText() else null
    }

    /** 列出目录下所有文件（name/size/modified）。 */
    private fun list(): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = collectionUri()
            val projection = arrayOf(
                MediaStore.Downloads.DISPLAY_NAME,
                MediaStore.Downloads.SIZE,
                MediaStore.Downloads.DATE_MODIFIED,
            )
            contentResolver.query(
                collection,
                projection,
                "${MediaStore.Downloads.RELATIVE_PATH}=?",
                arrayOf(relativePath()),
                "${MediaStore.Downloads.DATE_MODIFIED} DESC",
            )?.use { cursor ->
                while (cursor.moveToNext()) {
                    out.add(
                        mapOf(
                            "name" to (cursor.getString(0) ?: ""),
                            "size" to cursor.getLong(1),
                            "modified" to cursor.getLong(2) * 1000L,
                        ),
                    )
                }
            }
            return out
        }
        val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), folder)
        dir.listFiles()?.forEach { f ->
            if (f.isFile) {
                out.add(mapOf("name" to f.name, "size" to f.length(), "modified" to f.lastModified()))
            }
        }
        return out
    }

    /** 删除；返回是否删掉。 */
    private fun delete(name: String): Boolean {
        if (name.isEmpty()) return false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val collection = collectionUri()
            val where = "${MediaStore.Downloads.DISPLAY_NAME}=? AND ${MediaStore.Downloads.RELATIVE_PATH}=?"
            val args = arrayOf(name, relativePath())
            return contentResolver.delete(collection, where, args) > 0
        }
        val file = File(
            File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS), folder),
            name,
        )
        return file.exists() && file.delete()
    }

    // —— 应用内更新：安装已下载的 APK ——

    /** Android 8.0+ 需要用户为本应用放行「安装未知应用」。 */
    private fun canInstall(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            packageManager.canRequestPackageInstalls()

    /**
     * 用系统安装器打开 [path] 处的 APK。
     *
     * 返回给 Dart 的结果：
     * - `ok`：安装器已拉起；
     * - `missing`：文件不存在（被系统清理 / 用户删除），需重新下载；
     * - `need_permission`：没有安装未知应用权限，已跳到系统设置页。
     */
    private fun installApk(path: String, result: MethodChannel.Result) {
        if (path.isEmpty()) {
            result.success("missing")
            return
        }
        val file = File(path)
        if (!file.exists() || file.length() == 0L) {
            result.success("missing")
            return
        }
        if (!canInstall()) {
            openUnknownSourcesSettings()
            result.success("need_permission")
            return
        }
        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
        result.success("ok")
    }

    /** 用系统浏览器打开链接（Web 端的更新按钮不走这里）。 */
    private fun openUrl(url: String, result: MethodChannel.Result) {
        if (url.isEmpty()) {
            result.success(false)
            return
        }
        try {
            startActivity(
                Intent(Intent.ACTION_VIEW, Uri.parse(url))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
            result.success(true)
        } catch (_: Throwable) {
            result.success(false)
        }
    }

    /** 跳到本应用的「安装未知应用」授权页；跳不过去就退回系统设置首页。 */
    private fun openUnknownSourcesSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        try {
            startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        } catch (_: Throwable) {
            try {
                startActivity(Intent(Settings.ACTION_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            } catch (_: Throwable) {
                // 真跳不了也没别的办法，Dart 侧会提示用户手动去设置。
            }
        }
    }
}
