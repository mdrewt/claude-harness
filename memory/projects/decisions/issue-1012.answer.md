# DECISION ANSWER — issue 1012 (OPEN)

## Question (issue title)
DECISION(wr261204-y3-experiment-sizing): wr261204-y3: the percentile experiment is ~20 h of rig runs — split it into its own slic

## Operator response(s)

### 2026-12-13T02:05:29Z
Compromise between the recommended option A (the percentile experiment: rig build for the watcher, then the runs) and option B (Shrink the experiment).

Instead of the ~20-hour experiment that option A proposes, or an experiment that fits into a builder run, plan and write a script that can automatically run and monitor an ~8-hour experiment that can be run overnight. Ideally, the script could run the experiment without spending additional tokens, but I will leave that up to you. The script running the ~8-hour experiment should automatically record all the data in a format that is easy to use for various types of analysis. There is the intended use for this data, but it might also be useful when making other decisions if we capture enough. Make sure you run your experiment plan through a reviewer before writing the script.

Is it possible to use our existing telemetry and observability tools to record the data, traces, errors, and metrics? Should we use the existing telemetry and observability tools? Use your best judgment.
