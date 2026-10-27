#!/usr/bin/env node
import { readFileSync } from "node:fs";
import { countWords, topN } from "./wordfreq.ts";

class UsageError extends Error {}

function intArg(flag: string, value: string | undefined): number {
  if (value === undefined || !/^\d+$/.test(value)) throw new UsageError(`${flag} expects a non-negative integer`);
  return Number(value);
}

function parse(argv: string[]) {
  let top = 10;
  let minLength = 1;
  let stopwordsFile: string | undefined;
  let input: string | undefined;
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--top") top = intArg(a, argv[++i]);
    else if (a === "--min-length") minLength = intArg(a, argv[++i]);
    else if (a === "--stopwords") {
      stopwordsFile = argv[++i];
      if (!stopwordsFile) throw new UsageError("--stopwords expects a file");
    } else if (a.startsWith("--")) throw new UsageError(`unknown option ${a}`);
    else if (input === undefined) input = a;
    else throw new UsageError(`unexpected argument ${a}`);
  }
  if (input === undefined) throw new UsageError("missing input file (use - for stdin)");
  return { top, minLength, stopwordsFile, input };
}

function main(argv: string[]): number {
  let opts;
  try {
    opts = parse(argv);
  } catch (e) {
    if (e instanceof UsageError) {
      process.stderr.write(`wordfreq: ${e.message}\nusage: wordfreq [--top N] [--min-length N] [--stopwords FILE] <FILE|->\n`);
      return 2;
    }
    throw e;
  }
  let text: string;
  let stopwords = new Set<string>();
  try {
    text = readFileSync(opts.input === "-" ? 0 : opts.input, "utf8");
    if (opts.stopwordsFile) {
      stopwords = new Set(
        readFileSync(opts.stopwordsFile, "utf8")
          .split(/\r?\n/)
          .map((l) => l.trim().toLowerCase())
          .filter((l) => l && !l.startsWith("#")),
      );
    }
  } catch (e) {
    process.stderr.write(`wordfreq: ${(e as Error).message}\n`);
    return 1;
  }
  for (const [word, count] of topN(countWords(text, { minLength: opts.minLength, stopwords }), opts.top)) {
    process.stdout.write(`${count}\t${word}\n`);
  }
  return 0;
}

process.exitCode = main(process.argv.slice(2));
