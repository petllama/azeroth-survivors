# The CurseForge listing

Project: **Scourge Survivors**, id `1838199` (also in `project-id`), slug `scourge-survivors`
(https://www.curseforge.com/wow/addons/scourge-survivors once approved; edit at
https://authors.curseforge.com/#/projects/1838199).

"Azeroth Survivors" (and "Azeroth Survivor") were already taken on CurseForge, so the game was renamed
Scourge Survivors in 0.6.3. Only the displayed name changed: the folder `AzerothSurvivors`, the TOC file name,
`AzerothSurvivorsDB`, `AzerothSurvivorsAPI`, the guild addon-message prefix and `/azs` keep the old name, so
existing players keep their progress (`/scourge` was added). The GitHub repo is still `petllama/azeroth-survivors`.

## Uploading a version

**Automatic:** publishing a GitHub release (`gh release create vX ... --latest`, or publishing a draft) runs
`.github/workflows/curseforge.yml`, which uploads that release's zip with its notes as the changelog. Repo secret
`CF_API_TOKEN` (CurseForge token "scourge-survivors CI"; local copy `~/.config/curseforge/token`, 600), repo
variable `CF_PROJECT_ID=1838199` (unset it to pause). Re-upload or check:
`gh workflow run curseforge.yml -f tag=vX [-f dry_run=true]`. Keep the hidden class out of release notes: they
become the CurseForge changelog.

By hand, if the workflow can't be used:

- **Web:** Files > Add File, choose `dist/AzerothSurvivors-<version>.zip`, display name
  `Scourge Survivors <version>`, game version **WoW Forever 1.60.1** (type `1.60.1` in the box: the list also has
  retail 12.x entries), Release, short changelog.
- **Script:** `tools/publish_curseforge.py dist/AzerothSurvivors-<version>.zip <version>` (changelog = the GitHub
  release notes, Polestar as an optional dependency). Needs a CurseForge API token in `CF_API_TOKEN` or
  `~/.config/curseforge/token` (authors.curseforge.com > API tokens); add `--dry-run` to check first.

Uploaded files sit "Under Review" before they appear.

## Listing assets

| File | Use |
|---|---|
| `description.md` | Project description (Markdown). Images must be under 850 px wide (we use 836 px) |
| `media/*.png` | The description's images, loaded from `main` on GitHub (repo must stay public) |
| `gallery/*.png` | The gallery (uploaded in file order via Media > Add media > Upload or Drag Image). Drawn like the addon by `~/Videos/azeroth-survivors-intro/listing_shots.py`, not in-game captures: re-run it after any visible UI change and re-upload changed pictures |
| `images/logo-400.png` | Project logo (the addon's own art); `logo-1024.png` the large copy |

Settings: main category Minigames, also Miscellaneous; comments on; MIT; third-party distribution allowed.
No download links to GitHub releases in the description (CurseForge rule); link the source and issues only.
Keep the hidden class out of the description and changelogs.
