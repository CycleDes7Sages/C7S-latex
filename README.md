# Build the volume from Pelyarmenus xml file

## Create PDF

`./makeVolume.sh`

Run the whole pipeline with `./makeVolume.sh`. It uses Saxon-HE (oXygen's copy, or the jar in `SAXON_JAR`) for the XSLT 2.0 steps, then XeLaTeX.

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
* Other lemmas go to the correction apparatus **A** (`place="footA"`), and when a reading differs from the lemma the text is wrapped in square brackets. 
* An empty reading is printed as italic *mq.* 
* Sigla lose their `#`, and digits in them are set as superscripts. 
* Page and column breaks become folio markers in the text (`[131]`, `[131b]`). 
* Numbered paragraphs become margin section marks. 
* Dialogue is set with French *guillemets*, and a later speech in the same exchange starts with a dash (`\Fpar --`). 

The same step sets rubrics, Latin, and numbers, marks superscript additions and expansions, sends critical notes to the **B** apparatus, drops figures, and appends an index of persons grouped by their key.

* convert simplified XML to the LaTeX source in `simpleToLatex.xsl` 

Result of this step converts the XML to the LaTeX source. Each top-level division starts a numbered section (`\clearpage`, `\beginnumbering` / `\endnumbering`), and paragraphs become `\pstart` / `\pend`. A marked span becomes a pair of `\edlabel`s. A note that points at that span becomes `\edtext` with `\xxref` and either `\Afootnote` or `\Bfootnote`. Editorial notes without a target become `\footnoteB` or `\footnoteC`. Highlighting becomes italics, bold, small caps, superscript, or underline, and margin notes become `\ledsidenote`.

### Explanation of subsequent typesetting passes on `squelette`

* `volume.tex` numbers the text (`\beginnumbering`, `\pstart` / `\pend`) and marks each variant with `\edlabel`, `\edtext`, and `\xxref`. On a single run, `reledmac` can record where those labels fell, but it cannot yet print the apparatus against the final line numbers.
* **Pass 1** typesets the text and writes the line numbers, labels, and note text into auxiliary files  (`squelette.aux`, `squelette.1`, `squelette.2`, …, `squelette.Aend`, and the `squelette.eledsec*` files). The notes are not yet in their final place. On the last build this PDF had 738 pages.
* **Pass 2** reads those files and inserts the critical notes. The notes take space, so the text reflows and the line numbers change. The PDF settled at 712 pages.
* **Passes 3 and 4** do this again. Each run feeds the previous run's line numbers back into the notes. After pass 2 the page count stayed at 712; the later runs keep the line references inside the apparatus in step with the text.

## Changes to the LaTeX / XSL pipeline

### Apparatus entries split over two pages

> A lemma that begins on one page and ends on the next is printed as a page-and-line range. There were 54 such cases. Most crossed by a single line.

Solution: 

A lemma that fits on one line, and that does not contain a nested note, is set as one box, with both reference points inside the box. A page break cannot fall inside it. Lemmas wider than the line, and lemmas that contain a nested note, stay ordinary text, because boxing those drops the note or leaves a hole in the page. About 15,370 of the 15,890 lemmas are boxed.

Side effects: 

* page increase to 715 (from 712)
* number of cross-page lemmas down from 54 to 18; all remaining ones are longer that a line or contain a nested note; keeping them on one page would leave large empty regions
* boxing stops a line breaking inside the lemma, and in some cases two separate entries were forced on one line causing line overflow (e.g. `[Sire, dist il, bien dites.]` followed by `Adont n’i ot nul d’elz qui ne feist escrire sa volenté`); countermeasured causes cases of orphaned `[` and a wide gap 
