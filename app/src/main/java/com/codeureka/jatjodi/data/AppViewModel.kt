package com.codeureka.jatjodi.data

import android.app.Application
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.launch

/** Each action returns null on success or a user-facing error message. */
class AppViewModel(app: Application) : AndroidViewModel(app) {
    private val api = ApiClient.service
    val session = Session(app)

    var loggedIn by mutableStateOf(session.isLoggedIn); private set
    var members by mutableStateOf<List<User>>(emptyList()); private set
    var loadingList by mutableStateOf(false); private set
    var listError by mutableStateOf<String?>(null); private set

    private suspend inline fun <T> guarded(block: () -> T): Pair<T?, String?> = try {
        block() to null
    } catch (e: CancellationException) { throw e
    } catch (e: Exception) { null to (e.message?.takeIf { it.isNotBlank() } ?: "Something went wrong") }

    suspend fun login(email: String, password: String): String? {
        val (res, err) = guarded { api.login(LoginBody(email = email.trim(), password = password)) }
        if (err != null) return err
        val user = res?.userDetails?.firstOrNull()
        if (res?.status.isTrue() && user?.memberId != null) {
            session.save(user.memberId, user.name.orEmpty()); loggedIn = true
            return null
        }
        return res?.message ?: "Invalid login"
    }

    suspend fun register(draft: MemberDraft): String? {
        val (res, err) = guarded { api.register(draft.toUser()) }
        if (err != null) return err
        return if (res?.status.isTrue()) null else res?.message ?: "Registration failed"
    }

    suspend fun loadProfile(memberId: String): Pair<User?, String?> {
        val (res, err) = guarded { api.profile(ProfileRequest(memberId)) }
        if (err != null) return null to err
        val user = res?.profile?.firstOrNull()
        return if (user != null) user to null else null to (res?.message ?: "Profile not found")
    }

    suspend fun updateProfile(draft: MemberDraft): String? {
        val (res, err) = guarded { api.update(draft.toUser(session.memberId)) }
        if (err != null) return err
        return if (res?.status.isTrue()) null else res?.message ?: "Update failed"
    }

    suspend fun changePassword(newPassword: String): String? {
        val (res, err) = guarded {
            api.changePassword(ChangePasswordModel(session.memberId, newPassword, newPassword))
        }
        if (err != null) return err
        return if (res?.status.isTrue()) null else res?.message ?: "Could not change password"
    }

    fun refreshMembers() {
        viewModelScope.launch {
            loadingList = true; listError = null
            val (res, err) = guarded { api.members() }
            if (err != null) listError = err
            else if (res?.status.isTrue()) members = res?.members.orEmpty()
            else listError = res?.message ?: "No members found"
            loadingList = false
        }
    }

    fun logout() { session.clear(); members = emptyList(); loggedIn = false }
}
