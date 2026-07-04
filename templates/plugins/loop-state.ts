/**
 * Plugin: loop-state — engenharia de loop + persistência de contexto
 *
 * Dois problemas que ele resolve:
 *
 * 1. RASTREAR A FASE DO LOOP. Mantém .opencode/harness/state/current.json
 *    com { phase, spec } inferidos do que o agente edita:
 *      edita docs/specs/NNNN/spec.md   → phase=spec,  spec=NNNN
 *      edita .../plan.md               → phase=plan
 *      edita .../tasks.md              → phase=tasks
 *      edita código de produção        → phase=implement, spec=NNNN (do trace)
 *    Os checks do harness leem esse estado (HARNESS_PHASE/HARNESS_SPEC).
 *
 * 2. SOBREVIVER À COMPACTAÇÃO DE CONTEXTO. Em loops longos o OpenCode
 *    compacta o histórico e o agente "esquece" em que spec/fase estava —
 *    o maior modo de falha de loops longos. O hook de compactação
 *    re-injeta o estado do loop no contexto compactado.
 *
 * Princípio (Anthropic, "Building Effective Agents"): um agente precisa de
 * "ground truth" do ambiente a cada passo. O estado do loop é esse ground
 * truth — e fica fora do contexto volátil do LLM.
 */

import { existsSync, mkdirSync, writeFileSync, readFileSync } from "node:fs";
import { dirname } from "node:path";

const STATE = ".opencode/harness/state/current.json";

interface LoopState {
  phase: string;
  spec: string;
  updatedAt: string;
}

function readState(): LoopState {
  if (existsSync(STATE)) {
    try {
      return JSON.parse(readFileSync(STATE, "utf8"));
    } catch {
      /* ignore */
    }
  }
  return { phase: "idle", spec: "", updatedAt: new Date().toISOString() };
}

function writeState(s: LoopState): void {
  mkdirSync(dirname(STATE), { recursive: true });
  writeFileSync(STATE, JSON.stringify(s, null, 2));
}

function specFromPath(p: string): string {
  const m = p.match(/docs\/specs\/([0-9]{4})-/);
  return m ? m[1] : "";
}

function phaseFromPath(p: string): string | null {
  if (/docs\/specs\/[0-9]{4}-[^/]+\/spec\.md$/.test(p)) return "spec";
  if (/docs\/specs\/[0-9]{4}-[^/]+\/plan\.md$/.test(p)) return "plan";
  if (/docs\/specs\/[0-9]{4}-[^/]+\/tasks\.md$/.test(p)) return "tasks";
  if (/\.(ts|tsx|js|jsx|py|cs|go|rs|java|tf|sql)$/.test(p)) return "implement";
  return null;
}

export const loopState = async () => ({
  name: "loop-state",

  // Infere a fase do loop a partir do que foi editado
  "file.edited": async (input: { path?: string; file?: string }) => {
    const p = input.path ?? input.file ?? "";
    if (!p) return;
    const phase = phaseFromPath(p);
    if (!phase) return;
    const spec = specFromPath(p) || readState().spec;
    writeState({ phase, spec, updatedAt: new Date().toISOString() });
  },

  // Re-injeta o estado do loop quando o contexto é compactado
  "experimental.session.compacting": async (
    _input: unknown,
    output: { context?: string[]; prompt?: string }
  ) => {
    const s = readState();
    if (s.phase === "idle" && !s.spec) return;
    const note =
      `[LOOP STATE] fase atual: ${s.phase}` +
      (s.spec ? ` · spec ativa: docs/specs/${s.spec}-*` : "") +
      `. Continue do ponto onde parou; não reinicie o fluxo SDD.`;
    if (Array.isArray(output.context)) {
      output.context.push(note);
    } else if (typeof output.prompt === "string") {
      output.prompt += `\n\n${note}`;
    }
  },
});
