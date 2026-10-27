import { test } from "node:test";
import assert from "node:assert/strict";
import { spawnSync } from "node:child_process";
import { mkdtempSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join, dirname } from "node:path";
import { fileURLToPath } from "node:url";
import { countWords, tokenize, topN } from "../src/wordfreq.ts";

const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const cli = (args: string[], input?: string) =>
  spawnSync(process.execPath, [join(root, "src/cli.ts"), ...args], { input, encoding: "utf8" });

test("tokenize handles unicode and apostrophes", () => {
  assert.deepEqual(tokenize("Příliš žluťoučký kůň, don't!"), ["příliš", "žluťoučký", "kůň", "don't"]);
  assert.deepEqual(tokenize("  --- 42 x2  "), ["42", "x2"]);
  assert.deepEqual(tokenize(""), []);
});

test("countWords with minLength and stopwords", () => {
  const c = countWords("The cat and the hat. THE end", { minLength: 3, stopwords: new Set(["and"]) });
  assert.equal(c.get("the"), 3);
  assert.equal(c.get("and"), undefined);
  assert.equal(c.get("cat"), 1);
  assert.equal(countWords("a b a").get("a"), 2);
});

test("topN orders by count desc then word asc", () => {
  const c = new Map([["b", 2], ["a", 2], ["c", 5], ["d", 1]]);
  assert.deepEqual(topN(c, 3), [["c", 5], ["a", 2], ["b", 2]]);
  assert.deepEqual(topN(c, 0), []);
  assert.deepEqual(topN(c, 10).length, 4);
});

test("cli reads file, applies options", () => {
  const dir = mkdtempSync(join(tmpdir(), "wf-"));
  writeFileSync(join(dir, "in.txt"), "b a b c a b\nthe the");
  writeFileSync(join(dir, "stop.txt"), "# comment\n\nthe\n");
  const r = cli(["--top", "2", "--stopwords", join(dir, "stop.txt"), join(dir, "in.txt")]);
  assert.equal(r.status, 0, r.stderr);
  assert.equal(r.stdout, "3\tb\n2\ta\n");
});

test("cli reads stdin with -", () => {
  const r = cli(["--min-length", "2", "-"], "aa b aa cc");
  assert.equal(r.status, 0, r.stderr);
  assert.equal(r.stdout, "2\taa\n1\tcc\n");
});

test("cli usage errors exit 2, missing file exits 1", () => {
  assert.equal(cli([]).status, 2);
  assert.equal(cli(["--top", "x", "-"], "").status, 2);
  assert.equal(cli(["--top", "-1", "-"], "").status, 2);
  assert.equal(cli(["--bogus", "-"], "").status, 2);
  const missing = cli(["/nonexistent/file.txt"]);
  assert.equal(missing.status, 1);
  assert.ok(missing.stderr.length > 0);
});
