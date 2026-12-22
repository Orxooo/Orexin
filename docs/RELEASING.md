# Orexin releases

| Release | GitHub title and changelog heading | Git tag |
| --- | --- | --- |
| Feature | 1.3.0 · Feature name | `v1.3.0` |
| Patch or urgent fix | 1.3.1 | `v1.3.1` |
| Preview | 1.4.0 Preview 1 | `v1.4.0-preview.1` |

Use a short theme when it helps identify a feature release. Increment the patch number for every public fix. Keep historical Hotfix tags and download filenames intact. Local Dev builds use a build number and stay off GitHub Releases.

## Release notes

- Update the English changelog at `CHANGELOG.md` and all six translations in `docs/changelogs/` with the same title followed by an em dash and the release date.
- Lead with the main change in English and Simplified Chinese. Group longer lists by additions, improvements and fixes. Omit empty sections.
- Use expandable installation and upgrade instructions for each language. Name the exact ZIP and mention compatibility, signing, checksum verification and any steps needed to stop the background core.
- Include separate expandable sections for Traditional Chinese, Japanese, French, German and Spanish. Link to the [English](../CHANGELOG.md) and [Simplified Chinese](changelogs/zh-Hans.md) changelogs using absolute GitHub URLs in the release body.

## Publication

Check the app version and channel inside the ZIP against the tag. Attach the Apple Silicon ZIP and `SHA256SUMS.txt`. Mark previews as pre-releases and reserve Latest for the newest stable version. Publish only with user authorization.
