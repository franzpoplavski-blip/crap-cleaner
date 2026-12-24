# AGENTS.md

Rules for the wiki in this folder. The general rules of the project are in `..\AGENTS.md`,
including when to run the build and to add an entry to `docs\log.md`. All paths here start at the main folder of the project.

## Structure
- `docs\en\` and `docs\de\` contain the **same file names** (English).
- The source are the `.md` files. `docs\build.ps1` generates the `.html` files, overwrites them every time and deletes orphaned ones.
  It checks links, anchors, the help links of the code and that every page exists in both languages.
- Files per language:
  - `index.md`: lists every article with one sentence and "Read it if …", plus cross references and overview tables.
    Contains the placeholder `<!-- GENERATOR -->` for the command generator (module list comes from `modules\`).
  - `module-<Id>.md`: one article per module, `<Id>` = `Id` of the module file.
  - General articles: `usage`, `configuration`, `config-editor`, `projectcleaner`, `extending`
    (order in `$GeneralOrder` in build.ps1).
  - `projectcleaner.md` describes the stand-alone tool `ProjectCleaner.ps1` (not a module), structured like a module article.
- `docs\log.md`: change log (English), **not** published as HTML.
- `docs\assets\style.css`, `docs\assets\wiki.js`: shared layout, copy buttons, generator. Texts of wiki.js come from
  the `wiki.*` keys (injected by the build as `window.CC_TEXT`).
- `index.html` in the main folder only redirects to `docs\en|de\index.html` by browser language.

## Fixed anchors
Headings the code links to carry a fixed anchor `{#id}` in **both** languages (German headings still get the English id):
`configuration.md#general-options`, `projectcleaner.md#configuration`, `module-<id>.md#configuration`,
`module-temp.md#adding-your-own-folders`, `module-temp.md#placeholders-in-paths`,
`module-diskcleanup.md#recommended-exclusions`. Other anchors are generated from the heading.

## Structure of a module article (fixed order)
1. `# Name` and a one-sentence summary
2. Summary table: ID, file, factory setting, admin rights, duration, undo, analysis
3. `## What the module does` / `## Was macht das Modul`
4. `## When to use` / `## Wann nutzen` (also: when **not**)
5. `## Configuration` / `## Konfiguration {#configuration}`: JSON example and table option / default / meaning
6. `## Possible problems` / `## Mögliche Probleme`: table situation / effect, always with the row "Without admin rights"
7. `## Related articles` / `## Verwandte Artikel`: links with a short reason

## Markdown the build understands
Headings `#`–`####`, paragraphs, lists (one level only), tables, code blocks with ```, `>` as note box,
`**bold**`, `` `code` ``, links `[text](file.md#anchor)` (become .html), lines starting with `<` as raw HTML,
`{#id}` at the end of a heading as fixed anchor.
Not supported: nested lists, *italic*, images. Write a `|` inside a table cell as `\|`.
Generated anchor = heading in lower case, umlauts as ae/oe/ue/ss, everything else becomes `-`
("Adding your own folders" → `#adding-your-own-folders`).

## Incorporating new sources
- **New module** in `modules\`: create `docs\en\module-<Id>.md` and `docs\de\module-<Id>.md` following the scheme above,
  add them to the module table and the matching overview tables of both `index.md`, add references in related articles,
  add the options to both `configuration.md`. The build warns if an article is missing.
- **Code or configuration change**: find the affected articles (`Grep` for the option/module id in `docs\*\*.md`),
  update summary table, configuration table and problems in both languages. Take defaults from the code or
  `config.default.json`, do not guess.
- **External source** (Microsoft docs, user experience, test result): only take over verified facts; put them into the
  matching module article (usually "When to use" or "Possible problems"), give the link for web sources.
  Results of real runs are in `logs\`.
