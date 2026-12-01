# Kotlin & Android Style Guide

Kotlin for Android apps built with Jetpack Compose and coroutines. It follows the official [Kotlin coding conventions](https://kotlinlang.org/docs/coding-conventions.html). The rules marked _(learned)_ come from bugs found in a real Compose + Bluetooth/socket app. Tune this copy to your project. Lessons that only apply to one app belong in `conductor/agent-rules/technical.md`, not here.

## 1. Build and Gradle

- **DO** use the Gradle wrapper (`./gradlew`) and Kotlin DSL (`*.gradle.kts`).
- **DO** pin every version in `gradle/libs.versions.toml` and apply plugins with `alias(libs.plugins.…)`. Use the Compose BOM (`platform(libs.compose.bom)`) for Compose libraries, with no versions on the individual artifacts.
- **DO** write a comment in the version catalog explaining why a version is pinned (for example, "matches the installed SDK").
- **PREFER** versions already in the local Gradle cache and matching the installed Android SDK over the newest release. A newer library can require a newer `compileSdk` or AGP.
- **DO** set the same JVM target in `compileOptions` and in `kotlin { compilerOptions { jvmTarget } }`.
- **DO** set `minSdk` on purpose and write down why next to it (for example, "31: new Bluetooth permissions, no location permission").
- **DON'T** add a dependency for something the platform or the standard library already does.

## 2. Layout and naming

- **DO** keep the `namespace` and `applicationId` equal to the package (for example, `studio.merkurial.<app>`).
- **PREFER** one file for each role (`Store.kt`, `Protocol.kt`, `Network.kt`), with screens and widgets under `ui/`. Split a file when it holds two unrelated jobs, not when it gets long.
- **DO** follow the Kotlin naming rules: `UpperCamelCase` for types, `lowerCamelCase` for functions and properties, and `SCREAMING_SNAKE_CASE` for `const val` and top-level immutable constants.
- **DO** name `@Composable` functions that emit UI as nouns in `UpperCamelCase` (`MainScreen`, `ColourPad`).
- **DO** start each public type and function with a one-line KDoc (`/** … */`) that says what it is for in plain words. Explain *why* in comments, not *what*.

## 3. Language

- **DO** prefer `val` over `var`, and read-only collection types (`List`, `Map`) in signatures.
- **DO** model state as a `data class` and change it with `copy()`.
- **DO** use `enum class` for fixed sets of things and `sealed class` / `sealed interface` for closed sets of different shapes. Write `when` over them exhaustively, with no `else` branch.
- **DO** use `require()` / `check()` for preconditions instead of manual `throw`.
- **AVOID** `!!`. Use `?:`, `?.let`, early `return`, or a non-null type.
- **AVOID** `lateinit` outside framework entry points (`Application.onCreate`, test setup).
- **PREFER** expression bodies (`fun f() = …`) for one-expression functions.
- **PREFER** top-level functions and `object`s over classes with only static-style members.

## 4. State

- **DO** keep `MutableStateFlow` private and expose it as `StateFlow` through `asStateFlow()`. Change it with `update { }` so concurrent writers don't lose changes.
- **DO** give each piece of state exactly one owner. Screens read state and call actions; they never hold a second copy.
- **DO** record a change as done only after it has really happened (for example, after a device or server confirms it), not when it is requested. Keep "requested" and "applied" as separate state. _(learned)_
- **DO** keep persisted formats backward compatible: decoding must accept what older versions saved, or fall back to a default.

## 5. Compose

- **DO** read flows in composables with `collectAsStateWithLifecycle()`.
- **DO** use `rememberSaveable` for UI state that must survive rotation and process death, and `remember` for the rest.
- **DO** use `rememberUpdatedState` for values read inside long-lived effects or gesture handlers, so they see the latest value without restarting.
- **DO** pass state down and events up: composables take values and lambdas, not the store or the app object, wherever practical.
- **DO** use Material 3 and keep the theme in one `Theme.kt`.
- **DON'T** start coroutines or do I/O directly in a composable body. Use `LaunchedEffect` or call into the owner of the state.

## 6. Coroutines and I/O

- **DON'T** catch a bare `Exception`, `Throwable` or `IllegalStateException` around suspending code. `CancellationException` is one of them, and catching it breaks cancellation. Catch the specific types (`IOException`, `JSONException`), or rethrow `CancellationException`. _(learned)_
- **DO** remember that `Dispatchers.Main.immediate` runs a newly launched coroutine inline when called from the main thread. Clear or replace the old `Job` handle **before** launching a new worker, or the new one can be cancelled or skipped by mistake. _(learned)_
- **DO** keep blocking work (sockets, files) on `Dispatchers.IO`. Blocking reads ignore cancellation until their timeout, so set a timeout, let a new worker wait for the old one, and close the resource if it is cancelled. Run a connect that must finish or clean up in `withContext(NonCancellable)`. _(learned)_
- **DO** tie long-running work to a lifecycle (`ProcessLifecycleOwner`, `lifecycleScope`, or `viewModelScope`) and close connections when the app goes to the background.
- **DO** treat rate-limited platform APIs (BLE scans, location, network retries) as "try again later" with backoff, not as "failed".

## 7. Secrets and config

- **DO** keep keys, tokens and device IDs in gitignored `local.properties`, and reach them in code through `BuildConfig` fields set in `app/build.gradle.kts`. _(learned)_
- **DO** make the build succeed when a secret is missing. The feature then reports that it has no key instead of crashing.
- **DON'T** put a secret in a tracked file, a log line, a test, or chat.

## 8. Testing and review

- **DO** write JVM unit tests with `kotlin.test` under `app/src/test/` for pure logic: protocols, parsing, encoding, state transitions.
- **DO** copy expected values in tests from a reference (a spec document or a hand-tested script), not from the code under test. Say where they came from in the test class's KDoc.
- **DO** run `./gradlew testDebugUnitTest` (and `./gradlew assembleDebug`) before each checkpoint.
- **PREFER** keeping Android-free logic out of `Activity`/`Context` code so it can be tested on the JVM.
- **DO** review the fixes too, not only the first diff. A second review of the fixes often finds bugs the first review could not have seen. _(learned)_

## 9. Decide per project (through `/grill`, recorded as ADRs)

A small app can hold its singletons in the `Application` class and store data in `SharedPreferences`. A bigger app should decide these on purpose, before the first feature track:

- `ViewModel`s or plain state holders
- Dependency injection: manual, Hilt or Koin
- Navigation: Navigation Compose or a simple state switch
- Storage: `SharedPreferences`, DataStore or Room
- Networking: platform sockets, OkHttp/Retrofit or Ktor
- Release signing and how the app is installed

_Sources:_

- [Kotlin coding conventions](https://kotlinlang.org/docs/coding-conventions.html)
- [Android Kotlin style guide](https://developer.android.com/kotlin/style-guide)
- [Compose: state and Jetpack Compose](https://developer.android.com/develop/ui/compose/state)
- [Coroutines: cancellation and timeouts](https://kotlinlang.org/docs/cancellation-and-timeouts.html)
