# Google Play release checklist

- [ ] Confirm the permanent package name: `app.subtrack.subtrack`
- [ ] Back up `android/upload-keystore.jks` and `android/upload-keystore.password` securely
- [ ] Create the app as `KeepSub` in Play Console and enable Play App Signing
- [ ] Host `store/privacy-policy.html` at a public HTTPS URL
- [ ] Replace the GitHub noreply address in the privacy policy with a monitored support email
- [ ] Add the privacy-policy URL to Play Console
- [ ] Complete Data safety: no data collected or shared
- [ ] Declare that the app contains no ads
- [ ] Upload `build/app/outputs/bundle/release/app-release.aab` to Internal testing first
- [ ] Add store icon, screenshots, short description, full description, and support contact
- [ ] Test the Play-generated build on physical Android 13–16 devices
- [ ] Promote through closed testing, then production after review
