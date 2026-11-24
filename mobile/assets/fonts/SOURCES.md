# Bundled fonts

The app draws every screen with the fonts in this folder. Nothing is
downloaded at run time (student_app #1, item 8): a student who installs the
app on a weak network, or offline, sees the same letters as everyone else.

The families and weights are the rvm-ds@1 design system's (student_app
#102). All four are free fonts under the SIL Open Font License 1.1 and are
published on Google Fonts. Each folder keeps the licence (`OFL.txt`) next to
the font files, as the licence requires, and the app shows the same text on
its licence page (`lib/theme/font_licenses.dart`).

| Family | Used for | Files |
| --- | --- | --- |
| Outfit | Headings and big numbers (`StudentFonts.display`) | Medium 500, SemiBold 600 |
| Inter | Body text, buttons, labels: every other English word and digit (`StudentFonts.sans`) | Regular 400, Medium 500, SemiBold 600, Bold 700, ExtraBold 800 |
| JetBrainsMono | Numbers that must line up and technical values: request ids, versions, hosts (`StudentFonts.mono`) | Medium 500, Bold 700 |
| NotoSansDevanagari | Hindi. The other three have no Devanagari (and Outfit and JetBrains Mono no rupee sign), so the theme lists it as the fallback of every style (`lib/theme/student_theme.dart`) | Medium 500, SemiBold 600, Bold 700 |

Only the weights the design system names are bundled, to keep the APK
small. The static files were taken as published, not converted or subset.

## Why the files do not come from the google/fonts repository itself

The google/fonts repository ships Outfit, Inter and JetBrains Mono (and Noto
Sans Devanagari) as variable fonts only: `ofl/outfit/Outfit[wght].ttf`,
`ofl/inter/Inter[opsz,wght].ttf`, `ofl/jetbrainsmono/JetBrainsMono[wght].ttf`
at commit `3b9b6a212b8e01ce7e62b85469d1545f1dac60e0`. Flutter draws a
variable font at its default weight unless every style also sets
`fontVariations`, so a `FontWeight` alone would not change the letters.
Each family's `METADATA.pb` in google/fonts names the upstream repository
and commit Google Fonts builds from; the static files below come from that
same upstream, at that commit (Outfit, JetBrains Mono) or from the release
with the same font version number (Inter: Google Fonts and these files are
both "Version 4.001"). Inter's builds differ: these static files say
`Version 4.001;git-9221beed3`, google/fonts' variable file
`Version 4.001;git-66647c0bb`, the commit its METADATA.pb pins.

- https://github.com/google/fonts/blob/3b9b6a212b8e01ce7e62b85469d1545f1dac60e0/ofl/outfit/METADATA.pb
  (Outfitio/Outfit-Fonts at `902773808eb372f70fb34e8946dd1ffe604efc79`)
- https://github.com/google/fonts/blob/3b9b6a212b8e01ce7e62b85469d1545f1dac60e0/ofl/inter/METADATA.pb
  (rsms/inter at `66647c0bbbe41a850d79d9c76fb13add3378940f`, Version 4.001)
- https://github.com/google/fonts/blob/3b9b6a212b8e01ce7e62b85469d1545f1dac60e0/ofl/jetbrainsmono/METADATA.pb
  (JetBrains/JetBrainsMono at `19371302b95d218af43299bce79ddbddd0bc364d`)

## Where each file comes from

| File | Source | Pinned to | SHA-256 |
| --- | --- | --- | --- |
| `Outfit/Outfit-Medium.ttf` | https://github.com/Outfitio/Outfit-Fonts/blob/902773808eb372f70fb34e8946dd1ffe604efc79/fonts/ttf/Outfit-Medium.ttf | commit `90277380` (Version 1.100) | `dc8d9212fc57556a55d01e863071f727cd6264b748e28885d853807aeb186142` |
| `Outfit/Outfit-SemiBold.ttf` | https://github.com/Outfitio/Outfit-Fonts/blob/902773808eb372f70fb34e8946dd1ffe604efc79/fonts/ttf/Outfit-SemiBold.ttf | commit `90277380` | `bf2e1d2a6ec2a67952e8b36edd2b2bb9f340c0cdd10b0ad5145b4dbbc1339608` |
| `Outfit/OFL.txt` | https://github.com/Outfitio/Outfit-Fonts/blob/902773808eb372f70fb34e8946dd1ffe604efc79/OFL.txt | commit `90277380` | `c676351bf8576b9aba743cd5eaa8c0e7ee0d51f805d720447b4df4ddb6a2e416` |
| `Inter/Inter-Regular.ttf` | https://github.com/rsms/inter/releases/download/v4.1/Inter-4.1.zip, `extras/ttf/` | release `v4.1` (Version 4.001, build `git-9221beed3`; google/fonts' variable file is build `git-66647c0bb`) | `40d692fce188e4471e2b3cba937be967878f631ad3ebbbdcd587687c7ebe0c82` |
| `Inter/Inter-Medium.ttf` | same release zip, `extras/ttf/` | release `v4.1` | `97ad806f526e41546d46365bb3a393145f75b7b1568913db74549ad8b8dba872` |
| `Inter/Inter-SemiBold.ttf` | same release zip, `extras/ttf/` | release `v4.1` | `78a843fade9d4612a5567302fb595b56976eb5fcebf4fea5a5912d638bafcde3` |
| `Inter/Inter-Bold.ttf` | same release zip, `extras/ttf/` | release `v4.1` | `288316099b1e0a47a4716d159098005eef7c0066921f34e3200393dbdb01947f` |
| `Inter/Inter-ExtraBold.ttf` | same release zip, `extras/ttf/` | release `v4.1` | `e6756ad5690b77606aa62249a7b420d9902d45cae4b0048a24911fd4324b0a22` |
| `Inter/OFL.txt` | same release zip, `LICENSE.txt` (the OFL 1.1 text, renamed to match the other folders) | release `v4.1` | `262481e844521b326f5ecd053e59b98c8b2da78c8ee1bdbb6e8174305e54935a` |
| `JetBrainsMono/JetBrainsMono-Medium.ttf` | https://github.com/JetBrains/JetBrainsMono/blob/19371302b95d218af43299bce79ddbddd0bc364d/fonts/ttf/JetBrainsMono-Medium.ttf | commit `19371302` (Version 2.305) | `d16e6dc99672734698d629705f617c79f6eb6040f5113efe3a145204dc988109` |
| `JetBrainsMono/JetBrainsMono-Bold.ttf` | https://github.com/JetBrains/JetBrainsMono/blob/19371302b95d218af43299bce79ddbddd0bc364d/fonts/ttf/JetBrainsMono-Bold.ttf | commit `19371302` | `d22c4f3821d725eb01210d278d95dfcfcaadc34699a06658d47c8a5cc5830ada` |
| `JetBrainsMono/OFL.txt` | https://github.com/JetBrains/JetBrainsMono/blob/19371302b95d218af43299bce79ddbddd0bc364d/OFL.txt | commit `19371302` | `a76abf002c49097d146e86740a3105a5d00450b1592e820a1109a8c5680cd697` |
| `NotoSansDevanagari/NotoSansDevanagari-Medium.ttf` | https://github.com/notofonts/devanagari/releases/download/NotoSansDevanagari-v2.007/NotoSansDevanagari-v2.007.zip, `NotoSansDevanagari/unhinted/ttf/` | release `NotoSansDevanagari-v2.007` | `bf141458ba69442b40126ec3ae083289dd3ca54bae43d5cbc6e27a59a8cfdc44` |
| `NotoSansDevanagari/NotoSansDevanagari-SemiBold.ttf` | same release zip, `NotoSansDevanagari/unhinted/ttf/` | release `NotoSansDevanagari-v2.007` | `efaa7d3f82ef6898e3fa79101f0d2b5ab9a25554296044123b402b7b571311b9` |
| `NotoSansDevanagari/NotoSansDevanagari-Bold.ttf` | same release zip, `NotoSansDevanagari/unhinted/ttf/` | release `NotoSansDevanagari-v2.007` | `ff2f76a23aad41e0608c2d7dbc4bacd247ff3bec78f0ec2a8fb106b561636e58` |
| `NotoSansDevanagari/OFL.txt` | same release zip, `OFL.txt` | release `NotoSansDevanagari-v2.007` | `a216f6f8d85c7228093e0ee5e258d9d377e6671f68acb4db1930b29583d0f331` |

The Inter release zip itself (`Inter-4.1.zip`, 33,707,794 bytes) has SHA-256
`9883fdd4a49d4fb66bd8177ba6625ef9a64aa45899767dde3d36aa425756b11e`.

JetBrains Mono's files give their own weights as 436 (Medium) and 558
(Bold), not 500 and 700. Flutter matches a weight the way CSS does, so a
style asking for 500 gets Medium and one asking for 700 gets Bold.

To check a file: `sha256sum assets/fonts/<Family>/<file>` must print the
value above.
