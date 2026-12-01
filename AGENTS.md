# Screen Text

Native macOS menu bar app: **Copy text from anything on screen.** Region capture → on-device Vision OCR → clipboard.

**Cursor:** project rules, architecture, and build notes live in [`cursor.md`](./cursor.md). Cursor loads [`.cursor/rules/`](./.cursor/rules/) automatically.

### Ponytail

Lazy-senior-dev agent rules from [DietrichGebert/ponytail](https://github.com/DietrichGebert/ponytail): [`.cursor/rules/ponytail.mdc`](./.cursor/rules/ponytail.mdc). Optional hooks + `/ponytail` levels: clone that repo and run `node ponytail/scripts/cursor-hooks.js install --project` (see upstream [INSTALL.md](https://github.com/DietrichGebert/ponytail/blob/main/INSTALL.md#cursor)). Optional review skills: `npx skills add DietrichGebert/ponytail`.

## Agent skills

### Issue tracker

Work lives under `.scratch/<feature>/` as markdown (specs + numbered issue files). See `docs/agents/issue-tracker.md`.

### Triage labels

Default five-role vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: root `GLOSSARY.md` (when present) and `docs/adr/`. See `docs/agents/domain.md`.
