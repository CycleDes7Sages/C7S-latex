# Build the volume from Pelyarmenus xml file

## Create PDF

`./makeVolume.sh`

Run the whole pipeline with `./makeVolume.sh`. It uses Saxon-HE (oXygen's copy, or the jar in `SAXON_JAR`) for the XSLT 2.0 steps, then XeLaTeX.

## Development build

The full volume is long to typeset. For development checks, build the short fixture instead:

`./makeVolume.sh --no-lempush fixtures/pelyarmenus-dev.xml`

That file is a few excerpts from the original document: the opening rubric and paragraphs, a later chapter with a Latin note, the V3 section, and the rondeaux, plus a nested editorial reading and a quoted margin note. 

`makeVolume.sh` lowers the index thresholds to 2 for this source so both the every-occurrence and once-per-chapter index paths can appear. The fixture build overwrites `quoted.xml`, `simple.xml`, and `volume.tex`. CI still builds the full volume.

## GitHub Actions PDF build

On GitHub (`CycleDes7Sages/C7S-latex`), the **Build Pelyarmenus PDF** workflow builds the volume in CI:

1. Open **Actions** → **Build Pelyarmenus PDF** → **Run workflow** (or push a change to the pipeline paths listed in the workflow).
2. When the run finishes, download the PDF from the run’s **Artifacts** (`Roman-de-Pelyarmenus-pdf`).

CI always uses `./makeVolume.sh --no-lempush`. The source XML is fetched from the canonical github.io file, not from a copy checked into this repo. TeX Live packages for the runner are listed in [`.github/tl_packages`](.github/tl_packages); if XeLaTeX fails on a missing package, add only that package to the list and re-run.

## The PDF pipeline

The source file is Roman-de-Pelyarmenus.xml

* XSL processing
  * convert quotes with `convertQuotes.xsl` (formerly `changerGuillAnglais.xsl`)
  * the output is `quoted.xml`
  * run that output through `toSimple.xsl`
  * output is simple.xml
  * run the output through `simpleToLatex.xsl`, which writes `volume.tex` (formerly `livreCourant.tex`)
* LaTeX processing
  * run squelette.tex, which inputs `volume.tex`, then copy the PDF to a name taken from the source file plus the date of the run: `Roman-de-Pelyarmenus.YYYY-MM-DD.pdf`, for example `Roman-de-Pelyarmenus.2026-10-30.pdf`

The three initial XSLT transformations each run once producing ultimately the LaTeX body, `volume.tex`.

XeLaTeX then runs four times on `squelette.tex`, which contains the LaTeX preamble and package configuration. It is a scaffolding which uses `volume.tex` as input.

```
\input{volume.tex}
```

`squelette` uses the `reledmac` package to tie notes to line numbers, therefore it needs all those repeats: the line numbers are only known after a previous typesetting and the process is repeated as long as changes to the text flow are necessary.

### Purpose of each XSL transformation step

* quote conversion in `convertQuotes.xsl` 

Inside notes, each straight double quote (`"`) becomes an English TeX quote: opening ``, then closing ''. The stylesheet does this in two internal passes. The first marks every quote as an element; the second counts those marks inside the same note, so even positions open and odd positions close. The rest of the document is copied unchanged. Later transformations can then treat the quotes as ordinary text.

* flatten TEI structure in `toSimple.xsl`

This step rewrites the edition into a flatter TEI that the LaTeX step can follow. 

* The lemma of each `app` stays in the text, marked as a span (`seg` of type `segApp`), and the readings are gathered into a note: lemma, then `]`, then each reading with its siglum. 
* Lemmas witnessed by the base manuscripts V2 or V3 go to the variant apparatus (`place="footB"`). 
* Other lemmas go to the correction apparatus **A** (`place="footA"`), which is a positive apparatus: the note prints the lemma, then the sigla that support it (or italic *éd.* when the reading is editorial), then `]`, then each rejected reading with its siglum. When a reading differs from the lemma the text is wrapped in square brackets. 
* An empty reading is always printed as lower-case italic *mq* 
* Sigla lose their `#`, digits in them are set as superscripts, and witnesses that share a reading are printed without spaces between the sigla. 
* Page and column breaks become folio markers in the text (`[131]`, `[131b]`). 
* Numbered paragraphs become margin section marks. 
* Dialogue is set with French *guillemets*, and a later speech in the same exchange starts with a dash (`\Fpar --`). 

The same step sets rubrics, Latin, and numbers, marks superscript additions and expansions, sends critical notes to the **B** apparatus, drops figures, and appends two indexes grouped by their key: an index of persons and an index of places. A person that occurs at least `seuilPersonnesFrequentes` times (default 40), or a place that occurs at least `seuilLieuxFrequents` times (default 40), is linked only at its first occurrence in each chapter. Every other name is linked at each occurrence. The links are page numbers and point at the base text.

* convert simplified XML to the LaTeX source in `simpleToLatex.xsl` 

Result of this step converts the XML to the LaTeX source. Each top-level division starts a numbered section (`\clearpage`, `\beginnumbering` / `\endnumbering`), and paragraphs become `\pstart` / `\pend`. A marked span becomes a pair of `\edlabel`s. A note that points at that span becomes `\edtext` with `\xxref` and either `\Afootnote` or `\Bfootnote`. Editorial notes without a target become `\footnoteB` or `\footnoteC`. Highlighting becomes italics, bold, small caps, superscript, or underline, and margin notes become `\ledsidenote`. A name selected for the index is preceded by a `\label`. Each index entry prints those labels as linked, de-duplicated page numbers (`\listePages` in `squelette.tex`).

### Explanation of subsequent typesetting passes on `squelette`

with `--no-lempush` flag:

* `volume.tex` numbers the text (`\beginnumbering`, `\pstart` / `\pend`) and marks each variant with `\edlabel`, `\edtext`, and `\xxref`. On a single run, `reledmac` can record where those labels fell, but it cannot yet print the apparatus against the final line numbers.
* **Pass 1** typesets the text and writes the line numbers, labels, and note text into auxiliary files  (`squelette.aux`, `squelette.1`, `squelette.2`, …, `squelette.Aend`, and the `squelette.eledsec*` files). The notes are not yet in their final place. On the last build this PDF had 738 pages.
* **Pass 2** reads those files and inserts the critical notes. The notes take space, so the text reflows and the line numbers change. The PDF settled at 712 pages.
* **Passes 3 and 4** do this again. Each run feeds the previous run's line numbers back into the notes. After pass 2 the page count stayed at 712; the later runs keep the line references inside the apparatus in step with the text.

Without the flag, additional step checks for apparatus entries crossing the page boundary. Each typesetting pass now adds only the earliest one-line lemma that still crosses a page, then the book is set again. The build stops after two passes in a row add nothing, so a crossing created by the last push is still picked up. The cap is 80 passes, but so far 50+ passes were sufficient (in line with 50+ entries found in the default typesetting).

Multi-line lemmas are unchanged and still print as ranges. Five one-line lemmas still crosses a page.