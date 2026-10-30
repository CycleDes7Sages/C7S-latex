<?xml version="1.1"?>

<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0" version="2.0">

  <xsl:output method="text"/>

 <xsl:template match="/">
    <!--<xsl:text>\beginnumbering</xsl:text>-->
    <xsl:apply-templates select="//tei:text"/>
    <!--<xsl:text>\endnumbering</xsl:text>-->
  </xsl:template>

  <xsl:template match="*">
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="tei:head">
    <xsl:choose>
      <xsl:when test="ancestor::tei:div[@type='index']">
	<xsl:text>div index</xsl:text>
	<xsl:text>\begin{center}\textsc{</xsl:text><xsl:apply-templates/><xsl:text>x}\end{center}</xsl:text>
	<xsl:text>&#x0a;&#x0a;&#x0a;</xsl:text>
	<xsl:text>\vspace*{0.5cm}&#x0a;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
	<xsl:text>\begin{center}\textsc{\pstart </xsl:text><xsl:apply-templates/><xsl:text>\pend}\end{center}</xsl:text>
	<xsl:text>&#x0a;&#x0a;&#x0a;</xsl:text>
	<xsl:text>\vspace*{0.5cm}&#x0a;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
   </xsl:template>

   <xsl:template match="tei:div">
     <xsl:if test="count(ancestor::tei:div)=0">
       \clearpage
       \beginnumbering
     </xsl:if>
      <xsl:apply-templates/>
      <xsl:text>&#x0a;</xsl:text>
      <xsl:if test="count(ancestor::tei:div)=0">
       \endnumbering
     </xsl:if>
    </xsl:template>

    <xsl:template match="tei:div[@type='index']">
      <xsl:text>div index</xsl:text>
      <xsl:apply-templates/>
    </xsl:template>
    
    <xsl:template match="tei:p">
      <xsl:text>\pstart </xsl:text>
      <xsl:apply-templates/>
      <xsl:text>\pend </xsl:text>
      <xsl:text>&#x0a;</xsl:text>
    </xsl:template>

    <xsl:template match="tei:seg[@type='segApp']">
      <xsl:variable name="body"><xsl:apply-templates/></xsl:variable>
      <xsl:choose>
        <xsl:when test="contains($body, '\edtext') or contains($body, '\footnote') or contains($body, '\Fpar') or contains($body, '\vadjust')">
          <xsl:text>\edlabel{b</xsl:text><xsl:value-of select="@xml:id"/><xsl:text>}</xsl:text>
          <xsl:value-of select="$body"/>
          <xsl:text>\edlabel{e</xsl:text><xsl:value-of select="@xml:id"/><xsl:text>}</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>\simplelemma{\edlabel{b</xsl:text><xsl:value-of select="@xml:id"/><xsl:text>}</xsl:text>
          <xsl:value-of select="$body"/>
          <xsl:text>\edlabel{e</xsl:text><xsl:value-of select="@xml:id"/><xsl:text>}}</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:template>

    <xsl:template match="tei:note[@target and (@place='footA' or @place='footB')]">
      <xsl:variable name="target" select="substring(@target, 2)"/>
      <xsl:variable name="typeFoot">
	<xsl:choose>
	  <xsl:when test="@place='footA'">
	    <xsl:text>\Afootnote</xsl:text>
	  </xsl:when>
	  <xsl:when test="@place='footB'">
	    <xsl:text>\Bfootnote</xsl:text>
	  </xsl:when>
	</xsl:choose>
      </xsl:variable>

    <xsl:text>\edtext{}{\xxref{b</xsl:text><xsl:value-of select="$target"/><xsl:text>}{e</xsl:text><xsl:value-of select="$target"/><xsl:text>}</xsl:text><xsl:value-of select="$typeFoot"/><xsl:text>{</xsl:text><xsl:apply-templates/><xsl:text>}}</xsl:text>
    </xsl:template>


    <xsl:template match="tei:note[@place='footB' and not(@target)]">
      <xsl:text>\footnoteB{</xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
    </xsl:template>

    <!--<xsl:template match="tei:note[@resp='editor']">
      <xsl:variable name="target" select="substring(@target, 2)"/>
      <xsl:text>\edtext{}{\xxref{b</xsl:text><xsl:value-of select="$target"/><xsl:text>}{e</xsl:text><xsl:value-of select="$target"/><xsl:text>}</xsl:text>\Cfootnote<xsl:text>{</xsl:text><xsl:apply-templates/><xsl:text>}}</xsl:text>
      </xsl:template>-->

    <xsl:template match="tei:note[@resp='editor']">
      <xsl:text>\footnoteC{</xsl:text><xsl:apply-templates/><xsl:text>}&#x0a;</xsl:text>
    </xsl:template>

  <xsl:template match="tei:app">
    <xsl:apply-templates select="tei:lem"/>
  </xsl:template>
    <xsl:template match="tei:hi[@rend='ital']|tei:hi[@rend='italic']|tei:hi[@rend='italique']">
      <xsl:choose>
	<xsl:when test="ancestor::tei:note">
	  <xsl:text>\textit{</xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
	</xsl:when>
	<xsl:otherwise>
	  <xsl:text>\textit{ </xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
	</xsl:otherwise>
      </xsl:choose>
    </xsl:template>
    
     <xsl:template match="tei:hi[@rend='bold']">
      <xsl:text>\textbf{</xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
     </xsl:template>

     <xsl:template match="tei:hi[@rend='sc']">
      <xsl:text>\textsc{</xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
     </xsl:template>

     <xsl:template match="tei:hi[@rend='normalFont']">
      <xsl:text>\textup{</xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
     </xsl:template>

     <xsl:template match="tei:hi[@rend='small9']">
      <xsl:text>{\garamontNeuf </xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
     </xsl:template>

     <xsl:template match="tei:hi[@rend='small10']">
      <xsl:text>{\garamontDix </xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
     </xsl:template>

     <xsl:template match="tei:hi[@rend='exp']|tei:hi[@rend='exposant']">
       <xsl:text>\textsuperscript{</xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
     </xsl:template>

     <xsl:template match="tei:note[@place='margin']">
       <xsl:if test="not(ancestor::tei:p or ancestor::tei:head)">
	 <xsl:text>\pstart </xsl:text>
       </xsl:if>
       <xsl:text>\ledsidenote{</xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
       <xsl:if test="not(ancestor::tei:p or ancestor::tei:head)">
	 <xsl:text>\pend
	 </xsl:text>
       </xsl:if>
     </xsl:template>

     <xsl:template match="tei:hi[@rend='underline']">
       <xsl:text>\underline{</xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
     </xsl:template>

     <xsl:template match="tei:ref">
        <xsl:text>\edlabel{b</xsl:text><xsl:value-of select="@xml:id"/><xsl:text>}</xsl:text><xsl:apply-templates/><xsl:text>\edlabel{e</xsl:text><xsl:value-of select="@xml:id"/><xsl:text>}</xsl:text>
     </xsl:template>


     <xsl:template match="text()">
       <xsl:value-of select="replace(., '§', '\\S{}')"/>
     </xsl:template>

     <xsl:template match="tei:list[@type='indexKeys']">
       <xsl:apply-templates/>
     </xsl:template>

     <xsl:template match="tei:item[ancestor::tei:list[1]/@type='indexKeys']">
       <xsl:text>\par{}
       </xsl:text>
       <xsl:apply-templates/>
     </xsl:template>

     <xsl:template match="tei:label[ancestor::tei:list[1]/@type='indexKeys']">
       <xsl:text>\textsc{</xsl:text>
       <xsl:apply-templates/>
       <xsl:text>} : </xsl:text>
     </xsl:template>
     
</xsl:stylesheet>
