/**
 * Dangerous Command Gate
 *
 * Port of .claude/hooks/catch-dangerous-commands.sh
 * Intercepts dangerous bash commands and forces user confirmation before running.
 *
 * Patterns: rm, git rm, git reset --hard, git force push, git clean -f,
 * git checkout/restore --, find -delete/exec rm, curl|wget piped to shell,
 * curl|wget downloading an archive/binary, curl|wget piped to tar,
 * git branch -D, git stash drop/clear, git filter-branch, truncate, shred,
 * sudo, kill/killall
 *
 * An rm whose targets are all plain paths below /tmp is ignored.
 */

import { realpathSync } from "node:fs";
import { withHookLogging } from "./lib/hook-logger";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";

const dangerousPatterns: RegExp[] = [
  // rm as a command (after pipe/batch operators or standalone)
  /(?:^|&&|\|\||;|\|)\s*(?:sudo\s+)?rm\s/m,
  // git rm
  /(?:^|&&|\|\||;|\|)\s*git\s+rm\s/m,
  // git reset --hard
  /git\s+reset\s+--hard/,
  // git force push
  /git\s+push\s+.*(?:--force|-f)(?:\s|$)/,
  // git clean -f / -fd
  /git\s+clean\s+-[a-zA-Z]*f/,
  // git checkout -- / git restore --
  /git\s+(?:checkout|restore)\s+--\s/,
  // find -delete
  /find\s+.*-delete/,
  // find -exec rm
  /find\s+.*-exec\s+(?:sudo\s+)?rm/,
  // pipe curl/wget to shell
  /(?:curl|wget)\s+.*\|\s*(?:sudo\s+)?(?:bash|sh|zsh)(?:\s|$)/,
  // downloading a binary/archive — fetching an installer or release archive
  /(?:curl|wget)\s+.*\.(?:tar\.gz|tgz|tar\.xz|tar\.bz2|tar\.zst|zip|[Aa]pp[Ii]mage|deb|rpm)(?:[\s"?/]|$)/,
  // pipe a download straight into tar — extract-on-fetch binary install
  /(?:curl|wget)\s+.*\|\s*(?:sudo\s+)?tar\s/,
  // git branch -D
  /git\s+branch\s+-D/,
  // git stash drop / clear
  /git\s+stash\s+(?:drop|clear)/,
  // git filter-branch / filter-repo
  /git\s+(?:filter-branch|filter-repo)(?:\s|$)/,
  // truncate — zeros out file contents
  /(?:^|&&|\|\||;|\|)\s*(?:sudo\s+)?truncate\s/m,
  // shred — secure overwrite/delete
  /(?:^|&&|\|\||;|\|)\s*(?:sudo\s+)?shred\s/m,
  // sudo — any privileged command execution
  /(?:^|&&|\|\||;|\|)\s*sudo\s/m,
  // kill / killall
  /(?:^|&&|\|\||;|\|)\s*(?:sudo\s+)?kill(?:all)?\s/m,
];

const BENIGN_RM =
  /^\s*rm(?:\s+-[A-Za-z-]+)*(?:\s+\/tmp\/[A-Za-z0-9._\/@%+=:,-]+)+(?:\s+2>\/dev\/null)?\s*$/;

// The parent is resolved so a symlink inside /tmp can't lead the rm elsewhere;
// a parent that doesn't exist yet can't be checked, so it counts as unsafe.
function tmpTargetsSafe(segment: string): boolean {
  const targets = segment.split(/\s+/).filter((w) => w.startsWith("/tmp/"));
  return targets.every((target) => {
    if (target === "/tmp/" || /\/\/|\/\.{1,2}(?:\/|$)/.test(target)) return false;
    try {
      const parent = realpathSync(target.slice(0, target.lastIndexOf("/")));
      return `${parent}/`.startsWith(`${realpathSync("/tmp")}/`);
    } catch {
      return false;
    }
  });
}

// Replace each harmless "rm [flags] /tmp/<plain path>..." segment with ":" so the
// patterns only see the rest. Quotes, variables, globs and any non-/tmp target
// leave the segment as is, so it still prompts.
function stripBenignRm(command: string): string {
  return command
    .split("\n")
    .map((line) => {
      const parts = line.split(/(&&|\|\||;|\||&)/);
      return parts
        .map((part, i) =>
          i % 2 === 0 && parts[i + 1] !== "&" && BENIGN_RM.test(part) && tmpTargetsSafe(part)
            ? ":"
            : part,
        )
        .join("");
    })
    .join("\n");
}

export default function (pi: ExtensionAPI) {
  pi.on("tool_call", withHookLogging("dangerous-commands", "tool_call", async (event, ctx) => {
    if (event.toolName !== "bash") return;

    const command = event.input.command as string;
    const checked = stripBenignRm(command);
    const isDangerous = dangerousPatterns.some((p) => p.test(checked));
    if (!isDangerous) return;

    if (!ctx.hasUI) {
      return { block: true, reason: `Dangerous command blocked (no UI for confirmation): ${command}` };
    }

    const ok = await ctx.ui.confirm(
      "Dangerous command",
      `Allow this command?\n\n  ${command}`,
    );

    if (!ok) {
      return { block: true, reason: "Blocked by user" };
    }
  }));
}