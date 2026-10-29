#!/bin/bash
echo "" >  livreCourant.tex

bn=$( basename $1 .xml )

echo "" > $bn.pdf
echo "" > squelette.pdf

xmllint --noent $1 > $1.noent

saxonb-xslt $1.noent changerGuillAnglais.xsl > $1.et1
saxonb-xslt $1.et1 toSimple.xsl > $bn.simple.xml

if [ $? -ne 0 ]
then
    exit 42
fi

xmllint --format  $bn.simple.xml > $bn.simpleF.xml

saxonb-xslt $bn.simple.xml simpleToLatex.xsl > livreCourant.tex
if [ $? -ne 0 ]
then
    exit 42
fi

xelatex squelette.tex
xelatex squelette.tex
xelatex squelette.tex
xelatex squelette.tex

cp squelette.pdf $bn.pdf
