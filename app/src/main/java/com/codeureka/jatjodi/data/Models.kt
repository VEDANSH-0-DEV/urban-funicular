package com.codeureka.jatjodi.data

import kotlinx.serialization.SerialName
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonPrimitive

/** The server sometimes sends true/"true"/1/"1". Treat all of them as true. */
fun JsonElement?.isTrue(): Boolean =
    (this as? JsonPrimitive)?.content?.lowercase() in setOf("true", "1")

/** Member record. JSON keys match the original app exactly. */
@Serializable
data class User(
    @SerialName("id") val userId: String? = null,
    @SerialName("member_id") val memberId: String? = null,
    val name: String? = null,
    val email: String? = null,
    @SerialName("email_id") val emailId: String? = null,
    val gender: String? = null,
    @SerialName("birth") val dob: String? = null,
    @SerialName("ani") val anniversary: String? = null,
    val mobile: String? = null,
    @SerialName("whatapp_no") val whatsapp: String? = null,   // (sic) spelling used by the server
    val gotra: String? = null,
    @SerialName("gotra_name") val gotraName: String? = null,
    val comment: String? = null,                              // "Duty details / rank"
    val city: String? = null,
    @SerialName("per_address") val perAddress: String? = null,
    @SerialName("per_city") val perCity: String? = null,
    @SerialName("per_state") val perState: String? = null,
    @SerialName("permanent_city") val permanentCity: String? = null,
    @SerialName("permanent_state") val permanentState: String? = null,
    @SerialName("work_address") val workAddress: String? = null,
    @SerialName("work_city") val workCity: String? = null,
    @SerialName("work_state") val workState: String? = null,
    @SerialName("work_city_name") val workCityName: String? = null,
    @SerialName("work_state_name") val workStateName: String? = null,
    @SerialName("profile_image") val profileImage: String? = null,
    @SerialName("member_age") val age: String? = null,
    val flag: String? = null,
    val status: JsonElement? = null,
    val message: String? = null,
)

@Serializable
data class LoginBody(
    val email: String? = null,
    val password: String? = null,
    val status: JsonElement? = null,
    val message: String? = null,
    @SerialName("user_details") val userDetails: List<User>? = null,
)

@Serializable
data class MembersResponse(
    val status: JsonElement? = null,
    val message: String? = null,
    @SerialName("member_data") val members: List<User>? = null,
)

@Serializable
data class ProfileRequest(
    @SerialName("member_id") val memberId: String,
    val status: JsonElement? = null,
    val message: String? = null,
    val profile: List<User>? = null,
)

@Serializable
data class ChangePasswordModel(
    @SerialName("member_id") val memberId: String? = null,
    val password: String? = null,
    @SerialName("new_password") val newPassword: String? = null,
    val status: JsonElement? = null,
    val message: String? = null,
)

// ---- display helpers -------------------------------------------------------
val User.displayCity get() = permanentCity?.takeIf { it.isNotBlank() } ?: perCity.orEmpty()
val User.displayWorkCity get() = workCityName?.takeIf { it.isNotBlank() } ?: workCity.orEmpty()
val User.displayPermState get() = permanentState?.takeIf { it.isNotBlank() } ?: perState.orEmpty()
val User.displayWorkState get() = workStateName?.takeIf { it.isNotBlank() } ?: workState.orEmpty()
