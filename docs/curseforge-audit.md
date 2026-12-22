# CurseForge UI updates

Every change made on CurseForge's author pages through the browser (wow-mod-seo, references/curseforge-ui.md).

## 2026-12-22: new project, gallery, description (project 1893264)

- Plan: https://claude.ai/artifact/5gT6yGzcHRf8BTzf9zz27u, rows 1.1-1.8, 2.1-2.5, 3.1
- Approved: all 14 rows ticked, Proceed recorded 2026-12-22T01:18:49Z
- Backup: none needed (new project, nothing to overwrite)
- Done:
  - 1.1 World of Warcraft, Addons
  - 1.2 created as "Addon Mender", slug `addon-mender` (read back), renamed to "Addon Mender: Fixes for Your
    Addons" in General settings; slug unchanged after reload
  - 1.3 summary, 1.4 logo (crop stretched to the whole square), 1.5 Development Tools + Chat & Communication,
    Miscellaneous, 1.6 Allow Comments on, 1.8 MIT, Allow distribution to 3rd party: read back after reload
  - 1.7 description pasted (Markdown, one line per paragraph), compared line by line before Create
  - 2.1-2.4 four images uploaded in order, titles and descriptions set, settings.png featured; read back from
    the server
  - 2.5 description re-saved with the four CurseForge image URLs (docs/cf-images.json); CurseForge stores it
    as HTML; words, 4 links, 4 images, 9 sections match the approved text
  - Surprise, no harm: the gallery's edit dialog stayed open over the Description tab, so the first Save
    click landed on it; nothing changed (captions re-read from the server), Cancel closed it, Save then worked
  - 3.1 pending: the repo secret CF_API_KEY is not set yet
- Validation: (to come)
