package com.attendly.attendly

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent

object AttendanceWidgetViews {

    fun buildSmallViews(context: Context, data: SharedPreferences): RemoteViews {
        return RemoteViews(context.packageName, R.layout.widget_attendance_small).apply {
            bindDashboard(context, R.id.widget_small_root)
            bindAttendance(
                context,
                data,
                R.id.widget_small_title,
                R.id.widget_small_percentage,
                R.id.widget_small_meter,
                R.id.widget_small_status,
            )
            val hasSemester = hasSemester(data)
            setViewVisibility(R.id.widget_small_target, if (hasSemester) View.VISIBLE else View.GONE)
            if (hasSemester) {
                setTextViewText(R.id.widget_small_target, target(context, data))
            }
        }
    }

    fun buildMediumViews(
        context: Context,
        data: SharedPreferences,
        options: Bundle,
    ): RemoteViews {
        return RemoteViews(context.packageName, R.layout.widget_attendance_medium).apply {
            bindDashboard(context, R.id.widget_medium_root)
            setOnClickPendingIntent(
                R.id.widget_medium_btn_quick_log,
                HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("attendly://quick-log"),
                ),
            )
            bindAttendance(
                context,
                data,
                R.id.widget_medium_semester_name,
                R.id.widget_medium_percentage,
                R.id.widget_medium_meter,
                R.id.widget_medium_status,
            )

            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT)
            val rowLimit = if (height >= 130) 3 else 2
            val subjectCount = data.getInt("subject_count", 0).coerceIn(0, rowLimit)
            setViewVisibility(
                R.id.widget_medium_empty_subjects,
                if (subjectCount == 0) View.VISIBLE else View.GONE,
            )
            removeAllViews(R.id.widget_medium_subject_list)
            for (index in 1..subjectCount) {
                val row = RemoteViews(context.packageName, R.layout.widget_attendance_subject)
                val name = data.getString("subject_${index}_name", null)
                    ?: context.getString(R.string.widget_subject_fallback, index)
                row.setTextViewText(R.id.widget_subject_name, name)
                row.setTextViewText(
                    R.id.widget_subject_percentage,
                    data.getString("subject_${index}_pct", null)
                        ?: context.getString(R.string.widget_no_percentage),
                )
                row.setProgressBar(
                    R.id.widget_subject_meter,
                    100,
                    data.getInt("subject_${index}_pct_int", 0).coerceIn(0, 100),
                    false,
                )
                addView(R.id.widget_medium_subject_list, row)
            }
        }
    }

    private fun RemoteViews.bindDashboard(context: Context, root: Int) {
        setOnClickPendingIntent(
            root,
            HomeWidgetLaunchIntent.getActivity(
                context,
                MainActivity::class.java,
                Uri.parse("attendly://dashboard"),
            ),
        )
    }

    private fun RemoteViews.bindAttendance(
        context: Context,
        data: SharedPreferences,
        title: Int,
        percentage: Int,
        meter: Int,
        status: Int,
    ) {
        val hasSemester = hasSemester(data)
        val semester = data.getString("semester_name", null)
        setTextViewText(
            title,
            semester?.takeIf { hasSemester && it.isNotBlank() }
                ?: context.getString(R.string.widget_attendance),
        )
        val unavailable = context.getString(R.string.widget_no_percentage)
        val value = data.getString("overall_percentage", null) ?: unavailable
        setTextViewText(percentage, value)
        setContentDescription(
            percentage,
            if (value == unavailable) context.getString(R.string.widget_no_records)
            else context.getString(R.string.widget_overall_percentage, value),
        )
        setProgressBar(meter, 100, data.getInt("overall_percentage_int", 0).coerceIn(0, 100), false)
        setInt(meter, "setSecondaryProgress", if (hasSemester) threshold(data) else 0)

        val (label, color) = when (data.getString("threshold_status", null)) {
            "meeting" -> R.string.widget_on_track to R.color.widget_status_meeting
            "below" -> R.string.widget_below to R.color.widget_status_below
            "provisional" -> R.string.widget_provisional to R.color.widget_status_provisional
            else -> when {
                !hasSemester -> R.string.widget_no_semester to R.color.widget_muted_ink
                value != unavailable -> R.string.widget_provisional to R.color.widget_status_provisional
                else -> R.string.widget_no_records to R.color.widget_muted_ink
            }
        }
        val statusText = context.getString(label)
        setTextViewText(status, statusText)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            setColorStateList(status, "setTextColor", color)
        } else {
            setTextColor(status, context.getColor(color))
        }
        setContentDescription(
            status,
            if (hasSemester) {
                context.getString(R.string.widget_status_with_target, statusText, target(context, data))
            } else {
                statusText
            },
        )
    }

    private fun hasSemester(data: SharedPreferences): Boolean = data.getBoolean(
        "has_semester",
        data.contains("semester_name") && data.getString("status_label", null) != "No Semester",
    )

    private fun threshold(data: SharedPreferences) =
        data.getInt("threshold_percent", 75).coerceIn(0, 100)

    private fun target(context: Context, data: SharedPreferences) =
        context.getString(R.string.widget_target, threshold(data))
}
