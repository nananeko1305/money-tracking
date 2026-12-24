package com.nananeko.budget_tracker

import android.content.Context
import android.content.pm.ApplicationInfo
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * The bank notifications waiting to become expenses. They are kept in a file
 * of the app's own, so one that arrives while the app is closed is still
 * there when it opens. Only notifications of the apps in [banks] are kept;
 * nothing else that passes through the listener is read or stored.
 */
object BankNotices {
    // Each bank's app, and the name its notices are shown under.
    private val banks = mapOf(
        "rs.yettelbank.app" to "Yettel Bank",
        "hr.asseco.android.jimba.mUCI.rs" to "UniCredit Bank",
    )

    // `adb shell cmd notification post` posts as the shell, which lets a
    // debug build be tried without making a real payment.
    private const val SHELL = "com.android.shell"

    private const val FILE = "bank_notices.json"
    private const val MOST = 200

    /**
     * Called, on the listener's thread, when a new notice has been kept; the
     * open app uses it to show the notice at once.
     */
    @Volatile
    var onAdded: (() -> Unit)? = null

    fun isSource(context: Context, pkg: String): Boolean =
        pkg in banks || (pkg == SHELL && isDebuggable(context))

    @Synchronized
    fun add(
        context: Context,
        id: String,
        source: String,
        title: String,
        text: String,
        postedAt: Long,
    ) {
        val all = read(context)
        if (all.any { it.optString("id") == id }) return
        all.add(
            JSONObject()
                .put("id", id)
                .put("source", source)
                .put("title", title)
                .put("text", text)
                .put("postedAt", postedAt)
                .put("done", false),
        )
        // Handled ones go first when there are too many.
        while (all.size > MOST) {
            val handled = all.indexOfFirst { it.optBoolean("done") }
            all.removeAt(if (handled >= 0) handled else 0)
        }
        write(context, all)
        onAdded?.invoke()
    }

    /**
     * The notices not handled yet, oldest first, as a JSON array. Each one
     * also says which bank it is from, by name; empty for a test notice.
     */
    @Synchronized
    fun pending(context: Context): String =
        JSONArray(
            read(context)
                .filter { !it.optBoolean("done") }
                .onEach { it.put("bank", banks[it.optString("source")].orEmpty()) },
        ).toString()

    /**
     * A handled notice keeps its id, so the same notification is not taken a
     * second time while it is still in the shade, but its words are dropped.
     */
    @Synchronized
    fun markDone(context: Context, ids: Collection<String>) {
        val all = read(context)
        for (notice in all) {
            if (notice.optString("id") !in ids) continue
            notice.put("done", true)
            notice.remove("title")
            notice.remove("text")
        }
        write(context, all)
    }

    private fun isDebuggable(context: Context): Boolean =
        context.applicationInfo.flags and ApplicationInfo.FLAG_DEBUGGABLE != 0

    private fun file(context: Context) = File(context.filesDir, FILE)

    private fun read(context: Context): MutableList<JSONObject> {
        val file = file(context)
        if (!file.exists()) return mutableListOf()
        return try {
            val array = JSONArray(file.readText())
            MutableList(array.length()) { array.getJSONObject(it) }
        } catch (e: Exception) {
            // An unreadable file is started over rather than kept broken.
            mutableListOf()
        }
    }

    private fun write(context: Context, all: List<JSONObject>) {
        val temp = File(context.filesDir, "$FILE.tmp")
        temp.writeText(JSONArray(all).toString())
        temp.renameTo(file(context))
    }
}
