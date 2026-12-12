#!/bin/sh
set -eu

docker run --rm --pull=never --network none --platform linux/amd64 -i \
  --entrypoint python "${1:?Usage: sh tests/quarto-image-smoke.sh IMAGE}" - <<'PY'
import os
import re
import subprocess
from pathlib import Path
from tempfile import TemporaryDirectory

assert (os.getuid(), os.getgid()) == (1069, 1069), "Expected the Nais runtime user"
assert os.environ["HOME"] == "/home/python"
assert Path.cwd() == Path("/home/python"), "Expected /home/python as the working directory"

for variable in ("XDG_CACHE_HOME", "XDG_DATA_HOME", "DENO_DIR"):
    with TemporaryDirectory(dir=os.environ[variable]):
        pass

with TemporaryDirectory(dir=Path.cwd()) as directory:
    workdir = Path(directory)
    (workdir / "smoke.qmd").write_text(
        """---
title: Quarto image smoke test
format: html
jupyter: python3
execute:
  echo: false
  daemon: false
---

```{python}
import pandas as pd

from leverte_ia_tjenester.data_prepping import prep_data
from leverte_ia_tjenester.plots import plot_fordeling_antall_ansatte

data = prep_data(
    pd.DataFrame(
        {
            "opprettet": pd.to_datetime(["2025-01-03", "2025-04-04", "2025-04-05"]),
            "orgnr": [1, 1, 2],
            "antall_ansatte": [3, 20, 7],
        }
    )
)
figure = plot_fordeling_antall_ansatte(data)
figure.update_layout(title="ia-datafortelling-smoke-figure")
print("ia-datafortelling-smoke-python-executed")
figure
```
""",
        encoding="utf-8",
    )
    subprocess.run(["quarto", "render", "smoke.qmd"], cwd=workdir, check=True)
    html = (workdir / "smoke.html").read_text(encoding="utf-8")
    assert "ia-datafortelling-smoke-python-executed" in html, "Missing Python cell output"
    assert re.search(r'<div\b[^>]*class="plotly-graph-div"', html), "Missing Plotly figure"
PY
