import { buildExplainResponse } from "../functions/_shared/explain/explain-response.ts";
import { EXPLAIN_TITLE_MAX_CHARS } from "../functions/_shared/schemas/explain-output.schema.ts";
import { groundExplanation } from "../functions/_shared/validators/explain-grounding.ts";
import {
  failureLabel,
  flag,
  numberFlag,
  sleep,
  stopIfKeyRefused,
  withBackoff,
} from "./benchmark/corpus.ts";
import { type ExplainedPage, type FactScore, scoreFacts } from "./benchmark/explain-facts.ts";
import {
  DEFAULT_PACE,
  type ExplainerName,
  EXPLAINERS,
  explainLeg,
  KEY_VARIABLES,
} from "./benchmark/explain-legs.ts";
import { EXPLAIN_PAPERS, type ExplainPaper } from "./benchmark/explain-papers.ts";
import { type RecordedResponse, recordingFetch } from "./benchmark/legs.ts";
import { mean, percentile } from "./benchmark/metrics.ts";

interface Outcome {
  readonly paper: string;
  readonly run: number;
  readonly ms: number;
  readonly failure: string | null;
  readonly score: FactScore | null;
  readonly rawTitle: string | null;
  readonly page: ExplainedPage | null;
  readonly tokens: Pick<RecordedResponse, "promptTokens" | "completionTokens"> | null;
}

async function explainOnce(
  name: ExplainerName,
  paper: ExplainPaper,
  run: number,
  timeoutSeconds: number,
): Promise<Outcome> {
  const recorder = recordingFetch();
  const leg = explainLeg(name, recorder.fetchImpl);
  let ms = 0;
  try {
    const answer = await withBackoff(
      async () => {
        const startedAt = performance.now();
        try {
          return await leg(
            { readingText: paper.text },
            AbortSignal.timeout(timeoutSeconds * 1000),
          );
        } finally {
          ms = Math.round(performance.now() - startedAt);
        }
      },
      (seconds) => console.log(`    … ${paper.id} rate limited, waiting ${seconds}s`),
    );
    const { explanation } = groundExplanation(answer, paper.text);
    const { body } = buildExplainResponse({
      explanation,
      sessionId: "benchmark",
      explainSchemaVersion: "benchmark",
    });
    return {
      paper: paper.id,
      run,
      ms,
      failure: null,
      score: scoreFacts(body, paper),
      rawTitle: answer.paper.title,
      page: body,
      tokens: recorder.last(),
    };
  } catch (thrown) {
    stopIfKeyRefused(thrown, KEY_VARIABLES[name]);
    return {
      paper: paper.id,
      run,
      ms,
      failure: failureLabel(thrown),
      score: null,
      rawTitle: null,
      page: null,
      tokens: recorder.last(),
    };
  }
}

async function rescored(path: string): Promise<Outcome[]> {
  const saved = JSON.parse(await Deno.readTextFile(path)) as Outcome[];
  return saved.flatMap((outcome) => {
    const paper = EXPLAIN_PAPERS.find((candidate) => candidate.id === outcome.paper);
    if (paper === undefined) return [];
    return [{
      ...outcome,
      score: outcome.page === null ? null : scoreFacts(outcome.page, paper),
    }];
  });
}

function describe(outcome: Outcome): string {
  const time = `${(outcome.ms / 1000).toFixed(1)}s`;
  if (outcome.score === null) return `! ${outcome.paper} ${time} failed: ${outcome.failure}`;
  const { missing, invented, dateOk, actionOk } = outcome.score;
  const faults = [
    ...(outcome.score.refused ? ["refused"] : []),
    ...missing.map((name) => `missing: ${name}`),
    ...invented.map((name) => `INVENTED: ${name}`),
    ...(dateOk ? [] : ["wrong date"]),
    ...(actionOk ? [] : ["wrong todo.required"]),
  ];
  return `${outcome.score.correct ? "·" : "!"} ${outcome.paper} ${time} ${faults.join("; ")}`;
}

