package com.codeureka.jatjodi.data

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.util.Base64
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.time.LocalDate
import java.time.format.DateTimeParseException

/** Editable form state shared by Register and Edit screens. */
data class MemberDraft(
    val firstName: String = "",
    val lastName: String = "",
    val gender: String = "male",
    val dob: String = "",
    val anniversary: String = "",
    val email: String = "",
    val mobile: String = "",
    val whatsapp: String = "",
    val gotra: String = "",
    val duty: String = "",
    val perAddress: String = "",
    val perDistrict: String = "",
    val perState: String = "",
    val workAddress: String = "",
    val workDistrict: String = "",
    val workState: String = "",
    val photoUri: Uri? = null,
    val photoBase64: String? = null,
    val existingPhoto: String? = null,
)

fun MemberDraft.toUser(memberId: String? = null) = User(
    memberId = memberId,
    name = "$firstName $lastName".trim(),
    gender = gender,
    dob = dob.ifBlank { null },
    anniversary = anniversary.ifBlank { null },
    email = email,
    emailId = email,
    mobile = mobile,
    whatsapp = whatsapp,
    gotra = gotra,
    comment = duty,
    perAddress = perAddress,
    perCity = perDistrict,
    perState = perState,
    workAddress = workAddress,
    workCity = workDistrict,
    workState = workState,
    profileImage = photoBase64,
)

fun User.toDraft() = MemberDraft(
    firstName = name.orEmpty(),
    gender = gender?.lowercase()?.takeIf { it == "female" } ?: "male",
    dob = dob.orEmpty(),
    anniversary = anniversary.orEmpty(),
    email = emailId?.takeIf { it.isNotBlank() } ?: email.orEmpty(),
    mobile = mobile.orEmpty(),
    whatsapp = whatsapp.orEmpty(),
    gotra = gotra?.takeIf { it.isNotBlank() } ?: gotraName.orEmpty(),
    duty = comment.orEmpty(),
    perAddress = perAddress.orEmpty(),
    perDistrict = displayCity,
    perState = displayPermState,
    workAddress = workAddress.orEmpty(),
    workDistrict = displayWorkCity,
    workState = displayWorkState,
    existingPhoto = profileImage,
)

/** Age in years from an ISO (yyyy-MM-dd) date, or null if it can't be parsed. */
fun ageFrom(dob: String?): String? = try {
    dob?.takeIf { it.isNotBlank() }?.let {
        val d = LocalDate.parse(it.take(10))
        java.time.Period.between(d, LocalDate.now()).years.toString()
    }
} catch (_: DateTimeParseException) { null }

/** Downscale to max 1024px and return base64 JPEG (keeps uploads small). */
suspend fun encodeImage(ctx: Context, uri: Uri, maxSide: Int = 1024): String? = withContext(Dispatchers.IO) {
    runCatching {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        ctx.contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / (sample * 2) >= maxSide) sample *= 2
        val opts = BitmapFactory.Options().apply { inSampleSize = sample }
        val bmp = ctx.contentResolver.openInputStream(uri)?.use { BitmapFactory.decodeStream(it, null, opts) }
            ?: return@runCatching null
        val out = ByteArrayOutputStream()
        bmp.compress(Bitmap.CompressFormat.JPEG, 85, out)
        Base64.encodeToString(out.toByteArray(), Base64.NO_WRAP)
    }.getOrNull()
}
