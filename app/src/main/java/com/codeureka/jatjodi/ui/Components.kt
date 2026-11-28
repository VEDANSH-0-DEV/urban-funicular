package com.codeureka.jatjodi.ui

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.DateRange
import androidx.compose.material.icons.filled.Person
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import coil3.compose.AsyncImage
import com.codeureka.jatjodi.BuildConfig
import com.codeureka.jatjodi.data.MemberDraft
import com.codeureka.jatjodi.data.encodeImage
import kotlinx.coroutines.launch
import java.time.Instant
import java.time.ZoneOffset

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AppScaffold(
    title: String,
    onBack: (() -> Unit)? = null,
    actions: @Composable RowScope.() -> Unit = {},
    content: @Composable (PaddingValues) -> Unit,
) = Scaffold(
    topBar = {
        TopAppBar(
            title = { Text(title) },
            navigationIcon = {
                if (onBack != null) IconButton(onClick = onBack) {
                    Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = "Back")
                }
            },
            actions = actions,
        )
    },
    content = content,
)

@Composable
fun Avatar(profileImage: String?, size: Dp, modifier: Modifier = Modifier) {
    val url = profileImage?.takeIf { it.isNotBlank() }?.let { BuildConfig.PROFILE_IMAGE_URL + it }
    Box(
        modifier.size(size).clip(CircleShape).background(MaterialTheme.colorScheme.secondaryContainer),
        contentAlignment = Alignment.Center,
    ) {
        if (url == null) Icon(Icons.Filled.Person, null, Modifier.size(size / 2))
        else AsyncImage(model = url, contentDescription = null, contentScale = ContentScale.Crop,
            modifier = Modifier.matchParentSize())
    }
}

@Composable
fun Field(
    label: String, value: String, onChange: (String) -> Unit,
    keyboard: KeyboardType = KeyboardType.Text, singleLine: Boolean = true,
) = OutlinedTextField(
    value = value, onValueChange = onChange, label = { Text(label) },
    singleLine = singleLine, modifier = Modifier.fillMaxWidth(),
    keyboardOptions = KeyboardOptions(keyboardType = keyboard),
)

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun DateField(label: String, value: String, onChange: (String) -> Unit) {
    var show by remember { mutableStateOf(false) }
    OutlinedTextField(
        value = value, onValueChange = {}, readOnly = true, label = { Text(label) },
        trailingIcon = { IconButton(onClick = { show = true }) { Icon(Icons.Filled.DateRange, "Pick date") } },
        modifier = Modifier.fillMaxWidth(),
    )
    if (show) {
        val state = rememberDatePickerState()
        DatePickerDialog(
            onDismissRequest = { show = false },
            confirmButton = {
                TextButton(onClick = {
                    state.selectedDateMillis?.let {
                        onChange(Instant.ofEpochMilli(it).atZone(ZoneOffset.UTC).toLocalDate().toString())
                    }
                    show = false
                }) { Text("OK") }
            },
            dismissButton = { TextButton(onClick = { show = false }) { Text("Cancel") } },
        ) { DatePicker(state = state) }
    }
}

@Composable
fun SectionTitle(text: String) =
    Text(text, style = MaterialTheme.typography.titleMedium, color = MaterialTheme.colorScheme.primary,
        modifier = Modifier.padding(top = 8.dp))

/** Shared by Register and Edit. */
@Composable
fun MemberForm(draft: MemberDraft, onChange: (MemberDraft) -> Unit, splitName: Boolean) {
    val ctx = LocalContext.current
    val scope = rememberCoroutineScope()
    val current by rememberUpdatedState(draft)
    val picker = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri != null) scope.launch {
            onChange(current.copy(photoUri = uri, photoBase64 = encodeImage(ctx, uri)))
        }
    }

    Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
            if (draft.photoUri != null) {
                AsyncImage(draft.photoUri, null, contentScale = ContentScale.Crop,
                    modifier = Modifier.size(104.dp).clip(CircleShape))
            } else Avatar(draft.existingPhoto, 104.dp)
            TextButton(onClick = {
                picker.launch(PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly))
            }) { Text("Choose photo") }
        }

        SectionTitle("Personal")
        if (splitName) {
            Field("First name", draft.firstName, { onChange(draft.copy(firstName = it)) })
            Field("Last name", draft.lastName, { onChange(draft.copy(lastName = it)) })
        } else Field("Full name", draft.firstName, { onChange(draft.copy(firstName = it)) })

        Row(verticalAlignment = Alignment.CenterVertically) {
            RadioButton(draft.gender == "male", { onChange(draft.copy(gender = "male")) }); Text("Male")
            Spacer(Modifier.width(16.dp))
            RadioButton(draft.gender == "female", { onChange(draft.copy(gender = "female")) }); Text("Female")
        }
        DateField("Date of birth", draft.dob) { onChange(draft.copy(dob = it)) }
        DateField("Anniversary", draft.anniversary) { onChange(draft.copy(anniversary = it)) }
        Field("Gotra", draft.gotra, { onChange(draft.copy(gotra = it)) })
        Field("Duty details / rank", draft.duty, { onChange(draft.copy(duty = it)) })

        SectionTitle("Contact")
        Field("Email", draft.email, { onChange(draft.copy(email = it)) }, KeyboardType.Email)
        Field("Mobile", draft.mobile, { onChange(draft.copy(mobile = it)) }, KeyboardType.Phone)
        Field("WhatsApp number", draft.whatsapp, { onChange(draft.copy(whatsapp = it)) }, KeyboardType.Phone)

        SectionTitle("Permanent address")
        Field("Address", draft.perAddress, { onChange(draft.copy(perAddress = it)) }, singleLine = false)
        Field("District", draft.perDistrict, { onChange(draft.copy(perDistrict = it)) })
        Field("State", draft.perState, { onChange(draft.copy(perState = it)) })

        SectionTitle("Work address")
        Field("Address", draft.workAddress, { onChange(draft.copy(workAddress = it)) }, singleLine = false)
        Field("District", draft.workDistrict, { onChange(draft.copy(workDistrict = it)) })
        Field("State", draft.workState, { onChange(draft.copy(workState = it)) })
    }
}

/** Returns an error message or null when the draft is valid. */
fun validate(d: MemberDraft): String? = when {
    d.firstName.isBlank() -> "Name is mandatory"
    d.gotra.isBlank() -> "Gotra is mandatory"
    d.email.isNotBlank() && !android.util.Patterns.EMAIL_ADDRESS.matcher(d.email).matches() -> "Enter a valid email"
    else -> null
}