function summarise(outcomes: readonly Outcome[], capSeconds: number): void {
  const answered = outcomes.filter((o) => o.score !== null);
  const count = (matches: (o: Outcome) => boolean) => answered.filter(matches).length;
  const times = answered.map((o) => o.ms);
  const seconds = (ms: number | null) => ms === null ? "—" : `${(ms / 1000).toFixed(1)}s`;

  console.log(`\nanswered            ${answered.length}/${outcomes.length}`);
  console.log(`correct             ${count((o) => o.score!.correct)}/${outcomes.length}`);
  console.log(`invented something  ${count((o) => o.score!.invented.length > 0)}`);
  console.log(`missed something    ${count((o) => o.score!.missing.length > 0)}`);
  console.log(`wrong date          ${count((o) => !o.score!.dateOk)}`);
  console.log(`wrong todo.required ${count((o) => !o.score!.actionOk)}`);
  console.log(
    `title too long      ${count((o) => o.rawTitle!.length > EXPLAIN_TITLE_MAX_CHARS)}`,
  );
  console.log(`formal words        ${answered.reduce((n, o) => n + o.score!.formalWords, 0)}`);
  console.log(
    `time                p50 ${seconds(percentile(times, 50))}  p95 ${
      seconds(percentile(times, 95))
    }`,
  );
  console.log(
    `inside ${capSeconds}s          ${count((o) => o.ms <= capSeconds * 1000)}/${outcomes.length}`,
  );
  console.log(
    `tokens              in ${
      Math.round(mean(answered.map((o) => o.tokens?.promptTokens ?? null)) ?? 0)
    }` +
      `  out ${Math.round(mean(answered.map((o) => o.tokens?.completionTokens ?? null)) ?? 0)}`,
  );
}

async function main(args: readonly string[]): Promise<void> {
  const capSeconds = numberFlag(args, "cap", 12);
  const saved = flag(args, "rescore");
  if (saved !== null) {
    const outcomes = (await Promise.all(saved.split(",").map(rescored))).flat();
    for (const outcome of outcomes) console.log(`  ${describe(outcome)}`);
    summarise(outcomes, capSeconds);
    return;
  }

  const name = flag(args, "explainer") as ExplainerName | null;
  if (name === null || !EXPLAINERS.includes(name)) {
    throw new Error(`--explainer must be one of: ${EXPLAINERS.join(", ")}.`);
  }
  const runs = numberFlag(args, "runs", 1);
  const parallel = Math.max(1, numberFlag(args, "parallel", DEFAULT_PACE[name].parallel));
  const delayMs = numberFlag(args, "delay", DEFAULT_PACE[name].delayMs);
  const timeoutSeconds = numberFlag(args, "explain-timeout", 25);
  const only = flag(args, "papers")?.split(",") ?? null;
  const save = flag(args, "save");

  const papers = EXPLAIN_PAPERS.filter((paper) => only === null || only.includes(paper.id));
  if (papers.length === 0) throw new Error("--papers matched no paper.");

  const queue = Array.from({ length: runs }, (_, run) => papers.map((paper) => ({ paper, run })))
    .flat();
  const outcomes: Outcome[] = [];

  await Promise.all(Array.from({ length: parallel }, async () => {
    for (let next = queue.shift(); next !== undefined; next = queue.shift()) {
      const outcome = await explainOnce(name, next.paper, next.run, timeoutSeconds);
      outcomes.push(outcome);
      console.log(`  ${describe(outcome)}`);
      if (queue.length > 0) await sleep(delayMs);
    }
  }));

  summarise(outcomes, capSeconds);
  if (save !== null) await Deno.writeTextFile(save, `${JSON.stringify(outcomes, null, 2)}\n`);
}

if (import.meta.main) await main(Deno.args);
