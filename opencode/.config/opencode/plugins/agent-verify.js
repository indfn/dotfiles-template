// opencode twin of the Claude Code Stop hook: when a session goes idle, run ~/.local/bin/agent-verify
// and send a failure back to the agent once (until the check passes again). Subagent sessions are skipped.
// shortcut: opencode cannot block a turn from ending, so this re-prompts after it ends instead.
export const AgentVerify = async ({ client, $, directory }) => {
  const prompted = new Set()
  return {
    event: async ({ event }) => {
      if (event.type !== "session.idle") return
      const id = event.properties.sessionID
      const session = await client.session.get({ path: { id } }).catch(() => null)
      if (session?.data?.parentID) return
      const r = await $`${process.env.HOME}/.local/bin/agent-verify ${directory}`.nothrow().quiet()
      if (r.exitCode === 0) return void prompted.delete(id)
      if (prompted.has(id)) return
      prompted.add(id)
      const text = `${r.stdout.toString()}\nFix these before finishing, then re-run ./.agents/verify. If a failure is unrelated to your change, say so explicitly.`
      await client.session.prompt({ path: { id }, body: { parts: [{ type: "text", text }] } }).catch(() => {})
    },
  }
}
