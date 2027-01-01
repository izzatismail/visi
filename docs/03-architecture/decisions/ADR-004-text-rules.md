# ADR-004: Counting and trimming text

Status: **Approved (2026-12-30)**, TASK-017. Applies to goals, highlight lines, the message to yourself (80 characters: MON-12, REC-6, REC-7) and imported files (BAK-20).

## Context
Both apps must accept and reject the same text. The two languages count differently by default: Kotlin counts UTF-16 units, Swift counts visible characters. Visible-character counting also depends on the Unicode version inside each phone's OS, so an old and a new phone can disagree about a new emoji.

## Decision
1. **Clean first:** line breaks and tabs become a space (single-line fields); other control characters and unpaired surrogates are dropped; spaces at both ends are removed on save. "Space" is the fixed list in the shared fixture, not each platform's own list.
   - **Approved (2027-01-01), TASK-023:** on iOS, typed text that reaches the app with an unpaired surrogate holds U+FFFD there instead of dropping it, and that U+FFFD counts as 1. A Swift string cannot hold an unpaired surrogate. The difference is accepted.
2. **Normalise** to Unicode NFC, so "é" typed in two ways is one character. The stored text is the normalised text.
3. **Count Unicode code points.**
4. **Limit:** input that would pass the limit is not accepted. An emoji or accented letter is accepted whole or not at all. **Pasted text** that is too long is cut at the last whole visible character that fits, and the counter shows the limit is reached.
5. **Trim a long note to a highlight line (D42):** clean it, then keep the most whole words that fit in 80. If the first word alone is longer than 80, or the text has no spaces (for example Chinese), cut at the last whole visible character that fits. No "…" is added.
6. **Notes** may hold line breaks and use the same counting. The counter appears near the limit, as on other fields (S09, to be drawn). The limit is **500** (plan, decision U3), where a line break counts as 1. The PRD says the same (NOTE-5). Rule 5 works the same for any note length.

`shared/fixtures/text/` holds the cases: English, Malay, accents typed both ways, emoji families, flags, skin tones, Chinese, Tamil, Jawi, exactly 80 and 81, and exactly 500 and 501 with line breaks.

### What the user will notice
Normal letters count as 1. Many emoji count as 1, a flag counts as 2, and a family emoji can count as 7.

## Alternatives

| Option | Why not |
|---|---|
| Visible characters | Closest to what people expect, but two phones can disagree, which MON-12 forbids. A bundled Unicode table would fix that at the cost of a library to keep in step |
| UTF-16 units | Also exact on both, but most emoji count as 2 and rarer scripts are penalised |
| Bytes | Tamil and Chinese would get about a third of the length |

## Consequences
- MON-12 is met exactly on every OS version, because assigned characters keep their normalised form in later Unicode versions. An emoji too new for the older phone could normalise differently only if it contained a new combining mark; the importer accepts text that is within the limit as stored.
- In rule 5 only, the cut point of text without spaces may differ slightly between phones. The line is editable and is not checked again elsewhere.
