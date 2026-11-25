import os
import re

pkg = 'com.bourd.bourd'
for gp in ('android/app/build.gradle.kts', 'android/app/build.gradle'):
    if os.path.exists(gp):
        m = re.search(r'namespace\s*=?\s*["\']([^"\']+)["\']', open(gp).read())
        if m:
            pkg = m.group(1)
        break

kdir = os.path.join('android/app/src/main/kotlin', *pkg.split('.'))
os.makedirs(kdir, exist_ok=True)

KOTLIN = """package PKG

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.io.File

class BoardWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.board_widget)
            val path = widgetData.getString("board_path", null)
            if (path != null && File(path).exists()) {
                val bmp = BitmapFactory.decodeFile(path)
                if (bmp != null) {
                    views.setImageViewBitmap(R.id.board_image, bmp)
                }
            }
            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launch != null) {
                val pi = PendingIntent.getActivity(
                    context, 0, launch,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.board_root, pi)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
"""
with open(os.path.join(kdir, 'BoardWidgetProvider.kt'), 'w') as f:
    f.write(KOTLIN.replace('PKG', pkg))

res = 'android/app/src/main/res'
os.makedirs(os.path.join(res, 'layout'), exist_ok=True)
os.makedirs(os.path.join(res, 'xml'), exist_ok=True)

LAYOUT = """<?xml version="1.0" encoding="utf-8"?>
<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:id="@+id/board_root"
    android:layout_width="match_parent"
    android:layout_height="match_parent">
    <ImageView
        android:id="@+id/board_image"
        android:layout_width="match_parent"
        android:layout_height="match_parent"
        android:scaleType="fitCenter"
        android:contentDescription="board" />
</FrameLayout>
"""
with open(os.path.join(res, 'layout', 'board_widget.xml'), 'w') as f:
    f.write(LAYOUT)

INFO = """<?xml version="1.0" encoding="utf-8"?>
<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"
    android:minWidth="320dp"
    android:minHeight="110dp"
    android:targetCellWidth="5"
    android:targetCellHeight="2"
    android:updatePeriodMillis="0"
    android:initialLayout="@layout/board_widget"
    android:resizeMode="horizontal|vertical"
    android:widgetCategory="home_screen" />
"""
with open(os.path.join(res, 'xml', 'board_widget_info.xml'), 'w') as f:
    f.write(INFO)

mf = 'android/app/src/main/AndroidManifest.xml'
s = open(mf, encoding='utf-8').read()
if 'BoardWidgetProvider' not in s:
    rec = (
        '<receiver android:name="PKG.BoardWidgetProvider" android:exported="true">'
        '<intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE"/></intent-filter>'
        '<meta-data android:name="android.appwidget.provider" android:resource="@xml/board_widget_info"/>'
        '</receiver>'
    ).replace('PKG', pkg)
    s = s.replace('</application>', rec + '</application>', 1)
    with open(mf, 'w', encoding='utf-8') as f:
        f.write(s)