require("actions")
require("projects")
require("keys")
require("prefix")

-- Rex does not restart these agents by itself.
rex.set("resume.trust.claude", false)
rex.set("resume.trust.codex", false)
