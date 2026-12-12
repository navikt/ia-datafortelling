# Ia datafortelling
Datafortelling over leverte digitale (selvbetjente) IA-tjenester. Du finner
den [her](https://data.ansatt.nav.no/quarto/15c12bb7-30b0-4dc2-9ef0-afc72c2a03d8).
Prosjektet bygges med github [workflow](https://docs.github.com/en/actions/writing-workflows/about-workflows) og deployes til NAIS som en [NAIS job](https://docs.nais.io/workloads/job/).

Jobben kjører daglig, i intervaller som er definert i cron-utrykket `spec.schedule` i [prod.yaml](.nais/prod.yaml).

Secrets for dette prosjektet ligger
i [Google Secret Manager](https://console.nav.cloud.nais.io/team/teamia/prod-gcp/secret/teamia-nada-secret)


## Innhold
- [Oppsett](#oppsett)
	- [Installer Quarto](#installer-quarto)
	- [Installer uv](#installer-uv)
	- [Git pre-commit hooks](#git-pre-commit-hooks)
	- [Sett opp virtuelt miljø](#sett-opp-virtuelt-miljø)
- [Kjør prosjektet](#kjør-prosjektet)
- [Vedlikehold og videreutvikling](#vedlikehold-og-videreutvikling)
	- [Oppdatering av avhengigheter](#oppdatering-av-avhengigheter)
- [Henvendelser](#henvendelser)
- [Krediteringer](#krediteringer)
----



# Oppsett
Dette prosjektet bruker Quarto for å generere html filer for datafortellingene.

Som prosjekt- og avhengighetsmanager bruker vi [uv](https://docs.astral.sh/uv/).

Prosjektet krever at riktig versjon av Python er installert, som definert i [pyproject.toml](pyproject.toml) og [.python-version](.python-version).

## Installer Quarto
Installer Quarto ved å følge guiden [på quarto sine nettsider](https://quarto.org/docs/get-started/).

## Installer uv
[uv](https://docs.astral.sh/uv/) kan installeres med:
```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
```

evt med andre måter som forklart [på uv sine nettsider](https://docs.astral.sh/uv/getting-started/installation/#homebrew).

Om ønskelig kan uv også installere og [håndtere forskjellige Python versjoner for deg](https://docs.astral.sh/uv/guides/install-python/).

## Git pre-commit hooks

Kjør dette én gang per arbeidskopi, fra roten av repoet i en vanlig terminal
utenfor cplt:

```bash
uv run --frozen pre-commit install --install-hooks
```

Kommandoen installerer Git-hooken og sjekkene i
[`.pre-commit-config.yaml`](.pre-commit-config.yaml). Deretter kjører Git
pre-commit automatisk ved `git commit`. Sjekken `detect-private-key` ser etter
private nøkler i filene du skal committe og trenger ingen separat installasjon.

Hvis du får `Executable detect-private-key not found` i cplt, prøv samme
sjekk i en vanlig terminal før du feilsøker installasjonen.

## Sett opp virtuelt miljø
Avhengigheter og oppsettet av prosjektet er definert i [pyproject.toml](pyproject.toml), denne og [uv.lock](uv.lock) brukes av uv for å lage det i virtuelle miljøet.

For å opprette det virtuelle miljøet og installere avhengighetene, kjør:
```bash
uv sync
```
output fra disse sier også hvor det virtuelle miljøet legges (default i en .venv mappe i roten av prosjektet), hvilken Python interpreter som ble brukt og versjonen av Python.



# Kjør prosjektet
Datafortellingene renderes og lastes opp til NADA med [main.py](main.py). Ferdig rendret filer blir lagt i mappen `pages` og lastes opp til NADA av scriptet.
1. Logg på Google Cloud CLI `nais login`
2. Kjør `uv run main.py` for å rendere alle datafortellingene. Kjører du scriptet lokalt på maskinen vil det feile ved opplastning, men det er uproblematisk.
3. Åpne output filen i [index.html](pages/index.html) i en nettleser.

## Bygg og test imaget lokalt

Bygget henter Chainguard-imagene fra Navs containerregister. Du trenger tilgang
til registeret for å bygge. Røyktesten kjører uten nettverk og bruker syntetiske
data. Den sjekker at Quarto kan skrive til cache, importere prosjektpakken og
rendre en figur, uten BigQuery eller opplasting til NADA.

På Apple Silicon med Colima: Bruk 12 GiB minne hvis maskinen har nok RAM.
Røyktesten gikk tom for minne med 8 GiB, men bestod med 12 GiB under
`linux/amd64`-emulering. Hvis Colima allerede kjører, stopp den med
`colima stop` og start den igjen med `colima start --memory 12`.

Kjør fra roten av repoet:
```bash
docker build --platform linux/amd64 -t ia-datafortelling:local . &&
  sh tests/quarto-image-smoke.sh ia-datafortelling:local
```

## Kjør kun én datafortelling
For å rendere en individuell quarto fil kan man kjøre f.eks:
```bash
source .venv/bin/activate
quarto render index.qmd
```

Eller ved å bruke uv for å aktivere miljøet:
```bash
uv run quarto render index.qmd
```

## Kjør NAIS job manuelt
Prosjektet bygges med github [workflow](https://docs.github.com/en/actions/writing-workflows/about-workflows) og deployes til NAIS som en [NAIS job](https://docs.nais.io/workloads/job/).

Jobben kjører daglige, i intervaller som er definert i cron-utrykket `spec.schedule` i [nais.yaml](.nais/nais.yaml). Når jobben spinner opp kjører den [main.py](main.py).

Velg "Trigger run" fra [NAIS console](https://console.nav.cloud.nais.io/team/pia/prod-gcp/job/fia-datafortelling) og gi gjenkjennelig navn, feks: "ad-hoc".

# Vedlikehold og videreutvikling

## Tester og deploy
Kjør `uv lock --check` og `uv run pytest` før push. Smoke-testen bruker tre syntetiske rader og krever ikke tilgang til BigQuery.

Push til `upgrade-avhengigheter-okt-2026` kjører tester og et lokalt Docker-bygg i CI. Imaget pushes ikke, og branchen deployer ikke. Pull requests kjører tester; push til `main` kjører tester før image-bygg og deploy til den eksisterende prod-jobben.

Etter deploy til prod: Sjekk jobbloggene for vellykket Quarto-rendering og NADA-opplasting, og kontroller at den eksisterende Quarto-siden er oppdatert. Jobbens exitkode alene er ikke nok som kontroll, siden `main.py` fanger feil. Ved feil deployer teamet forrige fungerende image til samme jobb.

## Oppdatering av avhengigheter
1. Se etter utdaterte avhengigheter med: `uv tree --outdated --depth 1` 
2. Oppdater disse avhengighetene i [pyproject.toml](pyproject.toml) til nyeste versjon.
3. Kjør `uv sync --upgrade` for å oppdatere lock-filen og installere de nye avhengighetene, dette oppdaterer også indirekte avhengigheter. Man kan se alle med `uv tree --outdated`
4. Kjør datafortellingene for å sjekke at de fortsatt fungerer som forventet.

## Oppdatering av Python
Ved oppdatering av Python må versjonstallet oppdateres flere steder. Python sin siste versjon finner du [her](https://www.python.org/downloads/).

Om du vil oppdatere versjonen av python bør den oppdateres i:
1. [.python-version](.python-version) (Hvilken python versjon som vil bli brukt av uv og må oppdateres ved versjonsendring)
2. Bruk samme Python-serie i begge Chainguard-taggene i [Dockerfile](Dockerfile).
   Bygget sjekker at begge imagene har samme patchversjon. Den lokale pinnen i
   `.python-version` trenger ikke følge hver patch i imagene.
3. Om versjonsnummeret endres til noe som er utenfor kravet i [pyproject.toml](pyproject.toml) må det også oppdateres.
4. Kjør `uv lock --check` for å sjekke om lock-filen er oppdatert, om ikke vil `uv sync`oppdatere den.

## Linting og formatering
Dette prosjektet bruker [ruff](https://docs.astral.sh/ruff/) som [linter](https://docs.astral.sh/ruff/linter/) og [formaterer](https://docs.astral.sh/ruff/formatter/) koden. For å kjøre ruff kan du bruke:
```bash
ruff check
```
for linting, og

```bash
ruff format
```

for å formatere koden.


# Henvendelser
Spørsmål knyttet til koden eller prosjektet kan stilles som et [issue her på GitHub](https://github.com/navikt/ia-datafortelling/issues).

## For NAV-ansatte
Interne henvendelser kan sendes via Slack i kanalen #team-pia.

# Krediteringer
## Kode generert av GitHub Copilot
Dette repoet bruker GitHub Copilot til å generere kode.