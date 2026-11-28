package com.codeureka.jatjodi.ui

import android.content.Intent
import android.net.Uri
import android.widget.Toast
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.unit.dp
import com.codeureka.jatjodi.data.*
import kotlinx.coroutines.launch

// ───────────────────────── Login ─────────────────────────
@Composable
fun LoginScreen(vm: AppViewModel, onRegister: () -> Unit, onLoggedIn: () -> Unit) {
    var user by remember { mutableStateOf("") }
    var pass by remember { mutableStateOf("") }
    var showPass by remember { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf<String?>(null) }
    val scope = rememberCoroutineScope()

    AppScaffold("DhartiPutra") { pad ->
        Column(
            Modifier.padding(pad).padding(24.dp).fillMaxSize().verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(16.dp, Alignment.CenterVertically),
        ) {
            Text("Welcome", style = MaterialTheme.typography.headlineMedium)
            Field("Email / username", user, { user = it }, KeyboardType.Email)
            OutlinedTextField(
                value = pass, onValueChange = { pass = it }, label = { Text("Password") }, singleLine = true,
                modifier = Modifier.fillMaxWidth(),
                visualTransformation = if (showPass) VisualTransformation.None else PasswordVisualTransformation(),
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password),
                trailingIcon = {
                    IconButton({ showPass = !showPass }) {
                        Icon(if (showPass) Icons.Filled.VisibilityOff else Icons.Filled.Visibility, "Show password")
                    }
                },
            )
            error?.let { Text(it, color = MaterialTheme.colorScheme.error) }
            Button(
                onClick = {
                    if (user.isBlank() || pass.isBlank()) { error = "Enter your email and password"; return@Button }
                    scope.launch {
                        busy = true; error = null
                        error = vm.login(user, pass)
                        busy = false
                        if (error == null) onLoggedIn()
                    }
                },
                enabled = !busy, modifier = Modifier.fillMaxWidth(),
            ) { if (busy) CircularProgressIndicator(Modifier.size(20.dp), strokeWidth = 2.dp) else Text("Login") }
            OutlinedButton(onRegister, Modifier.fillMaxWidth()) { Text("Register") }
        }
    }
}

