# Build the volume from Pelyarmenus xml file

## Create PDF

`./makeVolume.sh`

Run the whole pipeline with `./makeVolume.sh`. It uses Saxon-HE (oXygen's copy, or the jar in `SAXON_JAR`) for the XSLT 2.0 steps, then XeLaTeX.

## The PDF pipeline

The source file is Roman-de-Pelyarmenus.xml

* transform the source XML with `changerGuillAnglais.xsl`
* the output is in simple0.xml
* run previous output (simple0.xml) through `toSimple.xsl`
* output is simple.xml
* run the output through `simpleToLatex.xsl` which outputs to `livreCourant.tex`
* finally, run squelette.tex (which includes `livreCourant.tex`) to get the pdf

The three initial XSLT transformations each run once producing ultimately the `livreCourant.tex` LaTeX source file.

XeLaTeX then runs four times on `squelette.tex`, which contains the LaTeX preamble and package configuration. It is a scaffolding which uses the `livreCourant` as input.

```
\input{livreCourant.tex}
```

`squelette` uses the `reledmac` package to tie notes to line numbers, therefore it needs all those repeats: the line numbers are only known after a previous typesetting and the process is repeated as long as changes to the text flow are necessary.

### Explanation of subsequent typesetting passes on `squelette`

* `livreCourant.tex` numbers the text (`\beginnumbering`, `\pstart` / `\pend`) and marks each variant with `\edlabel`, `\edtext`, and `\xxref`. On a single run, `reledmac` can record where those labels fell, but it cannot yet print the apparatus against the final line numbers.
* **Pass 1** typesets the text and writes the line numbers, labels, and note text into auxiliary files  (`squelette.aux`, `squelette.1`, `squelette.2`, …, `squelette.Aend`, and the `squelette.eledsec*` files). The notes are not yet in their final place. On the last build this PDF had 738 pages.
* **Pass 2** reads those files and inserts the critical notes. The notes take space, so the text reflows and the line numbers change. The PDF settled at 712 pages.
* **Passes 3 and 4** do this again. Each run feeds the previous run's line numbers back into the notes. After pass 2 the page count stayed at 712; the later runs keep the line references inside the apparatus in step with the text.