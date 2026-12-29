package __PACKAGE__

import android.content.Context
import android.graphics.Typeface
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.widget.TextView
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * Native Android TextView for rendering large single-glyph previews in the
 * character detail sheet using Android's Minikin font fallback chain.
 */
class NativeUnicodeGlyphFactory(
    private val messenger: BinaryMessenger,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        @Suppress("UNCHECKED_CAST")
        val params = args as? Map<String, Any?>
        return NativeUnicodeGlyphView(context, messenger, viewId, params)
    }
}

private class NativeUnicodeGlyphView(
    context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
    params: Map<String, Any?>?,
) : PlatformView, MethodChannel.MethodCallHandler {

    private val textView = TextView(context)
    private val channel = MethodChannel(
        messenger,
        "unicode_master_library/native_glyph_view_$viewId",
    )

    init {
        textView.gravity = Gravity.CENTER
        textView.typeface = Typeface.DEFAULT
        textView.includeFontPadding = true
        if (params != null) {
            apply(params)
        }
        channel.setMethodCallHandler(this)
    }

    private fun apply(params: Map<*, *>) {
        val text = params["text"] as? String
        if (text != null) {
            textView.text = text
        }
        val size = (params["fontSize"] as? Number)?.toFloat()
        if (size != null) {
            textView.setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
        }
        val color = (params["color"] as? Number)?.toInt()
        if (color != null) {
            textView.setTextColor(color)
        }
        val maxLines = (params["maxLines"] as? Number)?.toInt()
        if (maxLines != null) {
            textView.isSingleLine = maxLines == 1
            textView.maxLines = maxLines
            textView.ellipsize = TextUtils.TruncateAt.END
        }
        when (params["align"] as? String) {
            "start" -> textView.gravity = Gravity.CENTER_VERTICAL or Gravity.START
            "end" -> textView.gravity = Gravity.CENTER_VERTICAL or Gravity.END
            "center" -> textView.gravity = Gravity.CENTER
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "update") {
            val args = call.arguments as? Map<*, *>
            if (args != null) apply(args)
            result.success(null)
        } else {
            result.notImplemented()
        }
    }

    override fun getView(): View = textView

    override fun dispose() {
        channel.setMethodCallHandler(null)
    }
}
