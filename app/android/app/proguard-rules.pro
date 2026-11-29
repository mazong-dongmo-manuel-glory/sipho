# SafetyNet is excluded from the release AAB. The App Check plugin still
# references those classes for the unused safetyNet provider.
-dontwarn com.google.android.gms.safetynet.**
-dontwarn com.google.firebase.appcheck.safetynet.**
