package cn.edu.buaa.ginkgo.ginkgo_mirror

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale
import java.util.TimeZone
import java.util.TreeMap

/**
 * 4x2 home-screen widget showing the next class time and classroom from the
 * active account's synced schedule snapshot. Automatically previews tomorrow's
 * schedule once today's classes have ended and rolls over across midnight when
 * multi-day snapshots are present. Cleared automatically on sign-out.
 */
class ScheduleWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, buildViews(context))
        }
    }

    companion object {
        private const val PREFS_NAME = "ginkgo-schedule-widget"
        private const val KEY_PAYLOAD = "today_payload"
        private const val KEY_DAYS_V2 = "schedule_days_v2"
        private const val MAX_STORED_DAYS = 14

        fun updateAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, ScheduleWidgetProvider::class.java),
            )
            if (ids.isEmpty()) return
            val views = buildViews(context)
            for (id in ids) manager.updateAppWidget(id, views)
        }

        fun saveToday(context: Context, payloadJson: String) {
            mergeAndPersistDays(context, payloadJson, keepLegacyToday = true)
            updateAll(context)
        }

        fun saveWeek(context: Context, payloadJson: String) {
            mergeAndPersistDays(context, payloadJson, keepLegacyToday = false)
            updateAll(context)
        }

        fun clear(context: Context) {
            context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                .edit()
                .remove(KEY_PAYLOAD)
                .remove(KEY_DAYS_V2)
                .apply()
            updateAll(context)
        }

        private fun mergeAndPersistDays(
            context: Context,
            incomingJson: String,
            keepLegacyToday: Boolean,
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val merged = loadDaysMap(prefs)
            try {
                val root = JSONObject(incomingJson)
                val incomingDays = root.optJSONArray("days")
                if (incomingDays != null) {
                    for (i in 0 until incomingDays.length()) {
                        val dayObj = incomingDays.optJSONObject(i) ?: continue
                        val date = dayObj.optString("date", "").trim()
                        val courses = dayObj.optJSONArray("courses") ?: JSONArray()
                        if (date.isNotEmpty()) merged[date] = courses
                    }
                } else {
                    val date = root.optString("date", "").trim()
                    val courses = root.optJSONArray("courses") ?: JSONArray()
                    if (date.isNotEmpty()) merged[date] = courses
                }
            } catch (_: Exception) {
                return
            }

            val cutoff = beijingDateOffset(-1)
            val pruned = TreeMap<String, JSONArray>()
            for ((date, courses) in merged) {
                if (date >= cutoff) {
                    pruned[date] = courses
                }
            }
            while (pruned.size > MAX_STORED_DAYS) {
                pruned.pollLastEntry()
            }

            val outDays = JSONArray()
            for ((date, courses) in pruned) {
                outDays.put(
                    JSONObject().apply {
                        put("date", date)
                        put("courses", courses)
                    },
                )
            }
            val outRoot = JSONObject().apply {
                put("version", 2)
                put("days", outDays)
            }
            val editor = prefs.edit().putString(KEY_DAYS_V2, outRoot.toString())
            if (keepLegacyToday) {
                editor.putString(KEY_PAYLOAD, incomingJson)
            }
            editor.apply()
        }

        private fun loadDaysMap(
            prefs: android.content.SharedPreferences,
        ): TreeMap<String, JSONArray> {
            val days = TreeMap<String, JSONArray>()
            val rawV2 = prefs.getString(KEY_DAYS_V2, null)
            if (!rawV2.isNullOrEmpty()) {
                try {
                    val arr = JSONObject(rawV2).optJSONArray("days")
                    if (arr != null) {
                        for (i in 0 until arr.length()) {
                            val obj = arr.optJSONObject(i) ?: continue
                            val date = obj.optString("date", "").trim()
                            val courses = obj.optJSONArray("courses") ?: JSONArray()
                            if (date.isNotEmpty()) days[date] = courses
                        }
                    }
                } catch (_: Exception) {}
            }
            if (days.isEmpty()) {
                val rawLegacy = prefs.getString(KEY_PAYLOAD, null)
                if (!rawLegacy.isNullOrEmpty()) {
                    try {
                        val root = JSONObject(rawLegacy)
                        val date = root.optString("date", "").trim()
                        val courses = root.optJSONArray("courses") ?: JSONArray()
                        if (date.isNotEmpty()) days[date] = courses
                    } catch (_: Exception) {}
                }
            }
            return days
        }

        private fun buildViews(context: Context): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.widget_schedule_today)
            val launch = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
                putExtra("ginkgo_destination", "schedule")
            }
            val pending = PendingIntent.getActivity(
                context,
                4021,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_root, pending)

            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val days = loadDaysMap(prefs)
            if (days.isEmpty()) {
                views.setTextViewText(R.id.widget_header, "Ginkgo 今日课表")
                views.setTextViewText(R.id.widget_badge, "")
                views.setTextViewText(R.id.widget_primary_title, "打开 Ginkgo 同步课表")
                views.setTextViewText(R.id.widget_primary_detail, "登录后将自动在桌面显示下一节课")
                views.setViewVisibility(R.id.widget_secondary_line, View.GONE)
                return views
            }

            try {
                val todayStr = beijingDateOffset(0)
                val tomorrowStr = beijingDateOffset(1)
                val nowHm = beijingNowHm()
                val todayCourses = days[todayStr]?.let(::toCourseList)
                val tomorrowCourses = days[tomorrowStr]?.let(::toCourseList)

                if (todayCourses != null) {
                    val upcoming = todayCourses.filter { course ->
                        val end = extractEndTime(course.optString("time", ""))
                        end == null || end >= nowHm
                    }
                    if (upcoming.isNotEmpty()) {
                        renderCoursePreview(
                            views = views,
                            header = "今日课表 · ${shortMonthDay(todayStr)}",
                            badge = "余 ${upcoming.size} 节",
                            courses = upcoming,
                        )
                        return views
                    }
                    if (tomorrowCourses != null) {
                        if (tomorrowCourses.isNotEmpty()) {
                            renderCoursePreview(
                                views = views,
                                header = "明日课表 · ${shortMonthDay(tomorrowStr)}",
                                badge = "共 ${tomorrowCourses.size} 节",
                                courses = tomorrowCourses,
                            )
                            return views
                        }
                        views.setTextViewText(
                            R.id.widget_header,
                            "今日课表 · ${shortMonthDay(todayStr)}",
                        )
                        views.setTextViewText(R.id.widget_badge, "0 节课")
                        views.setTextViewText(R.id.widget_primary_title, "今明两天没有排课")
                        views.setTextViewText(R.id.widget_primary_detail, "点击查看本周完整课表")
                        views.setViewVisibility(R.id.widget_secondary_line, View.GONE)
                        return views
                    }
                    views.setTextViewText(
                        R.id.widget_header,
                        "今日课表 · ${shortMonthDay(todayStr)}",
                    )
                    if (todayCourses.isEmpty()) {
                        views.setTextViewText(R.id.widget_badge, "0 节课")
                        views.setTextViewText(R.id.widget_primary_title, "今天没有排课")
                        views.setTextViewText(R.id.widget_primary_detail, "点击查看本周完整课表")
                    } else {
                        views.setTextViewText(R.id.widget_badge, "共 ${todayCourses.size} 节")
                        views.setTextViewText(R.id.widget_primary_title, "今日课程已全部结束")
                        views.setTextViewText(R.id.widget_primary_detail, "轻触查看明日及本周课表")
                    }
                    views.setViewVisibility(R.id.widget_secondary_line, View.GONE)
                    return views
                }

                if (tomorrowCourses != null && tomorrowCourses.isNotEmpty()) {
                    renderCoursePreview(
                        views = views,
                        header = "明日课表 · ${shortMonthDay(tomorrowStr)}",
                        badge = "共 ${tomorrowCourses.size} 节",
                        courses = tomorrowCourses,
                    )
                    return views
                }

                val latestDate = days.lastKey()
                views.setTextViewText(R.id.widget_header, "Ginkgo 今日课表")
                views.setTextViewText(R.id.widget_badge, "待更新")
                views.setTextViewText(R.id.widget_primary_title, "轻触刷新今日课表")
                views.setTextViewText(R.id.widget_primary_detail, "上次同步日期：$latestDate")
                views.setViewVisibility(R.id.widget_secondary_line, View.GONE)
            } catch (_: Exception) {
                views.setTextViewText(R.id.widget_primary_title, "点击查看今日课表")
                views.setTextViewText(R.id.widget_primary_detail, "打开 Ginkgo 刷新数据")
                views.setViewVisibility(R.id.widget_secondary_line, View.GONE)
            }
            return views
        }

        private fun renderCoursePreview(
            views: RemoteViews,
            header: String,
            badge: String,
            courses: List<JSONObject>,
        ) {
            val first = courses.first()
            views.setTextViewText(R.id.widget_header, header)
            views.setTextViewText(R.id.widget_badge, badge)
            views.setTextViewText(R.id.widget_primary_title, first.optString("name", "课程"))
            val detailParts = listOfNotNull(
                first.optString("time", "").takeIf { it.isNotEmpty() },
                first.optString("place", "").takeIf { it.isNotEmpty() },
            )
            views.setTextViewText(
                R.id.widget_primary_detail,
                detailParts.joinToString(" · ").ifEmpty { "点击查看教室详情" },
            )
            if (courses.size > 1) {
                val second = courses[1]
                val secondParts = listOfNotNull(
                    second.optString("time", "").takeIf { it.isNotEmpty() },
                    second.optString("name", "").takeIf { it.isNotEmpty() },
                    second.optString("place", "").takeIf { it.isNotEmpty() },
                )
                views.setTextViewText(
                    R.id.widget_secondary_line,
                    "随后：${secondParts.joinToString(" · ")}",
                )
                views.setViewVisibility(R.id.widget_secondary_line, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_secondary_line, View.GONE)
            }
        }

        private fun toCourseList(array: JSONArray): List<JSONObject> =
            (0 until array.length()).mapNotNull { array.optJSONObject(it) }

        private fun shortMonthDay(isoDate: String): String =
            if (isoDate.length >= 10) isoDate.substring(5, 10) else isoDate

        private fun beijingDateOffset(offsetDays: Int): String {
            val tz = TimeZone.getTimeZone("Asia/Shanghai")
            val cal = Calendar.getInstance(tz).apply {
                add(Calendar.DAY_OF_YEAR, offsetDays)
            }
            return SimpleDateFormat("yyyy-MM-dd", Locale.US).apply {
                timeZone = tz
            }.format(cal.time)
        }

        private fun beijingNowHm(): String {
            val tz = TimeZone.getTimeZone("Asia/Shanghai")
            return SimpleDateFormat("HH:mm", Locale.US).apply {
                timeZone = tz
            }.format(Date())
        }

        private fun extractEndTime(timeRange: String): String? {
            val matches = Regex("""\d{2}:\d{2}""").findAll(timeRange).map { it.value }.toList()
            return matches.lastOrNull()
        }
    }
}

class ScheduleWidgetChannelHandler(private val context: Context) : MethodChannel.MethodCallHandler {
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "syncToday" -> {
                val payload = call.arguments as? String
                if (payload != null) ScheduleWidgetProvider.saveToday(context, payload)
                result.success(null)
            }
            "syncWeek" -> {
                val payload = call.arguments as? String
                if (payload != null) ScheduleWidgetProvider.saveWeek(context, payload)
                result.success(null)
            }
            "clear" -> {
                ScheduleWidgetProvider.clear(context)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }
}