// ───────────────────────── Register ─────────────────────────
@Composable
fun RegisterScreen(vm: AppViewModel, onBack: () -> Unit) {
    var draft by remember { mutableStateOf(MemberDraft()) }
    var agree by remember { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()

    AppScaffold("Register", onBack) { pad ->
        Column(
            Modifier.padding(pad).padding(16.dp).fillMaxSize().verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            MemberForm(draft, { draft = it }, splitName = true)
            Row(verticalAlignment = Alignment.CenterVertically) {
                Checkbox(agree, { agree = it }); Text("I agree to the Terms and Conditions")
            }
            Button(
                onClick = {
                    val err = validate(draft) ?: if (!agree) "Please accept the Terms and Conditions" else null
                    if (err != null) { Toast.makeText(ctx, err, Toast.LENGTH_SHORT).show(); return@Button }
                    scope.launch {
                        busy = true
                        val e = vm.register(draft)
                        busy = false
                        if (e == null) {
                            Toast.makeText(ctx, "Registered successfully", Toast.LENGTH_LONG).show(); onBack()
                        } else Toast.makeText(ctx, e, Toast.LENGTH_LONG).show()
                    }
                },
                enabled = !busy, modifier = Modifier.fillMaxWidth(),
            ) { if (busy) CircularProgressIndicator(Modifier.size(20.dp), strokeWidth = 2.dp) else Text("Submit") }
        }
    }
}

// ───────────────────────── Member list ─────────────────────────
private enum class Column2(val label: String) { Name("Name"), City("City"), Mobile("Mobile"), Age("Age") }

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ListScreen(
    vm: AppViewModel, onOpen: (String) -> Unit, onSettings: () -> Unit,
    onEditMine: () -> Unit, onLogout: () -> Unit,
) {
    var query by remember { mutableStateOf("") }
    var searching by remember { mutableStateOf(false) }
    var column by remember { mutableStateOf(Column2.Name) }
    var menu by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) { if (vm.members.isEmpty()) vm.refreshMembers() }

    val shown = remember(vm.members, query, column) {
        if (query.isBlank()) vm.members else vm.members.filter {
            val hay = when (column) {
                Column2.Name -> it.name; Column2.City -> it.displayCity
                Column2.Mobile -> it.mobile; Column2.Age -> it.age ?: ageFrom(it.dob)
            }.orEmpty()
            hay.contains(query.trim(), ignoreCase = true)
        }
    }

    AppScaffold("Members", actions = {
        IconButton({ searching = !searching; if (!searching) query = "" }) { Icon(Icons.Filled.Search, "Search") }
        IconButton({ menu = true }) { Icon(Icons.Filled.MoreVert, "Menu") }
        DropdownMenu(menu, { menu = false }) {
            DropdownMenuItem({ Text("My profile") }, { menu = false; onEditMine() })
            DropdownMenuItem({ Text("Settings") }, { menu = false; onSettings() })
            DropdownMenuItem({ Text("Logout") }, { menu = false; onLogout() })
        }
    }) { pad ->
        Column(Modifier.padding(pad)) {
            if (searching) {
                OutlinedTextField(
                    query, { query = it }, singleLine = true, label = { Text("Search by ${column.label.lowercase()}") },
                    modifier = Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 8.dp),
                )
                Row(Modifier.padding(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Column2.entries.forEach { c ->
                        FilterChip(column == c, { column = c }, { Text(c.label) })
                    }
                }
            }
            PullToRefreshBox(isRefreshing = vm.loadingList, onRefresh = vm::refreshMembers, modifier = Modifier.fillMaxSize()) {
                if (shown.isEmpty() && !vm.loadingList) {
                    Box(Modifier.fillMaxSize(), Alignment.Center) {
                        Text(vm.listError ?: "No members found", Modifier.padding(24.dp))
                    }
                } else LazyColumn(Modifier.fillMaxSize()) {
                    items(shown, key = { it.memberId ?: it.userId ?: it.hashCode().toString() }) { u ->
                        ListItem(
                            leadingContent = { Avatar(u.profileImage, 48.dp) },
                            headlineContent = { Text(u.name.orEmpty()) },
                            supportingContent = {
                                Text(listOf(u.displayCity, (u.age ?: ageFrom(u.dob))?.let { "$it yrs" }.orEmpty(), u.mobile.orEmpty())
                                    .filter { it.isNotBlank() }.joinToString(" • "))
                            },
                            modifier = Modifier.clickable(enabled = u.memberId != null) { onOpen(u.memberId!!) },
                        )
                        HorizontalDivider()
                    }
                }
            }
        }
    }
}

// ───────────────────────── Details ─────────────────────────
@Composable
fun DetailsScreen(vm: AppViewModel, memberId: String, onBack: () -> Unit) {
    var user by remember { mutableStateOf<User?>(null) }
    var error by remember { mutableStateOf<String?>(null) }
    val ctx = LocalContext.current

    LaunchedEffect(memberId) {
        val (u, e) = vm.loadProfile(memberId); user = u; error = e
    }

    AppScaffold(user?.name ?: "Member", onBack) { pad ->
        val u = user
        when {
            u != null -> Column(
                Modifier.padding(pad).padding(16.dp).fillMaxSize().verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(8.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
            ) {
                Avatar(u.profileImage, 120.dp)
                Text(u.name.orEmpty(), style = MaterialTheme.typography.headlineSmall)
                if (!u.mobile.isNullOrBlank()) FilledTonalButton({
                    ctx.startActivity(Intent(Intent.ACTION_DIAL, Uri.parse("tel:${u.mobile}")))
                }) { Icon(Icons.Filled.Call, null); Spacer(Modifier.width(8.dp)); Text("Call ${u.mobile}") }
                Card(Modifier.fillMaxWidth()) {
                    Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        Info("Age", u.age ?: ageFrom(u.dob)); Info("Gender", u.gender)
                        Info("Date of birth", u.dob); Info("Anniversary", u.anniversary)
                        Info("Gotra", u.gotra?.takeIf { it.isNotBlank() } ?: u.gotraName)
                        Info("Duty details", u.comment)
                        Info("Email", u.emailId?.takeIf { it.isNotBlank() } ?: u.email)
                        Info("Mobile", u.mobile); Info("WhatsApp", u.whatsapp)
                        Info("Permanent address", listOf(u.perAddress.orEmpty(), u.displayCity, u.displayPermState)
                            .filter { it.isNotBlank() }.joinToString(", "))
                        Info("Work address", listOf(u.workAddress.orEmpty(), u.displayWorkCity, u.displayWorkState)
                            .filter { it.isNotBlank() }.joinToString(", "))
                    }
                }
            }
            error != null -> Box(Modifier.padding(pad).fillMaxSize(), Alignment.Center) { Text(error!!) }
            else -> Box(Modifier.padding(pad).fillMaxSize(), Alignment.Center) { CircularProgressIndicator() }
        }
    }
}

