# BMAD 6 → 7 migration verification

- Local BMAD setup status: version 7.2.1, current=true; shared and module scripts current, no problems. The v6 `memlog.py` was preserved in `initiative-time-tracker/archive-v6/`, rather than kept inside the v7 runtime where it made setup report stale. Retired Claude skills and seven unused legacy customization files remain in place and are reported by setup; they were not deleted.
- 46/46 source files listed in `source-target-manifest.json` are present at their destination. Of these, 18 are byte-identical; 28 contain migration changes (metadata, criteria, or updated references). Complete original files are in the pre-migration backup `.v6-v7-migration-backup-20261209-preplan/_bmad-output-before-migration/`. That backup is local and gitignored.
- BMAD ticket status: 21 stories, 21 historically done; separate window/hotkey backlog ticket also done. Epic status and original sprint status retained. All eight requirement IDs have trace coverage; `tickets.py trace` reports clean.
- Story 4.2 had no separate implementation artifact in the available original files. Its plan records criteria from the epic and the old done status; it does not invent an implementation record or baseline.
- One status warning remains: story 4.3 depends on 3.3, without a corresponding dependency on the entire third epic. This preserves the narrower source dependency instead of inventing an epic-wide gate.
- Existing historical baseline hashes are retained. The original source includes historical references to commits not necessarily present in this local Git history; no substitute commit was invented.
- Legacy BMM config paths remain installer-managed historical configuration; the v7 initiative and backlog are the active migrated locations. Historical paths in archived material remain historical.
- 14 open/in-progress retrospective actions are carried forward; all 35 original actions and the original statuses remain in the archived sprint file. Retrospectives and standalone specs are retained.
- No application code or user application data was changed; no push was performed. Verification is structural and does not assert that historical application behavior was retested.

## Cross-provider review and follow-up (2026-12-10)

- Claude identified legacy skills referring to the removed v6 runtime path. Those references now point to the preserved archived `memlog.py`; legacy skills as a whole have not been verified against v7.
- `CLAUDE.md` now identifies the installed runtime and archived v6 status; `explain-change` points to the migrated initiative.
- `tickets.py status` also reports unadopted historical runs, and the initiative is marked historically done while 14 retrospective actions remain open/in progress. These statuses do not imply fresh application verification. Archived references and installer-managed BMM paths remain historical.
- Review confirmed the legacy memlog path works, but did not test complete v6 skill compatibility. Claude Code skill precedence for colliding local v6 and global v7 names is unverified. Legacy installer manifests still describe v6 and may not reflect the installed runtime; avoid treating them as v7 evidence.
