package com.armeasure.ar_measure

import android.app.Activity
import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory

/** Creates one [ArMeasureNativeView] (and its own ARCore [Session]) per
 * `ArMeasureView` widget instance on the Dart side. */
class ArMeasureViewFactory(
    private val messenger: BinaryMessenger,
    private val activityProvider: () -> Activity?,
) : PlatformViewFactory(StandardMessageCodec.INSTANCE) {

    override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
        val creationParams = args as? Map<*, *>
        return ArMeasureNativeView(context, messenger, viewId, creationParams, activityProvider)
    }
}
