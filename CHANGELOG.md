# Changelog

All notable changes to this project will be documented in this file.

## [1.5.0] - 2026-11-30

### Added

- iOS: HealthKit query timeout reports now include the page size, sync progress, query-slot usage and app state, so a slow sync can be diagnosed from the dashboard.

### Changed

- Updated the `Sahha` iOS SDK dependency to `1.5.0`.
- Updated the `ai.sahha.android:sahha-api` Android SDK dependency to `1.5.0`.
- `getDemographic` now resolves without a `demographic` when the profile has none stored, on both platforms. It used to reject, so apps that relied on catching that rejection should check `response.demographic` instead. Errors from the Sahha SDK still reject.
- Deprecated `SahhaDemographic.age`. It has never been sent to Sahha on either platform; send `birthDate` instead. It will be removed in the next major release.
- iOS: HealthKit sync runs at most four queries at once across all sensors, and device lock and unlock events upload at high priority, alongside health data.
- Android: diagnostic reports are queued and sent when the network is available, and only one sync cycle runs at a time.

### Fixed

- Android: `postDemographic` no longer sends the string `"null"` as the gender or birth date when a field is passed as `null`.
- Android: `configure` falls back to the SDK's default notification title, text and icon for any `notificationSettings` field left unset, instead of placeholder text and no icon.
- iOS: a health data type no longer stops collecting for good after a large deletion in Apple Health.
- iOS: a sensor whose HealthKit query keeps timing out fetches smaller pages and keeps making progress, and the app is no longer terminated when a background sync or upload outlasts its background time.
- iOS: on iOS 27, a permission request made straight after another one is answered (for example two `enableSensors` calls in a row for new sensors) now shows its Health sheet and completes, instead of failing after two minutes.
- iOS: data collected on a background wake is uploaded once, data queued as an upload finishes is sent straight away, and failed uploads no longer leave duplicate copies in the retry queue.
- iOS: a profile with no demographic stored now gets its gender and birth date filled in from Apple Health, where the user has allowed it.
- Android: out-of-memory crashes with a large Health Connect backlog; data is read and uploaded page by page, and an interrupted first sync resumes where it stopped.
- Android: a failing upload batch is tried once per sync cycle instead of up to 100 times, and Health Connect records are no longer lost when a sync is stopped or the app is killed mid-sync.
- Android: `getStats` no longer returns 0 for the average resting heart rate, and `gender` is accepted in any letter case.
- Android: signing out clears every copy of the sign-in and waits for a running sync to finish, so nothing is sent or written for the old profile afterwards.
- Android: the sync on device boot no longer runs while signed out or with no sensors enabled, and a sync requested while an earlier one was waiting to retry runs straight away.

## [1.4.0] - 2026-08-27

### Added

- iOS: silent sensor-pipeline failures now post errors to Sahha telemetry, with in-process de-duplication.
- Android: skipped unreadable Health Connect records are now reported to Sahha error telemetry, so affected devices are visible without device logs.

### Changed

- Updated the `Sahha` iOS SDK dependency to `1.4.0`, now sourced from [`sahha-ai/sahha-ios`](https://github.com/sahha-ai/sahha-ios) (the `sahha-ai/sahha-swift` repository is deprecated).
- Updated the `ai.sahha.android:sahha-api` Android SDK dependency to `1.4.0`.
- **Breaking:** `SahhaBiomarkerCategory` now contains exactly the six documented biomarker categories (`activity`, `body`, `engagement`, `nutrition`, `sleep`, `vitals`). Removed `characteristic` and `reproductive`, which never returned biomarker data.
- **Breaking:** renamed `SahhaBiomarkerType.activity_mid_intensity_duration` to `activity_medium_intensity_duration`, matching the server vocabulary — the old name always returned no data.
- **Breaking:** removed the menstrual biomarker types (`menstrual_cycle_length`, `menstrual_cycle_start_date`, `menstrual_cycle_end_date`, `menstrual_phase`, `menstrual_phase_start_date`, `menstrual_phase_end_date`, `menstrual_phase_length`) from `SahhaBiomarkerType`.
- Deprecated `getStats` and `getSamples` — use `getBiomarkers` to read server-processed biomarkers instead. Their results are now labeled with the same `logType` vocabulary used for uploaded data: heart rate types report `heart`, blood pressure/glucose report `blood`, oxygen/VO2 max/respiratory rate report `oxygen`, temperature types report `temperature`, and energy/daylight types report `energy`. `vitals` no longer appears.
- iOS: `deauthenticate` now performs a complete, idempotent purge of the stored session.

### Fixed

- `getSensorStatus` and `enableSensors` now resolve with the documented numeric `SahhaSensorStatus` on both platforms — previously the status arrived as an enum-name string (`"pending"` on iOS, `"PENDING"` on Android) instead of the numeric value declared by the TypeScript enum. `enableSensors` also resolves with the status reported by the native callback instead of making a second status query.
- iOS: `enableSensors` can no longer hang indefinitely without invoking its callback — the native authorization request times out, and concurrent requests are serialized.
- iOS: hardened startup and authentication — `isAuthenticated` reads the persisted session directly from launch, auth-gated calls wait for configuration instead of failing when invoked early, offline launches finish bring-up automatically once connectivity returns, and profile token refresh handles expiry, retry, and rotation races reliably.
- iOS: sensor sets with no HealthKit-backed types (such as `device_lock` alone, or Android-only sensors) no longer make permission requests fail — requesting permissions succeeds as a no-op and sensor status reports correctly through the normal lifecycle.
- iOS: query anchors survive sensor renames so upgrades don't drop or re-ingest data, and anchored HealthKit queries time out cooperatively instead of wedging.
- iOS: corrected the development environment base URL.
- Android: eliminated phantom step spikes caused by step-counter regressions and implausible jumps; reboots are detected reliably, and steps recorded during collection outages are recovered.
- Android: Health Connect reads now step around records the client library cannot parse instead of dropping the surrounding data, and an interrupted read no longer advances the sync marker past unread data.
- Android: `getSamples` for steps no longer returns empty or partial results after background sync has run, and queries no longer interfere with upload de-duplication.
- Android: device-lock events are now stamped with the correct phone form factor.

## [1.3.9] - 2026-06-17

### Added

- 93 new `SahhaSensor` types matching the native 1.3.9 SDKs: 39 nutrition, 15 reproductive, and 39 symptom sensors.

### Changed

- Updated the `Sahha` iOS SDK dependency to `1.3.9`.
- Updated the `sahha-android` (`ai.sahha.android:sahha-api`) Android SDK dependency to `1.3.9`.
- Removed the `energy_consumed` sensor from `SahhaSensor` (removed from the native SDK; superseded by `energy_intake`).

### Fixed

- _None._
