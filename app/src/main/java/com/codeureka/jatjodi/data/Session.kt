package com.codeureka.jatjodi.data

import android.content.Context
import androidx.core.content.edit

class Session(context: Context) {
    private val sp = context.applicationContext.getSharedPreferences("dp_preference", Context.MODE_PRIVATE)

    val memberId: String get() = sp.getString(KEY_ID, "").orEmpty()
    val memberName: String get() = sp.getString(KEY_NAME, "").orEmpty()
    val isLoggedIn: Boolean get() = memberId.isNotEmpty()

    fun save(id: String, name: String) = sp.edit { putString(KEY_ID, id); putString(KEY_NAME, name) }
    fun clear() = sp.edit { clear() }

    private companion object { const val KEY_ID = "dp_member_id"; const val KEY_NAME = "dp_member_name" }
}
