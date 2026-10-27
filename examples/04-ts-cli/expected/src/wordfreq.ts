export interface CountOptions {
  minLength?: number;
  stopwords?: ReadonlySet<string>;
}

const WORD = /[\p{L}\p{N}]+(?:['’][\p{L}\p{N}]+)*/gu;

export function tokenize(text: string): string[] {
  return (text.toLowerCase().match(WORD) ?? []).map((w) => w.replace(/’/g, "'"));
}

export function countWords(text: string, opts: CountOptions = {}): Map<string, number> {
  const minLength = opts.minLength ?? 1;
  const stop = new Set([...(opts.stopwords ?? [])].map((s) => s.toLowerCase()));
  const counts = new Map<string, number>();
  for (const w of tokenize(text)) {
    if ([...w].length < minLength || stop.has(w)) continue;
    counts.set(w, (counts.get(w) ?? 0) + 1);
  }
  return counts;
}

export function topN(counts: Map<string, number>, n: number): Array<[string, number]> {
  if (n <= 0) return [];
  return [...counts.entries()]
    .sort((a, b) => b[1] - a[1] || a[0].localeCompare(b[0], "en"))
    .slice(0, n);
}
