package com.war2aty.app.share

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.ImageDecoder
import android.net.Uri
import android.os.Build
import java.io.File
import java.io.IOException
import java.io.InputStream
import java.util.UUID

class SharedImageFile(private val context: Context) {

    private val folder = File(context.cacheDir, "shared_images")

    fun deleteAll() {
        folder.deleteRecursively()
    }

    fun copyFrom(uri: Uri?): File {
        if (uri == null || !isFromAnotherApp(uri)) throw IOException("refused address")
        folder.mkdirs()
        val received = File(folder, UUID.randomUUID().toString())
        try {
            val input = context.contentResolver.openInputStream(uri)
                ?: throw IOException("no content")
            input.use { copyWithinLimit(it, received) }
            return asJpegOrPng(received)
        } finally {
            received.delete()
        }
    }

    private fun isFromAnotherApp(uri: Uri): Boolean {
        if (uri.scheme != "content") return false
        val authority = uri.authority?.substringAfterLast('@') ?: return false
        val owner = context.packageManager.resolveContentProvider(authority, 0)?.packageName
        return owner != context.packageName
    }

    private fun copyWithinLimit(input: InputStream, target: File) {
        target.outputStream().use { output ->
            val buffer = ByteArray(DEFAULT_BUFFER_SIZE)
            var total = 0L
            while (true) {
                val count = input.read(buffer)
                if (count < 0) return
                total += count
                if (total > MAX_BYTES) throw IOException("too large")
                output.write(buffer, 0, count)
            }
        }
    }

    private fun asJpegOrPng(received: File): File {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(received.path, bounds)
        return when (bounds.outMimeType) {
            "image/jpeg" -> renamed(received, "jpg")
            "image/png" -> renamed(received, "png")
            else -> converted(received, bounds)
        }
    }

    private fun renamed(file: File, extension: String): File {
        val target = File(folder, "${file.name}.$extension")
        if (!file.renameTo(target)) throw IOException("not saved")
        return target
    }

    private fun converted(file: File, bounds: BitmapFactory.Options): File {
        val bitmap = decode(file, bounds)
        val (format, extension) =
            if (bitmap.hasAlpha()) {
                Bitmap.CompressFormat.PNG to "png"
            } else {
                Bitmap.CompressFormat.JPEG to "jpg"
            }
        val target = File(folder, "${file.name}.$extension")
        val isSaved = runCatching {
            target.outputStream().use { bitmap.compress(format, JPEG_QUALITY, it) }
        }.getOrDefault(false)
        bitmap.recycle()
        if (!isSaved) {
            target.delete()
            throw IOException("not saved")
        }
        return target
    }

    private fun decode(file: File, bounds: BitmapFactory.Options): Bitmap {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            return ImageDecoder.decodeBitmap(ImageDecoder.createSource(file)) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                decoder.setTargetSampleSize(sampleSizeFor(info.size.width, info.size.height))
            }
        }
        val options = BitmapFactory.Options().apply {
            inSampleSize = sampleSizeFor(bounds.outWidth, bounds.outHeight)
        }
        return BitmapFactory.decodeFile(file.path, options) ?: throw IOException("not an image")
    }

    private fun sampleSizeFor(width: Int, height: Int): Int {
        var sampleSize = 1
        while (maxOf(width, height) / sampleSize > MAX_EDGE) sampleSize *= 2
        return sampleSize
    }

    private companion object {
        const val MAX_BYTES = 30L * 1024 * 1024
        const val MAX_EDGE = 4000
        const val JPEG_QUALITY = 92
    }
}
