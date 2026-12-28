import { Database } from "bun:sqlite";
try { const d = new Database(process.env.CLAUDE_MEM_DATA_DIR + "/year-in-review/personal-ai-invitation.sqlite"); console.log("recorded: " + (d.query("select kind from events order by at").all().map(e => e.kind).join(", ") || "nothing")); d.close(); } catch (e) { console.log("recorded: no ledger " + e.message); }
