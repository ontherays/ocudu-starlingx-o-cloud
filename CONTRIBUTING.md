# Contributing

Open an issue on the [issues page](https://github.com/ontherays/ocudu-starlingx-o-cloud/issues) before a large change, so that the change fits the guide.

## Rules for each change

1. Put no site value, key, password or token into a file. Use the example ranges of [example-values](example-values/README.md) and the placeholders of [find-your-values](docs/find-your-values.md).
2. Give each new placeholder a row in [find-your-values](docs/find-your-values.md), with the command that finds its value.
3. Add a command to a guide only if you ran it, or if official documentation shows it. Link that page.
4. Write the expected output of each command as a comment above it.
5. Keep the guide parts: Goal, Before you start, Steps, Check, If it fails, Next.

## Writing style

The guides follow the rules of ASD-STE100 Simplified Technical English:

- An instruction has 20 words or fewer. A description has 25 words or fewer.
- Use the active voice and one instruction in each sentence.
- Use each term of the [glossary](docs/glossary.md) with its one meaning.
- Do not use em dashes or en dashes.
- Do not start a heading with a question word.

## Checks before a pull request

```bash
# Lint and render the charts. Expected: "All charts passed."
tests/check-charts.sh
# Check the syntax of each script. Expected: no output.
for f in $(git ls-files '*.sh'); do bash -n "$f"; done
```

## Licence

Contributions to this repository are under the Apache License, Version 2.0. Changes to the files in `charts/` are under BSD-3-Clause-Open-MPI, the licence of the original charts. Changes to `open5gs/all_open5gs.yaml` are under AGPL-3.0-or-later. [NOTICE](NOTICE) and [REUSE.toml](REUSE.toml) give the details.
