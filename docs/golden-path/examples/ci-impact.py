"""Example for two independent products with a shared interface."""
import sys

SUITES = ("docs", "web", "server")


def select(changes):
    # Only an uncapped, NUL-delimited two-tree diff supports exclusions.
    if not changes or not changes.endswith(b"\0"):
        return SUITES, "Full suite because the change list is empty or incomplete."

    selected = set()
    for path in changes[:-1].split(b"\0"):
        if path.startswith(b"docs/guides/") and path.endswith(b".md"):
            selected.add("docs")
        elif path.startswith(b"docs/embedded/"):
            selected.update(("docs", "web"))
        elif path.startswith((b"server/contracts/", b"shared/")):
            selected.update(("server", "web"))
        elif path.startswith(b"web/src/"):
            selected.add("web")
        elif path.startswith(b"server/src/"):
            selected.add("server")
        else:
            return SUITES, "Full suite for CI, common build inputs or unknown paths."
    return selected, "The complete diff covers only known inputs."


selected, reason = select(sys.stdin.buffer.read())
print(f"Common checks required. {reason}", file=sys.stderr)
for job in SUITES:
    required = job in selected
    print(f"{job}={str(required).lower()}")
    print(job, "required" if required else "excluded (no affected input)", file=sys.stderr)
