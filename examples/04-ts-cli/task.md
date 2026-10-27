# `wordfreq` CLI (TypeScript, no dependencies)

Implement a word-frequency CLI that runs directly with Node ≥ 23.6 (native TypeScript type stripping — use only erasable syntax: no `enum`, no `namespace`, no parameter properties; import local files with the `.ts` extension).

## Library — `src/wordfreq.ts`
```ts
export interface CountOptions { minLength?: number; stopwords?: ReadonlySet<string> }
export function tokenize(text: string): string[]
export function countWords(text: string, opts?: CountOptions): Map<string, number>
export function topN(counts: Map<string, number>, n: number): Array<[string, number]>
```
- `tokenize`: lower-case; a word is a maximal run of Unicode letters or digits, apostrophes inside a word are kept (`don't`), so `"Příliš žluťoučký kůň, don't!"` → `["příliš","žluťoučký","kůň","don't"]`.
- `countWords`: skips words shorter than `minLength` (default 1) and words in `stopwords` (compared lower-case).
- `topN`: sorted by count descending, ties by word ascending (`localeCompare` with `"en"`); `n <= 0` → `[]`.

## CLI — `src/cli.ts`
`node src/cli.ts [--top N] [--min-length N] [--stopwords FILE] <FILE | ->`
- Reads the file (or stdin for `-`), prints `count<TAB>word` lines, default `--top 10`.
- `--stopwords FILE`: one word per line, blank lines and `#` comments ignored.
- Usage errors (missing input, non-integer / negative option value, unknown flag) → message on stderr, exit code **2**. Unreadable file → exit code **1**.

## Done when
`node --test tests/` passes with `tests/wordfreq.test.ts` copied in.
