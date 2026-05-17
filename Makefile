# =============================================================================
# CE 350 - Assignment 02 - Part B
# Codebase review pipeline with GNU Make + ask
#
# Author : Alp Bostanci
# ID     : 20210601011
# Course : CE 350 - Linux
# =============================================================================
#
# DAG produced by this Makefile:
#
#   $(SRC)
#     |--> quality.md   --> quality.sum.md   --+
#     |--> perf.md      --> perf.sum.md       +--> concatenated.md
#     +--> security.md  --> security.sum.md   --+        |
#                                                        v
#                                                   refined.md
#                                                        |
#                                                        v
#                                                  action.plan.md
#
#   Usage:
#       make -j           # build everything in parallel
#       make clean        # remove every generated file
# =============================================================================

# ---------- configuration ----------------------------------------------------
ASK       := ./ask
SRC       := codebase.txt
ANALYSES  := quality.md  perf.md  security.md
SUMMARIES := quality.sum.md  perf.sum.md  security.sum.md

# ---------- entry point ------------------------------------------------------
.PHONY: all clean
.DEFAULT_GOAL := all

all: action.plan.md

# =============================================================================
# Phase 1 -- FAN-OUT
# Three independent LLM calls, one per concern. They share no state and can
# therefore run in parallel under `make -j`.
# =============================================================================

quality.md: $(SRC)
	@echo "[phase 1] code-quality review"
	@printf 'You are reviewing the codebase below for CODE QUALITY.\n\
Look at readability, structure, naming, and duplication.\n\
Produce between 5 and 7 markdown bullets.\n\
Every bullet must use the shape:  problem -> fix.\n\
Do not add preamble, headings, or code fences.\n\
\n--- CODEBASE ---\n' \
	  | cat - $(SRC) \
	  | $(ASK) -s "You are a senior code reviewer. Output plain markdown bullets only." \
	  > $@

perf.md: $(SRC)
	@echo "[phase 1] performance review"
	@printf 'You are reviewing the codebase below for PERFORMANCE.\n\
Focus on real bottlenecks and clear inefficiencies, not micro-optimization.\n\
Produce between 5 and 7 markdown bullets.\n\
Every bullet must use the shape:  issue -> optimization.\n\
Do not add preamble, headings, or code fences.\n\
\n--- CODEBASE ---\n' \
	  | cat - $(SRC) \
	  | $(ASK) -s "You are a senior performance engineer. Output plain markdown bullets only." \
	  > $@

security.md: $(SRC)
	@echo "[phase 1] security review"
	@printf 'You are reviewing the codebase below for SECURITY.\n\
Focus on concrete vulnerabilities and unsafe patterns that an attacker could exploit.\n\
Produce between 5 and 7 markdown bullets.\n\
Every bullet must use the shape:  risk -> mitigation.\n\
Do not add preamble, headings, or code fences.\n\
\n--- CODEBASE ---\n' \
	  | cat - $(SRC) \
	  | $(ASK) -s "You are a senior security engineer. Output plain markdown bullets only." \
	  > $@

# =============================================================================
# Phase 2 -- LOCAL SUMMARIZATION
# Each branch is compressed to exactly 5 bullets, keeping only actionable items.
# These three targets are also independent and run in parallel.
# =============================================================================

quality.sum.md: quality.md
	@echo "[phase 2] compressing quality review"
	@printf 'Rewrite the report below into EXACTLY 5 markdown bullets.\n\
Keep only actionable, high-signal items.\n\
Preserve the  "problem -> fix"  bullet form.\n\
No preamble, no closing remarks.\n\
\n--- REPORT ---\n' \
	  | cat - $< \
	  | $(ASK) -s "You compress technical reports without losing intent." \
	  > $@

perf.sum.md: perf.md
	@echo "[phase 2] compressing performance review"
	@printf 'Rewrite the report below into EXACTLY 5 markdown bullets.\n\
Keep only actionable, high-signal items.\n\
Preserve the  "issue -> optimization"  bullet form.\n\
No preamble, no closing remarks.\n\
\n--- REPORT ---\n' \
	  | cat - $< \
	  | $(ASK) -s "You compress technical reports without losing intent." \
	  > $@

security.sum.md: security.md
	@echo "[phase 2] compressing security review"
	@printf 'Rewrite the report below into EXACTLY 5 markdown bullets.\n\
Keep only actionable, high-signal items.\n\
Preserve the  "risk -> mitigation"  bullet form.\n\
No preamble, no closing remarks.\n\
\n--- REPORT ---\n' \
	  | cat - $< \
	  | $(ASK) -s "You compress technical reports without losing intent." \
	  > $@

# =============================================================================
# Phase 3 -- CONCATENATE (shell only, NO ask call here)
# Join all three summaries under fixed headings using plain shell utilities.
# =============================================================================

concatenated.md: $(SUMMARIES)
	@echo "[phase 3] concatenating summaries (no LLM)"
	@{ \
	   echo "## Code Quality"; \
	   cat quality.sum.md; \
	   echo ""; \
	   echo "## Performance"; \
	   cat perf.sum.md; \
	   echo ""; \
	   echo "## Security"; \
	   cat security.sum.md; \
	 } > $@

# =============================================================================
# Phase 4 -- FAN-IN #1  (refine: dedupe across sections, keep high-signal items)
# =============================================================================

refined.md: concatenated.md
	@echo "[phase 4] refining (dedupe + high-signal filter)"
	@printf 'Refine the cross-cutting report below.\n\
Keep these three section headings exactly:\n\
  ## Code Quality\n\
  ## Performance\n\
  ## Security\n\
Remove duplicate or overlapping items across sections.\n\
Keep only high-signal, actionable issues.\n\
Do not add preamble or closing remarks.\n\
\n--- REPORT ---\n' \
	  | cat - $< \
	  | $(ASK) -s "You are a senior engineering reviewer." \
	  > $@

# =============================================================================
# Phase 5 -- FAN-IN #2  (final prioritized engineering action plan)
# =============================================================================

action.plan.md: refined.md
	@echo "[phase 5] producing final engineering action plan"
	@printf 'Convert the refined report below into a final ENGINEERING ACTION PLAN.\n\
The output must start with the heading:  # Engineering Action Plan\n\
For every action item include:\n\
  - Priority: High | Medium | Low\n\
  - Effort:   Small | Medium | Large\n\
Group the items under:  ## Code Quality, ## Performance, ## Security.\n\
End the document with a "## Execution Order" section that lists items in the\n\
order they should be executed (highest priority and smallest effort first).\n\
Do not add preamble or closing remarks.\n\
\n--- REFINED REPORT ---\n' \
	  | cat - $< \
	  | $(ASK) -s "You are a senior engineering manager producing a delivery plan." \
	  > $@

# =============================================================================
# Cleanup
# =============================================================================

clean:
	@echo "[clean] removing generated files"
	@rm -f $(ANALYSES) $(SUMMARIES) concatenated.md refined.md action.plan.md
