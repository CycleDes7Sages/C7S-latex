<?xml version="1.1"?>

<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0" version="2.0">

  
  <xsl:template match="/">
    <xsl:variable name="pass1">
      <xsl:apply-templates mode="pass1"/>
    </xsl:variable>
    <xsl:apply-templates select="$pass1" mode="pass2"/>
  </xsl:template>

  <xsl:template match="*" mode="pass1">
    <xsl:copy>
      <xsl:apply-templates mode="pass1" select="@* | node()"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="@* | comment() | processing-instruction()" mode="pass1">
    <xsl:copy/>
  </xsl:template>


  <xsl:template match="text()" mode="pass1">
    <xsl:choose>
      <xsl:when test="ancestor::tei:note">
	<xsl:analyze-string select="." regex='"'>
	  <xsl:matching-substring>
	    <tei:c type="quote"/>
	  </xsl:matching-substring>
	  <xsl:non-matching-substring>
	    <xsl:copy/>
	  </xsl:non-matching-substring>
	</xsl:analyze-string>
      </xsl:when>
      <xsl:otherwise>
	<xsl:copy/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>


  <xsl:template match="/" mode="pass2">
    <xsl:apply-templates mode="pass2"/>
  </xsl:template>

  <xsl:template match="*" mode="pass2">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="pass2"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="text() | @* | comment() | processing-instruction()" mode="pass2">
    <xsl:copy/>
  </xsl:template>

  <xsl:template match="tei:c[@type='quote']" mode="pass2">
    <xsl:variable name="ancesNote" select="ancestor::tei:note[1]"/>
    <xsl:variable name="autresC" select="preceding::tei:c[@type='quote' and ancestor::tei:note[1]=$ancesNote]">
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="count($autresC) mod 2=0">
	<xsl:text>``</xsl:text>
      </xsl:when>
      <xsl:otherwise>
	<xsl:text>''</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  
</xsl:stylesheet>
