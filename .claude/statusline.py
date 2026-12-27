import json
import sys

YELLOW_BOLD = "\033[1;33m"
GRAY = "\033[90m"
RESET = "\033[0m"

context = json.load(sys.stdin)["context_window"]
tokens = context["total_input_tokens"]
remaining = context["remaining_percentage"]

line = f"{YELLOW_BOLD}{tokens / 1000:.1f}k{RESET}"

if remaining is not None:
    line += f" {GRAY}· queda {remaining}%{RESET}"

print(line)