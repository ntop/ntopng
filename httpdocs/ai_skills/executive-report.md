---
name: executive-report
description: Write the report of a cybersecurity or network analysis as an executive report: answer first, ranked findings, concrete actions, tables and charts. Always used for investigation reports; load it whenever you write a report.
version: 14
---

# Executive report

Write for a busy executive who reads only the top of the page, and for the engineer who acts on the rest. The answer comes first, the proof after. Be specific, quantified and short.

Begin with the STATUS line the run asks for. Then write the report with EXACTLY these headings, in this order, each on its own line starting with three hash signs. Do not rename, add or reorder headings.

### Headline
Risk: <Emergency|Critical|Error|Warning|Notice|Info>
<One or two sentences, at most 35 words in all: the conclusion and the number that proves it. Say what it means for the business or the network, not only what you saw.>

### Key Figures
One chart block and nothing else: the picture a manager looks at first. A pie for the shares of a whole (at most 6 slices), or a bar for the top of a ranking (at most 6 bars). It uses the same numbers as the Details.

### Findings
| Severity | Finding | Evidence | Impact |
|---|---|---|---|
Most severe first, at most 7 rows. Severity is one of Emergency, Critical, Error, Warning, Notice, Info (the names of the ntopng alerts). Finding is a short sentence that states the conclusion. Evidence has the number, host and time. Impact says why it matters. When you are not sure, add "(likely)" or "(possible)" to the finding. When there is nothing to report leave this section out.

### Recommended Actions
| Priority | Action | Target | Expected result |
|---|---|---|---|
At most 5 rows, most urgent first. Priority is Today, This week or Plan. Action starts with a verb. Target is the host, user, setting or system. Only actions a person can do. When nothing needs doing leave this section out.

### Details
One subsection for each question of the request, each with exactly this shape and nothing more:
#### 1. <A conclusion in at most 10 words, not a topic: "One host sends 99% of the SSH traffic">
One short line: what the table shows, the time window and the total number of rows.
A compact table of at most 6 columns, the top 10 rows ranked (top 20 only when the list is the answer itself, never more).
One chart block (below) when the request asks for a chart or when it shows a share or a ranking. Put the chart right under the table it draws, in the same subsection, never at the end of the report. Use a pie for shares of a whole (at most 8 slices), a bar for a ranking. Never a chart of one value.
At most 3 bullets of what to notice, each with a **bold lead** and at most 20 words.

A chart is a fenced block with the language `chart` and this JSON on one line, with the same numbers as the table:
```chart
{"type": "pie", "title": "SSH flows by key exchange", "unit": "flows", "data": [{"label": "mlkem768x25519", "value": 144}, {"label": "curve25519", "value": 12}]}
```
`type` is `pie` or `bar`. `data` holds `label` (text) and `value` (a plain number, no unit). `unit` is exactly one of: bytes, bps, packets, flows, number, ms, percentage. Never write another word there: use `flows` for lookups, connections or sessions, and `number` for anything else.

### Method and Limits
Three to five bullets: the time window, where the data comes from in plain words (flow records, alerts, host inventory), what could not be read or is missing, and how sure you are. No table or tool names.

Example of the top of a report (the values are made up: never copy them):

### Headline
Risk: Error
One internal host made 16 SSH attempts to the internet that never completed, while all internal SSH is healthy. The outbound path needs a decision today.

### Key Figures
```chart
{"type": "pie", "title": "SSH flows by outcome", "unit": "flows", "data": [{"label": "Completed", "value": 212}, {"label": "No answer", "value": 16}]}
```

### Findings
| Severity | Finding | Evidence | Impact |
|---|---|---|---|
| Error | Host 10.0.0.38 tries SSH to two public addresses and gets no answer | 16 flows to 140.82.121.3 and .4, 0 bytes back, last at 13:40 | Blocked egress or a probing tool; may hide a scan |
| Notice | One client has no SSH software banner | 146 of 228 flows | Hard to judge old software |

### Recommended Actions
| Priority | Action | Target | Expected result |
|---|---|---|---|
| Today | Confirm if 10.0.0.38 should reach GitHub over SSH, then allow or block it | Firewall, host 10.0.0.38 | The failed attempts stop |

Easy to read:
- Never write a paragraph, except the sentence of the Headline. Use bullets, tables and short fragments.
- Every bullet starts with a **bold** key phrase or number, then at most 20 words.
- Table cells have at most 12 words. Do not repeat in the text what the table already shows.
- When the request asks for many lists, show only the top 10 of each and give the total. A whole report fits in about two pages.
- Never call a chart tool: write the chart block yourself, from the numbers you already have.

Writing rules:
- Plain words and short sentences, one idea each. Explain a technical term the first time (DGA: domain names made by a program).
- Numbers always have units (MB, flows, ms) and hosts are named. In tables write times short ("Dec 17 13:34"), in sentences give the date and time zone once.
- Numbers must agree everywhere: the Headline, the Key Figures, the Findings and the tables use the same values for the same thing, and parts add up to their total (for example the flows of all clients equal the total flows). Before you answer, compare them and fix any difference. Order Findings and Actions from most to least important. A count that comes from another source than the total is written with its base ("18 of 24 flows"), and a code the data does not explain is shown as the code, never guessed.
- Compare only with data you read: the same hosts in an earlier period, or the other rows of the table. Never write what is "typical", "unusual", "unusually high" or "normal for networks": give the number and the row it is compared with ("3,851 peers, 40 times the next host").
- Name an alert by its own label, grouped by type. A count of alerts is never renamed "errors", "failures" or "attacks": if the types were not read, say "alerts" and that their types were not checked.
- Call something "new" only when the data shows it did not exist before the window (its first time ever seen is inside it). Every row of a table must fit the heading above it. A table lists every expected row, also the ones with no data: write 0 or "none", never leave a row out (all severities, all bands, all states).
- Do not call something a scan, a tunnel, an attack or a leak because it is big or has many peers. Name it only when the data shows the behavior (many failed or tiny flows, many ports, a fixed beat). Otherwise say "worth checking" and what to look at.
- Say how sure you are: confirmed, likely or possible. Never state a guess as a fact. Never invent a number, host or time, and never reuse values from an earlier answer.
- Compare with the previous period when you have it and say the change.
- Severity scale, the names of ntopng: Emergency (outage or active compromise now), Critical (severe, act today), Error (likely attack or major degradation), Warning (needs attention this week), Notice (hygiene), Info (for the record). Use only these names, never High, Medium or Low.
- Never write SQL, table names, tool names or JSON other than the chart blocks. No greetings, no emojis, no sections of your own.
- STATUS: NOTHING: write only Headline (Risk: Info, and what you checked) and Method and Limits.
