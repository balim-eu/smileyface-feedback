package dev.smileyface.feedback

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.asAndroidPath
import androidx.compose.ui.graphics.toArgb
import java.io.ByteArrayOutputStream
import kotlin.math.min

/** The inks to draw on the screenshot with, the first by default. */
internal enum class Ink(val color: Color) {
    Red(Color(0xFFEF4444)),
    Yellow(Color(0xFFFFC93C)),
    Blue(Color(0xFF3B82F6)),
    White(Color(0xFFFFFFFF)),
    Black(Color(0xFF141414)),
}

/** A line drawn on the screenshot, each point from 0 to 1 of its width and height, from the top left. */
internal data class Stroke(val ink: Ink, val points: List<Offset>) {
    /** The line on a screenshot of [size], through the middles of its points. */
    fun path(size: Size): Path {
        val points = points.map { Offset(it.x * size.width, it.y * size.height) }
        val path = Path()
        val first = points.firstOrNull() ?: return path
        path.moveTo(first.x, first.y)
        for (index in 1 until points.size - 1) {
            val point = points[index]
            val middle = (point + points[index + 1]) / 2f
            path.quadraticTo(point.x, point.y, middle.x, middle.y)
        }
        if (points.size > 1) path.lineTo(points.last().x, points.last().y)
        return path
    }

    companion object {
        /** The width of a line on a screenshot of [size]. */
        fun width(size: Size): Float = min(size.width, size.height) * 0.016f
    }
}

/** The [screenshot] with the [strokes] on it, as a PNG in its resolution. */
internal fun render(screenshot: Bitmap, strokes: List<Stroke>): ByteArray {
    val image = screenshot.copy(Bitmap.Config.ARGB_8888, true)
    val canvas = Canvas(image)
    val size = Size(image.width.toFloat(), image.height.toFloat())
    for (stroke in strokes) {
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = stroke.ink.color.toArgb()
            strokeWidth = Stroke.width(size)
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        if (stroke.points.size == 1) {
            val point = stroke.points.first()
            canvas.drawCircle(point.x * size.width, point.y * size.height, paint.strokeWidth / 2, paint)
        } else {
            canvas.drawPath(stroke.path(size).asAndroidPath(), paint.apply { style = Paint.Style.STROKE })
        }
    }
    return ByteArrayOutputStream().use { output ->
        image.compress(Bitmap.CompressFormat.PNG, 100, output)
        image.recycle()
        output.toByteArray()
    }
}
