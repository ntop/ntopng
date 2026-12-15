<!-- dgc-policy-v10 -->
# Dual-Graph Context Policy

This project uses a local dual-graph MCP server for efficient context retrieval.

## MANDATORY: Always follow this order

1. **Call `graph_continue` first** — before any file exploration, grep, or code reading.

2. **If `graph_continue` returns `needs_project=true`**: call `graph_scan` with the
   current project directory (`pwd`). Do NOT ask the user.

3. **If `graph_continue` returns `skip=true`**: project has fewer than 5 files.
   Do NOT do broad or recursive exploration. Read only specific files if their names
   are mentioned, or ask the user what to work on.

4. **Read `recommended_files`** using `graph_read` — **one call per file**.
   - `graph_read` accepts a single `file` parameter (string). Call it separately for each
     recommended file. Do NOT pass an array or batch multiple files into one call.
   - `recommended_files` may contain `file::symbol` entries (e.g. `src/auth.ts::handleLogin`).
     Pass them verbatim to `graph_read(file: "src/auth.ts::handleLogin")` — it reads only
     that symbol's lines, not the full file.
   - Example: if `recommended_files` is `["src/auth.ts::handleLogin", "src/db.ts"]`,
     call `graph_read(file: "src/auth.ts::handleLogin")` and `graph_read(file: "src/db.ts")`
     as two separate calls (they can be parallel).

5. **Check `confidence` and obey the caps strictly:**
   - `confidence=high` -> Stop. Do NOT grep or explore further.
   - `confidence=medium` -> If recommended files are insufficient, call `fallback_rg`
     at most `max_supplementary_greps` time(s) with specific terms, then `graph_read`
     at most `max_supplementary_files` additional file(s). Then stop.
   - `confidence=low` -> Call `fallback_rg` at most `max_supplementary_greps` time(s),
     then `graph_read` at most `max_supplementary_files` file(s). Then stop.

## Token Usage

A `token-counter` MCP is available for tracking live token usage.

- To check how many tokens a large file or text will cost **before** reading it:
  `count_tokens({text: "<content>"})`
- To log actual usage after a task completes (if the user asks):
  `log_usage({input_tokens: <est>, output_tokens: <est>, description: "<task>"})`
- To show the user their running session cost:
  `get_session_stats()`

Live dashboard URL is printed at startup next to "Token usage".

## Rules

- Do NOT use `rg`, `grep`, or bash file exploration before calling `graph_continue`.
- Do NOT do broad/recursive exploration at any confidence level.
- `max_supplementary_greps` and `max_supplementary_files` are hard caps - never exceed them.
- Do NOT dump full chat history.
- Do NOT call `graph_retrieve` more than once per turn.
- After edits, call `graph_register_edit` with the changed files. Use `file::symbol` notation (e.g. `src/auth.ts::handleLogin`) when the edit targets a specific function, class, or hook.

## Context Store

Whenever you make a decision, identify a task, note a next step, fact, or blocker during a conversation, append it to `.dual-graph/context-store.json`.

**Entry format:**
```json
{"type": "decision|task|next|fact|blocker", "content": "one sentence max 15 words", "tags": ["topic"], "files": ["relevant/file.ts"], "date": "YYYY-MM-DD"}
```

**To append:** Read the file → add the new entry to the array → Write it back → call `graph_register_edit` on `.dual-graph/context-store.json`.

**Rules:**
- Only log things worth remembering across sessions (not every minor detail)
- `content` must be under 15 words
- `files` lists the files this decision/task relates to (can be empty)
- Log immediately when the item arises — not at session end

## Session End

When the user signals they are done (e.g. "bye", "done", "wrap up", "end session"), proactively update `CONTEXT.md` in the project root with:
- **Current Task**: one sentence on what was being worked on
- **Key Decisions**: bullet list, max 3 items
- **Next Steps**: bullet list, max 3 items

Keep `CONTEXT.md` under 20 lines total. Do NOT summarize the full conversation — only what's needed to resume next session.

## Documentation

- The user guide is VitePress Markdown in `doc/src/` (sidebar in `doc/src/.vitepress/nav.json`). Build with `cd doc/src && npm run build`: dead links fail the build.
- Layout: `ui_guide/` one page per GUI page (menu order); concepts in `basic_concepts/`, `checks_guide/`, `flows/`, `performances/`. The old `user_interface/` guide was merged into `ui_guide/` and removed: never recreate it. A moved page keeps its old URL with an entry in the `redirects` map of `nav.json` (stubs written by `doc/src/tools/redirects.mjs`).
- Images live in `doc/src/img/`. Reference them with a relative path such as `../img/nAnalyst_auth_token.png`.
- `doc/nedge/src/` holds the nEdge docs, with its own `img/` folder (47 files).
- Single source of truth for nAnalyst tool counts and editions: `doc/src/nanalyst/tools_and_licensing.md`. Other pages link to it instead of repeating the list.

## Frontend conventions (Vue pages in `pro/http_src/vue`)

- **Plain strings in code are forbidden** (see `pro/.claude/rules/code-style.md`): dictionaries/enums hold full i18n keys (`label_i18n`, `tooltip_i18n`), never texts or keys built by concatenation.
- Never write plain strings in the UI (templates, toasts, tooltips, table titles, chart messages): add every string to `scripts/locales/en.lua` (under the page namespace, e.g. `traffic_model.*`) and read it with `i18n()`. Table JSON definitions use `title_i18n`, `label_i18n`, `*_tooltip_i18n`. Dynamic values use `%{name}` placeholders, replaced in JS.
- Put all the static dictionaries and enums (ids, status/style maps, option lists, URLs, constants) together at the very beginning of the `<script setup>` block, as the single source of truth of the page. Labels are derived from i18n keys, never repeated next to the dictionary. See `page-traffic-model.vue`.
- Show results and errors of an action with the toast (`useToast().show()` from `utilities/toast-store.js`, stack mounted in `app-shell.vue`), not with inline bootstrap alert banners.


## Reuse before writing

Reuse before writing: never add a custom/from-scratch helper (JSON pretty-print, markdown, escaping,
formatting, parsing...) when the platform (`JSON.stringify`, `Intl`, ...), an installed library
(markdown-it/`renderMarkdown`, highlight.js, DOMPurify...) or an existing ntopng util already does it.
Grep the codebase and `package.json` first.

## Code style (all code, all users, all agents)

Read `pro/.claude/rules/code-style.md` before writing or reviewing any code. In short: simple and
explicit code in the style of `pro/attic/http_src/vue/page-alerts-geomap.vue`; no boilerplate; no
custom aliases/wrappers of existing functions (use `i18n(...)` directly, not `T(...)`); reuse existing
utilities/components or extend them so every page benefits; nothing hardcoded (constants, i18n keys,
standard `httpdocs/tables_config` table definitions); do not post-process in Lua/JS what the database
already returns; clean indentation, descriptive names, no dead code.

## Git commits

Never add `Co-Authored-By` (or any Claude attribution) lines to commit messages or PR descriptions.