@Composable
private fun Info(label: String, value: String?) {
    if (value.isNullOrBlank()) return
    Column {
        Text(label, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.primary)
        Text(value, style = MaterialTheme.typography.bodyLarge)
    }
}

// ───────────────────────── Edit my profile ─────────────────────────
@Composable
fun EditScreen(vm: AppViewModel, onBack: () -> Unit) {
    var draft by remember { mutableStateOf<MemberDraft?>(null) }
    var error by remember { mutableStateOf<String?>(null) }
    var busy by remember { mutableStateOf(false) }
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()

    LaunchedEffect(Unit) {
        val (u, e) = vm.loadProfile(vm.session.memberId); draft = u?.toDraft(); error = e
    }

    AppScaffold("Edit profile", onBack) { pad ->
        val d = draft
        if (d == null) Box(Modifier.padding(pad).fillMaxSize(), Alignment.Center) {
            if (error != null) Text(error!!) else CircularProgressIndicator()
        } else Column(
            Modifier.padding(pad).padding(16.dp).fillMaxSize().verticalScroll(rememberScrollState()),
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            MemberForm(d, { draft = it }, splitName = false)
            Button(
                onClick = {
                    validate(d)?.let { Toast.makeText(ctx, it, Toast.LENGTH_SHORT).show(); return@Button }
                    scope.launch {
                        busy = true
                        val e = vm.updateProfile(d)
                        busy = false
                        if (e == null) {
                            Toast.makeText(ctx, "Profile updated successfully", Toast.LENGTH_SHORT).show()
                            vm.refreshMembers(); onBack()
                        } else Toast.makeText(ctx, e, Toast.LENGTH_LONG).show()
                    }
                },
                enabled = !busy, modifier = Modifier.fillMaxWidth(),
            ) { if (busy) CircularProgressIndicator(Modifier.size(20.dp), strokeWidth = 2.dp) else Text("Save") }
        }
    }
}

// ───────────────────────── Settings (change password) ─────────────────────────
@Composable
fun SettingsScreen(vm: AppViewModel, onBack: () -> Unit) {
    var newPass by remember { mutableStateOf("") }
    var confirm by remember { mutableStateOf("") }
    var show by remember { mutableStateOf(false) }
    var busy by remember { mutableStateOf(false) }
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    val vis = if (show) VisualTransformation.None else PasswordVisualTransformation()

    AppScaffold("Change Password", onBack) { pad ->
        Column(Modifier.padding(pad).padding(24.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
            OutlinedTextField(newPass, { newPass = it }, label = { Text("New Password") }, singleLine = true,
                visualTransformation = vis, modifier = Modifier.fillMaxWidth(),
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password))
            OutlinedTextField(confirm, { confirm = it }, label = { Text("Confirm Password") }, singleLine = true,
                visualTransformation = vis, modifier = Modifier.fillMaxWidth(),
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Password))
            Row(verticalAlignment = Alignment.CenterVertically) {
                Checkbox(show, { show = it }); Text("Show password")
            }
            Button(
                onClick = {
                    when {
                        newPass.isBlank() -> Toast.makeText(ctx, "Enter a new password", Toast.LENGTH_SHORT).show()
                        newPass != confirm -> Toast.makeText(ctx, "Passwords do not match", Toast.LENGTH_SHORT).show()
                        else -> scope.launch {
                            busy = true
                            val e = vm.changePassword(newPass)
                            busy = false
                            Toast.makeText(ctx, e ?: "Password changed", Toast.LENGTH_LONG).show()
                            if (e == null) onBack()
                        }
                    }
                },
                enabled = !busy, modifier = Modifier.fillMaxWidth(),
            ) { Text("Change Password") }
        }
    }
}
