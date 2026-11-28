package com.codeureka.jatjodi.data

import com.codeureka.jatjodi.BuildConfig
import kotlinx.serialization.json.Json
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.logging.HttpLoggingInterceptor
import retrofit2.Retrofit
import retrofit2.converter.kotlinx.serialization.asConverterFactory
import retrofit2.http.Body
import retrofit2.http.GET
import retrofit2.http.POST
import java.util.concurrent.TimeUnit

/** Same endpoints the original app used. */
interface MemberApi {
    @POST("do_login") suspend fun login(@Body body: LoginBody): LoginBody
    @GET("getMemberList") suspend fun members(): MembersResponse
    @POST("profile") suspend fun profile(@Body body: ProfileRequest): ProfileRequest
    @POST("save_member") suspend fun register(@Body body: User): User
    @POST("update_member") suspend fun update(@Body body: User): User
    @POST("changePassword") suspend fun changePassword(@Body body: ChangePasswordModel): ChangePasswordModel
}

object ApiClient {
    val json = Json {
        ignoreUnknownKeys = true
        isLenient = true
        coerceInputValues = true
        explicitNulls = false
        encodeDefaults = false
    }

    private val http = OkHttpClient.Builder()
        .connectTimeout(30, TimeUnit.SECONDS)
        .readTimeout(30, TimeUnit.SECONDS)
        .writeTimeout(60, TimeUnit.SECONDS)
        .apply {
            if (BuildConfig.DEBUG) {
                addInterceptor(HttpLoggingInterceptor().apply { level = HttpLoggingInterceptor.Level.BASIC })
            }
        }
        .build()

    val service: MemberApi = Retrofit.Builder()
        .baseUrl(BuildConfig.API_BASE_URL)
        .client(http)
        .addConverterFactory(json.asConverterFactory("application/json; charset=UTF-8".toMediaType()))
        .build()
        .create(MemberApi::class.java)
}
