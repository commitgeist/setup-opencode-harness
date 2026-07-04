/**
 * Plugin: harness — runner determinístico do registro de checks
 *
 * É a peça que torna o processo IMPOSTO por máquina, não confiança no agente.
 *
 * Mecanismo:
 *   1. Lê .opencode/harness/registry.json
 *   2. Para cada check com mode="gate" e cujo `on` inclui a tool chamada,
 *      roda o script correspondente em harness/checks/ passando contexto
 *      por env (HARNESS_TOOL, HARNESS_FILE, HARNESS_CONTENT, HARNESS_PHASE,
 *      HARNESS_SPEC, HARNESS_ROOT).
 *   3. Exit != 0 + blocking → `throw` (bloqueia a tool). A saída do script
 *      é a mensagem mostrada ao agente/humano.
 *
 * Extensibilidade: este arquivo NUNCA muda quando você adiciona uma regra.
 * Drope um checks/NN-nome.sh + entrada no registry.json e está valendo.
 *
 * Mesma fonte de verdade do /validate-all e da CI: os checks audit também
 * rodam fora daqui, garantindo que o que o agente respeita é o que o pipeline
 * cobra.
 */

import { existsSync, mkdtempSync, writeFileSync, readFileSync } from "node:fs";
import { execFileSync } from "node:child_process";
import { tmpdir } from "node:os";
import { join } from "node:path";

interface Check {
  id: string;
  script: string;
  enabled: boolean;
  priority: number;
  mode: "gate" | "audit";
  on: string[];
  blocking: boolean;
  description?: string;
}

const HARNESS_DIR = ".opencode/harness";
const REGISTRY = join(HARNESS_DIR, "registry.json");
const CHECKS_DIR = join(HARNESS_DIR, "checks");
const STATE = join(HARNESS_DIR, "state", "current.json");

function loadRegistry(): Check[] {
  if (!existsSync(REGISTRY)) return [];
  try {
    const parsed = JSON.parse(readFileSync(REGISTRY, "utf8"));
    return (parsed.checks ?? []) as Check[];
  } catch {
    return [];
  }
}

function loadState(): { phase?: string; spec?: string } {
  if (!existsSync(STATE)) return {};
  try {
    return JSON.parse(readFileSync(STATE, "utf8"));
  } catch {
    return {};
  }
}

export const harness = async () => ({
  name: "harness",

  "tool.execute.before": async (
    input: { name: string },
    output: {
      args?: { filePath?: string; path?: string; content?: string; command?: string };
    }
  ) => {
    const tool = input.name;
    const checks = loadRegistry()
      .filter((c) => c.enabled && c.mode === "gate" && c.on.includes(tool))
      .sort((a, b) => a.priority - b.priority);

    if (checks.length === 0) return;

    const filePath = (output.args?.filePath ?? output.args?.path ?? "") as string;
    const command = (output.args?.command ?? "") as string;
    const content = (output.args?.content ?? "") as string;
    const state = loadState();

    // Conteúdo a escrever vai para um arquivo temp (HARNESS_CONTENT)
    let contentFile = "";
    if (content) {
      const dir = mkdtempSync(join(tmpdir(), "harness-"));
      contentFile = join(dir, "content");
      writeFileSync(contentFile, content);
    }

    const env = {
      ...process.env,
      HARNESS_TOOL: tool,
      HARNESS_FILE: filePath,
      HARNESS_COMMAND: command,
      HARNESS_CONTENT: contentFile,
      HARNESS_PHASE: state.phase ?? "",
      HARNESS_SPEC: state.spec ?? "",
      HARNESS_ROOT: process.cwd(),
    };

    for (const check of checks) {
      const script = join(CHECKS_DIR, check.script);
      if (!existsSync(script)) continue;
      try {
        execFileSync("bash", [script], { env, stdio: "pipe" });
      } catch (e: unknown) {
        if (!check.blocking) continue;
        const err = e as { stdout?: Buffer; stderr?: Buffer };
        const msg =
          (err.stdout?.toString() || "") + (err.stderr?.toString() || "");
        throw new Error(
          msg.trim() ||
            `⛔ HARNESS [${check.id}]: bloqueado (${check.description ?? "check falhou"})`
        );
      }
    }
  },
});
