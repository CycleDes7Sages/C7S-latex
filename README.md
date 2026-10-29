

Run the whole pipeline with `./makeVolume.sh`. It uses Saxon-HE (oXygen's copy, or the jar in `SAXON_JAR`) for the XSLT 2.0 steps, then XeLaTeX.

The pipeline is:

The source file is Roman-de-Pelyarmenus.xml

* transform the source XML with `changerGuillAnglais.xsl`
* the output is in simple0.xml
* run previous output (simple0.xml) through `toSimple.xsl`
* output is simple.xml
* run the output through `simpleToLatex.xsl` which outputs to `livreCourant.tex`
* finally, run squelette.tex (which includes `livreCourant.tex`) to get the pdf