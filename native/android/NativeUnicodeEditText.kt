package __PACKAGE__

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface
import android.os.Build
import android.text.Editable
import android.text.InputType
import android.text.TextWatcher
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/**
 * Factory for a native Android EditText rendered with Android's Minikin text
 * shaper (the same engine UnicodePad uses), preventing tofu boxes on complex
 * multi-script combining sequences where Flutter's TextField drops fallbacks.
 */
class NativeUnicodeEditTextFactory(
    private val messenger: BinaryMessenger,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        @Suppress("UNCHECKED_CAST")
        val params = args as? Map<String, Any?>
        return NativeUnicodeEditText(context, messenger, viewId, params)
    }
}

private class CallbackEditText(context: Context) : EditText(context) {
    var selectionCallback: ((Int, Int) -> Unit)? = null

    override fun onSelectionChanged(selStart: Int, selEnd: Int) {
        super.onSelectionChanged(selStart, selEnd)
        selectionCallback?.invoke(selStart, selEnd)
    }
}

private class NativeUnicodeEditText(
    private val context: Context,
    messenger: BinaryMessenger,
    viewId: Int,
    params: Map<String, Any?>?,
) : PlatformView, MethodChannel.MethodCallHandler {

    private val editText = CallbackEditText(context)
    private val channel = MethodChannel(
        messenger,
        "unicode_master_library/native_edit_text_$viewId",
    )
    private var isUpdatingFromFlutter = false

    init {
        editText.setBackgroundColor(Color.TRANSPARENT)
        editText.typeface = Typeface.DEFAULT
        editText.gravity = Gravity.CENTER_VERTICAL or Gravity.START
        editText.includeFontPadding = true
        editText.setPadding(0, 6, 0, 6)

        if (params != null) {
            applyStyle(params)
            val initialText = params["text"] as? String ?: ""
            val start = (params["selectionStart"] as? Number)?.toInt() ?: initialText.length
            val end = (params["selectionEnd"] as? Number)?.toInt() ?: initialText.length
            applyTextAndSelection(initialText, start, end)
        }

        editText.addTextChangedListener(object : TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) = Unit
            override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) = Unit
            override fun afterTextChanged(s: Editable?) {
                if (isUpdatingFromFlutter) return
                val text = s?.toString() ?: ""
                val selStart = editText.selectionStart.coerceIn(0, text.length)
                val selEnd = editText.selectionEnd.coerceIn(0, text.length)
                channel.invokeMethod(
                    "onChanged",
                    mapOf(
                        "text" to text,
                        "selectionStart" to selStart,
                        "selectionEnd" to selEnd,
                    ),
                )
            }
        })

        editText.selectionCallback = { selStart, selEnd ->
            if (!isUpdatingFromFlutter) {
                val len = editText.text?.length ?: 0
                channel.invokeMethod(
                    "onSelectionChanged",
                    mapOf(
                        "selectionStart" to selStart.coerceIn(0, len),
                        "selectionEnd" to selEnd.coerceIn(0, len),
                    ),
                )
            }
        }

        channel.setMethodCallHandler(this)
    }

    private fun applyStyle(params: Map<String, Any?>) {
        val textSize = (params["textSize"] as? Number)?.toFloat()
        if (textSize != null) {
            editText.setTextSize(TypedValue.COMPLEX_UNIT_SP, textSize)
        }
        val textColor = (params["textColor"] as? Number)?.toInt()
        if (textColor != null) {
            editText.setTextColor(textColor)
        }
        val hintColor = (params["hintColor"] as? Number)?.toInt()
        if (hintColor != null) {
            editText.setHintTextColor(hintColor)
        }
        val hint = params["hint"] as? String
        if (hint != null) {
            editText.hint = hint
        }
        val multiline = params["multiline"] as? Boolean ?: false
        editText.setSingleLine(!multiline)
        editText.setHorizontallyScrolling(!multiline)
        editText.maxLines = if (multiline) 3 else 1
        editText.inputType = if (multiline) {
            InputType.TYPE_CLASS_TEXT or
                InputType.TYPE_TEXT_FLAG_MULTI_LINE or
                InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
        } else {
            InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
        }
        // Re-apply default typeface after inputType changes.
        editText.typeface = Typeface.DEFAULT

        val noKeyboard = params["noKeyboard"] as? Boolean ?: false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            editText.showSoftInputOnFocus = !noKeyboard
        }
        if (noKeyboard) {
            val imm = context.getSystemService(Context.INPUT_METHOD_SERVICE) as? InputMethodManager
            imm?.hideSoftInputFromWindow(editText.windowToken, 0)
        }
    }

    private fun applyTextAndSelection(text: String, rawStart: Int, rawEnd: Int) {
        isUpdatingFromFlutter = true
        try {
            if (editText.text?.toString() != text) {
                editText.setText(text)
            }
            val length = editText.text?.length ?: 0
            val a = rawStart.coerceIn(0, length)
            val b = rawEnd.coerceIn(0, length)
            val start = minOf(a, b)
            val end = maxOf(a, b)
            if (editText.selectionStart != start || editText.selectionEnd != end) {
                editText.setSelection(start, end)
            }
        } finally {
            isUpdatingFromFlutter = false
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "setText" -> {
                val args = call.arguments as? Map<*, *>
                val text = args?.get("text") as? String ?: ""
                val start = (args?.get("selectionStart") as? Number)?.toInt() ?: text.length
                val end = (args?.get("selectionEnd") as? Number)?.toInt() ?: start
                applyTextAndSelection(text, start, end)
                result.success(null)
            }
            "setStyle" -> {
                @Suppress("UNCHECKED_CAST")
                val args = call.arguments as? Map<String, Any?>
                if (args != null) {
                    applyStyle(args)
                }
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    override fun getView(): View = editText

    override fun dispose() {
        editText.selectionCallback = null
        channel.setMethodCallHandler(null)
    }
}
