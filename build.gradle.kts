// Versions are pinned to a known-good set. Android Studio's "Upgrade Assistant"
// (Tools > AGP Upgrade Assistant) can move them to the newest releases.
plugins {
    id("com.android.application") version "8.13.0" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
    id("org.jetbrains.kotlin.plugin.compose") version "2.2.20" apply false
    id("org.jetbrains.kotlin.plugin.serialization") version "2.2.20" apply false
}
