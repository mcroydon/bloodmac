This is a Blood workspace. `pkg/macplus` is the capability-free compact-machine core;
`app` owns the CLI, native UI, file access and platform integration.
Run Blood commands sequentially from the root. Build with `sh scripts/build.sh`.
Never stage ROMs, disk images, test captures, fixture payloads or generated binaries.
The one reviewed README screenshot is allowlisted by digest in `scripts/source.py`.
Keep private inputs outside the checkout or under ignored `media/`.
Review provenance before adding any new source to `scripts/source.py`.
Run `blood guide` for syntax/laws, `blood guide std` for typed stdlib signatures, and `blood guide list` for all topics.
Run `blood check` and `blood test` after edits (both auto-sync disk).
