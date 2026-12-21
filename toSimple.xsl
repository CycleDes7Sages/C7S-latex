<?xml version="1.1"?>


<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:tei="http://www.tei-c.org/ns/1.0" version="2.0" xmlns="http://www.tei-c.org/ns/1.0" xmlns:atilf="http://www.atilf.fr" xmlns:xs="http://www.w3.org/2001/XMLSchema" exclude-result-prefixes="tei atilf xs">

  

  
  <xsl:param name="manuscritDeBase1">V2</xsl:param>
  <xsl:param name="manuscritDeBase2">V3</xsl:param>
  <!-- A key at or above its threshold is indexed once per chapter.
       A key below it is indexed at every occurrence. -->
  <xsl:param name="seuilPersonnesFrequentes" select="40" as="xs:integer"/>
  <xsl:param name="seuilLieuxFrequents" select="40" as="xs:integer"/>

  <xsl:variable name="nomsEdition" select="//tei:text//(tei:persName | tei:rs[@type='person'])[not(ancestor::tei:note) and not(ancestor::tei:rdg)]"/>
  <xsl:variable name="lieuxEdition" select="//tei:text//tei:placeName[not(ancestor::tei:note) and not(ancestor::tei:rdg)]"/>

  <xsl:variable name="idsIndex">
    <xsl:call-template name="ids-pour">
      <xsl:with-param name="noeuds" select="$nomsEdition"/>
      <xsl:with-param name="seuil" select="$seuilPersonnesFrequentes"/>
    </xsl:call-template>
    <xsl:call-template name="ids-pour">
      <xsl:with-param name="noeuds" select="$lieuxEdition"/>
      <xsl:with-param name="seuil" select="$seuilLieuxFrequents"/>
    </xsl:call-template>
  </xsl:variable>

  <xsl:key name="idx-selected" match="tei:id" use="string(.)"/>

  <xsl:template name="ids-pour">
    <xsl:param name="noeuds"/>
    <xsl:param name="seuil"/>
    <xsl:for-each-group select="$noeuds" group-by="@key">
      <xsl:choose>
	<xsl:when test="count(current-group()) &lt; $seuil">
	  <xsl:for-each select="current-group()">
	    <id><xsl:value-of select="generate-id()"/></id>
	  </xsl:for-each>
	</xsl:when>
	<xsl:otherwise>
	  <xsl:for-each-group select="current-group()" group-by="generate-id(ancestor::tei:div[parent::tei:body][1])">
	    <id><xsl:value-of select="generate-id(current-group()[1])"/></id>
	  </xsl:for-each-group>
	</xsl:otherwise>
      </xsl:choose>
    </xsl:for-each-group>
  </xsl:template>

  <xsl:function name="atilf:idxId" as="xs:string?">
    <xsl:param name="n" as="element()"/>
    <xsl:if test="exists(key('idx-selected', generate-id($n), $idsIndex))">
      <xsl:sequence select="concat('idx', generate-id($n))"/>
    </xsl:if>
  </xsl:function>

  <xsl:variable name="personnes">
    <PERS>
      <xsl:for-each select="$nomsEdition">
	<xsl:copy>
	  <xsl:copy-of select="@*"/>
	  <xsl:variable name="idx" select="atilf:idxId(.)"/>
	  <xsl:if test="$idx">
	    <xsl:attribute name="idx" select="$idx"/>
	  </xsl:if>
	  <xsl:variable name="txt">
	    <xsl:apply-templates mode="texte"/>
	  </xsl:variable>
	  <xsl:value-of select="normalize-space(replace($txt, '&#x0a;', ' '))"/>
	</xsl:copy>
      </xsl:for-each>
    </PERS>
  </xsl:variable>

  <xsl:variable name="lieux">
    <LIEUX>
      <xsl:for-each select="$lieuxEdition">
	<xsl:copy>
	  <xsl:copy-of select="@*"/>
	  <xsl:variable name="idx" select="atilf:idxId(.)"/>
	  <xsl:if test="$idx">
	    <xsl:attribute name="idx" select="$idx"/>
	  </xsl:if>
	  <xsl:variable name="txt">
	    <xsl:apply-templates mode="texte"/>
	  </xsl:variable>
	  <xsl:value-of select="normalize-space(replace($txt, '&#x0a;', ' '))"/>
	</xsl:copy>
      </xsl:for-each>
    </LIEUX>
  </xsl:variable>
  

  <xsl:variable name="sepLem"><xsl:text>]</xsl:text></xsl:variable>
  <xsl:variable name="manquant"><hi rend="normalFont"><hi rend="ital">om.</hi></hi></xsl:variable>

  <xsl:function name="atilf:saidGuilOuTiret" as="xs:boolean">
    <!--<xsl:param name="saidNode" as="node()"/>-->
    <xsl:param name="saidNode" as="node()?"/>
    
    <xsl:choose>
      <!--<xsl:when test="$saidNode/@direct='true' or (not($saidNode/@direct) and not($saidNode/@who='#nar'))">-->
      <xsl:when test="$saidNode[@direct='true' and @aloud='true']">
	true
      </xsl:when>
      <xsl:when test="$saidNode[@rendition='dialogue']">
	true
      </xsl:when>
      <xsl:otherwise>
	false
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <xsl:function name="atilf:isLastSaid" as="xs:boolean">
    <xsl:param name="theNode" as="node()?"/>
    <xsl:choose>
      <xsl:when test="atilf:saidGuilOuTiret($theNode)">
	<xsl:variable name="nextNode" select="$theNode/following-sibling::node()[1]"/>
	<xsl:choose>
	  <xsl:when test="atilf:saidGuilOuTiret($nextNode)">
	    false
	  </xsl:when>
	  <xsl:otherwise>
	    <xsl:choose>
	      <xsl:when test="atilf:isWhiteSpaceText($nextNode)">
		<xsl:variable name="nextNextNode" select="$theNode/following-sibling::node()[2]"/>
		<xsl:choose>
		  <xsl:when test="atilf:saidGuilOuTiret($nextNextNode)">
		    false
		  </xsl:when>
		  <xsl:otherwise>
		    true
		  </xsl:otherwise>
		</xsl:choose>
	      </xsl:when>
	      <xsl:otherwise>
		true
	      </xsl:otherwise>
	    </xsl:choose>
	  </xsl:otherwise>
	</xsl:choose>
      </xsl:when>
      <xsl:otherwise>
	false
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>
  
   <xsl:function name="atilf:isFirstSaid" as="xs:boolean">
    <xsl:param name="theNode" as="node()?"/>

    <xsl:choose>
      <xsl:when test="atilf:saidGuilOuTiret($theNode)">
	<xsl:variable name="previousNode" select="$theNode/preceding-sibling::node()[1]"/>
	<xsl:choose>
	  <xsl:when test="atilf:saidGuilOuTiret($previousNode)">
	    false
	  </xsl:when>
	  <xsl:otherwise>
	    <xsl:choose>
	      <xsl:when test="atilf:isWhiteSpaceText($previousNode)">
		<xsl:variable name="previousPreviousNode" select="$theNode/preceding-sibling::node()[2]"/>
		  <xsl:choose>
		    <xsl:when test="atilf:saidGuilOuTiret($previousPreviousNode)">
		      false
		    </xsl:when>
		    <xsl:otherwise>
		      true
		    </xsl:otherwise>
		  </xsl:choose>
	      </xsl:when>
	      <xsl:otherwise>
		true
	      </xsl:otherwise>
	    </xsl:choose>
	  </xsl:otherwise>
	</xsl:choose>
      </xsl:when>
      <xsl:otherwise>
	false
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

 <xsl:function name="atilf:isWhiteSpaceText" as="xs:boolean">
    <xsl:param name="theNode" as="node()?"/>
    <xsl:choose>
      <xsl:when test="$theNode/self::text()">
	<xsl:variable name="theText">
	  <xsl:value-of select="$theNode"/>
	</xsl:variable>
	<xsl:choose>
	  <xsl:when test="matches($theText, '^(\n|\s)+$')">
	    true
	  </xsl:when>
	  <xsl:otherwise>
	    false
	  </xsl:otherwise>
	</xsl:choose>
      </xsl:when>
      <xsl:otherwise>
	false
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>


  
  <xsl:function name="atilf:inEdition" as="xs:boolean">
    <xsl:param name="ndTxt" as="node()"/>

    <xsl:value-of select="not($ndTxt/ancestor::tei:note) and not($ndTxt/ancestor::tei:rdg)"/>
    <!--true-->
  </xsl:function>


  <xsl:function name="atilf:ecrireManuscrits">
    <xsl:param name="manuscrits"/>

    <hi rend="ital">
      <xsl:for-each select="tokenize($manuscrits, ' ')">
	<!--<xsl:value-of select="replace(., '#', '')"/>-->
	<xsl:analyze-string select="replace(., '#', '')" regex="[0-9]+">
	  <xsl:matching-substring>
	    <hi rend="exp"><xsl:value-of select="."/></hi>
	  </xsl:matching-substring>
	  <xsl:non-matching-substring>
	    <xsl:value-of select="."/>
	  </xsl:non-matching-substring>
	</xsl:analyze-string>
	<xsl:if test="not(position()=last())">
	  <xsl:text> </xsl:text>
	</xsl:if>
      </xsl:for-each>
    </hi>
  </xsl:function>
  
  <xsl:template match="/">
    <TEI xmlns="http://www.tei-c.org/ns/1.0">

      <text>
	<body>
	 <xsl:apply-templates select="//tei:body/node()"/>
	 <xsl:call-template name="ecrire-index">
	   <xsl:with-param name="titre">Index des personnes</xsl:with-param>
	   <xsl:with-param name="noeuds" select="$personnes//tei:persName | $personnes//tei:rs"/>
	 </xsl:call-template>
	 <xsl:call-template name="ecrire-index">
	   <xsl:with-param name="titre">Index des lieux</xsl:with-param>
	   <xsl:with-param name="noeuds" select="$lieux//tei:placeName"/>
	 </xsl:call-template>
	</body>
	 </text>
       </TEI>
  </xsl:template>

  <xsl:template name="ecrire-index">
    <xsl:param name="titre"/>
    <xsl:param name="noeuds"/>
    <div type="index">
      <head><xsl:value-of select="$titre"/></head>
      <list type="indexKeys">
	<xsl:for-each-group select="$noeuds" group-by="@key">
	  <xsl:sort select="upper-case(current-grouping-key())" lang="fr"/>
	  <item>
	    <label><xsl:value-of select="replace(current-grouping-key(), '#', '')"/></label>
	    <list type="indexOccs">
	      <xsl:for-each-group select="current-group()" group-by="string(.)">
		<xsl:sort select="upper-case(current-grouping-key())" lang="fr"/>
		<item>
		  <label><xsl:value-of select="replace(current-grouping-key(), '#', '')"/></label>
		  <xsl:text> ; </xsl:text>
		</item>
	      </xsl:for-each-group>
	    </list>
	    <list type="indexRefs">
	      <xsl:for-each select="current-group()[@idx]">
		<ref target="{@idx}"/>
	      </xsl:for-each>
	    </list>
	  </item>
	</xsl:for-each-group>
      </list>
    </div>
  </xsl:template>

  <xsl:template match="tei:persName | tei:placeName | tei:rs[@type='person']">
    <xsl:copy>
      <xsl:apply-templates select="@*"/>
      <xsl:variable name="idx" select="atilf:idxId(.)"/>
      <xsl:if test="$idx">
	<xsl:attribute name="xml:id" select="$idx"/>
      </xsl:if>
      <xsl:apply-templates select="node()"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="*">
    <xsl:copy>
      <xsl:apply-templates select="@* |node()"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="@*">
    <xsl:copy/>
  </xsl:template>

  <xsl:template match="text()">
    <xsl:value-of select="replace(replace(.,'&#x0a;', ' '), '#', '\\#')"/>
  </xsl:template>

  <xsl:template match="tei:add">
    <xsl:choose>
      <xsl:when test="@place='above'">
	<hi rend="exp"><xsl:apply-templates/></hi>
      </xsl:when>
      <xsl:otherwise>
	<xsl:apply-templates/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  
  <!--<xsl:template match="tei:app">
    <xsl:variable name="witlem" select="tei:lem/@wit | tei:rdgGrp/tei:lem/@wit"/>
    <xsl:variable name="place">
      <xsl:choose>
	<xsl:when test="contains(concat($witlem, ' '), concat('#', $manuscritDeBase, ' '))">
	  <xsl:text>footB</xsl:text>
	</xsl:when>
	<xsl:otherwise>
	  <xsl:text>footA</xsl:text>
	</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <seg type="segApp" xml:id="{concat('seg_', generate-id())}"><xsl:apply-templates select="tei:lem/node() | tei:rdgGrp/tei:lem/node()"/></seg><note target="{concat('#seg_',generate-id())}" place="{$place}"><xsl:call-template name="lemmaOrRdgLemmaInNote"/><xsl:text> </xsl:text><xsl:value-of select="$sepLem"/><xsl:text> </xsl:text><xsl:call-template name="appNoteContents"/></note>
  </xsl:template>-->

  <!-- <xsl:template match="tei:app"> -->
  <!--   <xsl:variable name="witlem" select="tei:lem/@wit | tei:rdgGrp/tei:lem/@wit"/> -->
  <!--   <xsl:variable name="type"> -->
  <!--     <xsl:choose> -->
  <!-- 	<xsl:when test="contains(concat($witlem, ' '), concat('#', $manuscritDeBase1, ' ')) or  -->
  <!-- 			contains(concat($witlem, ' '), concat('#', $manuscritDeBase2, ' '))"> -->
  <!-- 	  <xsl:text>autre</xsl:text> -->
  <!-- 	</xsl:when> -->
  <!-- 	<xsl:otherwise> -->
  <!-- 	  <xsl:text>correction</xsl:text> -->
  <!-- 	</xsl:otherwise> -->
  <!--     </xsl:choose> -->
  <!--   </xsl:variable> -->
  <!--   <xsl:choose> -->
  <!--     <xsl:when test="$type='correction'"> -->
  <!-- 	<xsl:choose> -->
  <!-- 	  <xsl:when test="descendant::tei:lem[1]/@resp='editor'"> -->
  <!-- 	    <!-\-on écrit le lemme en italique ds le texte-\-> -->
  <!-- 	    <seg type="segApp" xml:id="{concat('seg_', generate-id())}"> -->
  <!-- 	      <hi rend="italic"> -->
  <!-- 		<xsl:apply-templates select="tei:lem/node() | tei:rdgGrp/tei:lem/node()"/></hi></seg><note target="{concat('#seg_',generate-id())}" place="footA"><hi rend="bold"><xsl:call-template name="lemmaOrRdgLemmaInNote"/></hi><xsl:text> </xsl:text><xsl:value-of select="$sepLem"/><xsl:text> </xsl:text><xsl:call-template name="appNoteContents"/></note> -->
  <!-- 	  </xsl:when> -->
  <!-- 	  <xsl:otherwise> -->
  <!-- 	    <!-\- dans le cas des corrections, on met le lemme en gras -\-> -->
  <!-- 	<seg type="segApp" xml:id="{concat('seg_', generate-id())}"> -->
  <!-- 	  <xsl:apply-templates select="tei:lem/node() | tei:rdgGrp/tei:lem/node()"/></seg><note target="{concat('#seg_',generate-id())}" place="footA"><hi rend="bold"><xsl:call-template name="lemmaOrRdgLemmaInNote"/></hi><xsl:text> </xsl:text><xsl:value-of select="$sepLem"/><xsl:text> </xsl:text><xsl:call-template name="appNoteContents"/></note> -->
  <!-- 	  </xsl:otherwise> -->
  <!-- 	</xsl:choose> -->
  <!--     </xsl:when> -->
  <!--     <xsl:otherwise> -->
  <!-- 	<seg type="segApp" xml:id="{concat('seg_', generate-id())}"><xsl:apply-templates select="tei:lem/node() | tei:rdgGrp/tei:lem/node()"/></seg><note target="{concat('#seg_',generate-id())}" place="footB"><xsl:call-template name="lemmaOrRdgLemmaInNote"/><xsl:text> </xsl:text><xsl:value-of select="$sepLem"/><xsl:text> </xsl:text><xsl:call-template name="appNoteContents"/></note> -->
  <!--     </xsl:otherwise> -->
  <!--   </xsl:choose> -->
  <!-- </xsl:template> -->
  

  <xsl:template match="tei:seg[@type='rubric']">
    <hi rend="sc"><xsl:apply-templates/></hi>
  </xsl:template>


  <xsl:template match="tei:seg[@ana='discoursEnchassé'][not(@rendition='dialogue')]">
    <xsl:text>"</xsl:text><xsl:apply-templates/><xsl:text>"</xsl:text>
  </xsl:template>
  
  <xsl:template match="tei:seg[@ana='lettre']">
    <hi rend="ital"><xsl:text>"</xsl:text><xsl:apply-templates/><xsl:text>"</xsl:text></hi>
  </xsl:template>
 
  <xsl:template match="tei:figure"/>
  

  <!-- template called in the context of tei:app -->
  <!-- in order to build the contenst of the note -->
  <xsl:template name="lemmaOrRdgLemmaInNote">
    <xsl:choose>
      <xsl:when test="tei:rdgGrp/tei:lem">
	<!-- lemmaInNote has to be called in a context that is the father node of tei:lem -->
	<xsl:for-each select="tei:rdgGrp">
	  <xsl:call-template name="lemmaInNote"/>
	</xsl:for-each>
	<xsl:for-each select="tei:rdgGrp/tei:rdg">
	  <!--<xsl:value-of select="replace(@wit, '#', '')"/>-->
	  <xsl:copy-of select="atilf:ecrireManuscrits(@wit)"/>
	  <xsl:if test="not(position()=last())">
	    <xsl:text> </xsl:text>
	  </xsl:if>
	</xsl:for-each>
	<xsl:for-each select="tei:rdgGrp/tei:rdg">
	  <xsl:text>(</xsl:text><xsl:apply-templates mode="texte"/><xsl:text>)</xsl:text>
	</xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
	<xsl:call-template name="lemmaInNote"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- template called in the context of tei:app or sometimes in the context of tei:rdgGrp that is father of
       tei:lem-->
  <!-- in order to build the contenst of the note -->
  <xsl:template name="lemmaInNote">
    <xsl:choose>
      <!-- lemme vide -->
      <xsl:when test="not(tei:lem/node())">
	<!-- we want the preceeding and following words -->
	<xsl:variable name="precTxt">
	  <xsl:value-of select="ancestor-or-self::tei:app/preceding::text()[not(normalize-space(.)='') and atilf:inEdition(.)][1]"/>
	</xsl:variable>
	<xsl:variable name="followingTxt">
	  <xsl:value-of select="ancestor-or-self::tei:app/following::text()[not(normalize-space(.)='') and atilf:inEdition(.)][1]"/>
	</xsl:variable>
	<xsl:value-of select="tokenize($precTxt, ' ')[not(normalize-space(.)='')][last()]"/><xsl:text> </xsl:text><xsl:value-of select="tokenize($followingTxt, ' ')[not(normalize-space(.)='')][1]"/>
	<xsl:text> </xsl:text><xsl:copy-of select="atilf:ecrireManuscrits(tei:lem/@wit)"/>

      </xsl:when>
      <xsl:otherwise>
	<xsl:variable name="lemContent">
	  <xsl:apply-templates select="tei:lem" mode="texte"/>
	</xsl:variable>
	<xsl:choose>
	  <xsl:when test="count(tokenize($lemContent, ' ')) &gt; 3">
	    <xsl:value-of select="tokenize($lemContent, ' ')[1]"/><xsl:text>...</xsl:text><xsl:value-of select="tokenize($lemContent, ' ')[last()]"/>
	  </xsl:when>
	  <xsl:otherwise>
	    <xsl:copy-of select="$lemContent"/>
	  </xsl:otherwise>
	</xsl:choose>
	<xsl:text>~~</xsl:text><xsl:copy-of select="atilf:ecrireManuscrits(tei:lem/@wit)"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>


  <xsl:template name="appNoteContents">
    <xsl:for-each select="tei:rdg[not(@xml:lang='lat')] | tei:rdgGrp[not(tei:lem)]">
      <xsl:choose>
	<xsl:when test="node()">
	  <xsl:choose>
	    <xsl:when test="not(../tei:lem/node())">
	      	<xsl:variable name="precTxt">
		  <xsl:value-of select="ancestor-or-self::tei:app/preceding::text()[not(normalize-space(.)='') and atilf:inEdition(.)][1]"/>
		</xsl:variable>
		<xsl:variable name="followingTxt">
		  <xsl:value-of select="ancestor-or-self::tei:app/following::text()[not(normalize-space(.)='') and atilf:inEdition(.)][1]"/>
		</xsl:variable>
		<xsl:value-of select="tokenize($precTxt, ' ')[not(normalize-space(.)='')][last()]"/>
		<xsl:text> </xsl:text>
		<xsl:apply-templates select="node()"/>
		<xsl:text> </xsl:text>
		<xsl:value-of select="tokenize($followingTxt, ' ')[not(normalize-space(.)='')][1]"/>
	    </xsl:when>
	    <xsl:otherwise>
	      <xsl:apply-templates select="node()"/>
	    </xsl:otherwise>
	  </xsl:choose>
	</xsl:when>
	<xsl:otherwise>
	  <xsl:copy-of select="$manquant"/>
	</xsl:otherwise>
      </xsl:choose>
      <xsl:text> </xsl:text>
      <xsl:copy-of select="atilf:ecrireManuscrits(@wit)"/>
      <xsl:if test="not(position()=last())">
	<xsl:text> </xsl:text>
      </xsl:if>
      <xsl:if test="following-sibling::*[1]/self::tei:note">
	<xsl:text> (</xsl:text><xsl:apply-templates select="following::*[1]/self::tei:note/node()"/><xsl:text> )</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:for-each select="tei:rdg[@xml:lang='lat']">
      <xsl:text>, </xsl:text>
      <hi rend="ital">lat.</hi>
      <xsl:text> </xsl:text>
      <xsl:apply-templates select="node()"/>
      <xsl:if test="following-sibling::*[1]/self::tei:note">
	<xsl:text> (</xsl:text>
	<xsl:apply-templates select="following::*[1]/self::tei:note/node()"/>
	<xsl:text> )</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!--<xsl:template match="tei:cb[@source='#B']">
    <note place="margin"><hi rend="small9"><hi rend="sc">[<xsl:value-of select="substring(@n, 1, string-length(@n)-1)"/></hi><hi rend='ital'><xsl:value-of select="substring(@n, string-length(@n), string-length(@n))"/></hi>]</hi> <xsl:if test="@corresp"><hi rend="small10">[<xsl:value-of select="substring(@corresp, 2)"/>]</hi></xsl:if></note>
  </xsl:template>-->


  <!--<xsl:template match="tei:cb">
      <note place="margin"><hi rend="small9"><hi rend="sc">[<xsl:value-of select="substring(@n, 1, string-length(@n)-1)"/></hi><hi rend='ital'><xsl:value-of select="substring(@n, string-length(@n), string-length(@n))"/></hi>]</hi> <xsl:if test="@corresp"><hi rend="small10">[<xsl:value-of select="replace(replace(@corresp, '#', ''), '_', ' ')"/>]</hi></xsl:if></note>
  </xsl:template>-->

  <xsl:template match="tei:pb">
    <xsl:text>[</xsl:text><xsl:value-of select="@n"/><xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="tei:cb">
    <xsl:text>[</xsl:text><xsl:value-of select="preceding::tei:pb[1]/@n"/><hi rend="exp"><xsl:value-of select="@n"/></hi><xsl:text>]</xsl:text>
  </xsl:template>
  
  <xsl:template match="tei:note[@resp='scribe']">
    <hi rend="underline"><xsl:apply-templates/></hi>
  </xsl:template>


  <xsl:template match="tei:note[not(@*)]">
    <xsl:copy>
      <xsl:attribute name="resp"><xsl:text>editor</xsl:text></xsl:attribute>
      <xsl:apply-templates/>
    </xsl:copy>
  </xsl:template>


  <xsl:template match="tei:note[@type='apparat']">
    <xsl:text>*</xsl:text><note place="margin"><xsl:apply-templates/></note>
  </xsl:template>

  
  <!--<xsl:template match="tei:note[@type='apparat']">
    <note place="margin"><xsl:apply-templates/></note>
  </xsl:template>
  -->
  <!--...................................................................... -->
      
  <!-- mode texte for instance, in this mode, an <app> is reduced to its lem -->
  <xsl:template match="*" mode="texte">
    <xsl:apply-templates mode="texte"/>
  </xsl:template>

  <xsl:template match="tei:app" mode="texte">
    <xsl:apply-templates select="tei:lem | tei:rdgGrp/tei:lem" mode="texte"/>
  </xsl:template>

  <xsl:template match="text()" mode="texte">
    <xsl:value-of select="replace(replace(.,'&#x0a;', ' '), '#', '\\#')"/>
  </xsl:template>

  <xsl:template match="tei:hi" mode="texte">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="texte"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="tei:said" mode="texte">
    <xsl:text>"</xsl:text>
    <xsl:apply-templates mode="texte"/>
    <xsl:text>"</xsl:text>
  </xsl:template>
  
  <xsl:template match="@*" mode="texte">
    <xsl:copy/>
  </xsl:template>
  
  <xsl:template match="tei:choice">
    <xsl:apply-templates select="tei:expan/node()"/>
  </xsl:template>

  <xsl:template match="tei:ex">
    <hi rend="ital"><xsl:apply-templates/></hi>
  </xsl:template>

  

  
  <xsl:template match="tei:div[not(tei:head)]">
    <xsl:copy>
      <xsl:copy-of select="@*"/>
      <head><xsl:text>Chapitre  </xsl:text><xsl:value-of select="@n"/></head>
      <xsl:apply-templates/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="tei:note[@type='notecritique'] | tei:note[@type='critique']">
    <note place="footB"><xsl:apply-templates/></note>
  </xsl:template>


  <xsl:template match="tei:c">
    <hi rend="bold"><xsl:apply-templates/></hi>
  </xsl:template>

  <xsl:template match="tei:app">
    <!--<xsl:apply-templates select="tei:lem"/>-->
    <xsl:variable name="lemWit" select="tei:lem/@wit"/>
    <xsl:variable name="place">
      <xsl:choose>
	<xsl:when test="contains(concat(' ', $lemWit, ' '), concat('#', $manuscritDeBase1, ' ')) or
			contains(concat(' ', $lemWit, ' '), concat('#', $manuscritDeBase2, ' '))
		or ancestor::tei:lem[not(contains(@wit, 'V'))]">
	  <xsl:text>footB</xsl:text>
	</xsl:when>
	<xsl:otherwise>
	  <xsl:text>footA</xsl:text>
	</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="lemTxt">
      <xsl:value-of select="tei:lem/descendant::text()"/>
    </xsl:variable>
    <xsl:variable name="rdgTxt">
      <xsl:value-of select="tei:rdg/descendant::text()"/>
    </xsl:variable>
    <xsl:if test="$place='footA'">
      <xsl:if test="not($lemTxt=$rdgTxt)">
	<xsl:text>[</xsl:text>
      </xsl:if>
    </xsl:if>
    <seg type="segApp" xml:id="{generate-id()}"><xsl:apply-templates select="tei:lem"/></seg>
    <xsl:if test="$place='footA'">
      <xsl:if test="not($lemTxt=$rdgTxt)">
	<xsl:text>]</xsl:text>
      </xsl:if>
    </xsl:if>
    <note place="{$place}" target="{concat('#', generate-id())}"><xsl:apply-templates select="tei:lem" mode="texte"/>
    <xsl:if test="$place='footA'">
      <xsl:text> </xsl:text>
      <xsl:choose>
	<xsl:when test="tei:lem/@source = 'éd.' or tei:lem/@source = '#éd.'">
	  <hi rend="ital"><xsl:text>éd.</xsl:text></hi>
	</xsl:when>
	<xsl:otherwise>
	  <xsl:copy-of select="atilf:ecrireManuscrits(tei:lem/@wit)"/>
	</xsl:otherwise>
      </xsl:choose>
    </xsl:if><xsl:text> ] </xsl:text>
    <xsl:for-each select="tei:rdg">
      <xsl:apply-templates mode="inRdg"/>
      <xsl:if test="not(node())">
	<hi rend="ital"><xsl:text>mq </xsl:text></hi>
      </xsl:if>
      <xsl:text> </xsl:text>
      <xsl:copy-of select="atilf:ecrireManuscrits(@wit)"/>
      <xsl:if test="not(position()=last())">
	<xsl:text> ; </xsl:text>
      </xsl:if>
    </xsl:for-each>
    </note>
  </xsl:template>


  <xsl:template match="tei:supplied">
    <xsl:text>SUPPLIED[</xsl:text><seg type="segApp" xml:id="{generate-id()}"><xsl:apply-templates/></seg><xsl:text>]</xsl:text>
    <note place="footA" target="{concat('#', generate-id())}"><xsl:apply-templates mode="texte"/><xsl:text> ] </xsl:text><hi rend="ital"><xsl:text>mq </xsl:text></hi><xsl:copy-of select="atilf:ecrireManuscrits(V2)"/></note>
  </xsl:template>

  
  <xsl:template match="tei:p[@n]">
    <xsl:copy>
      <xsl:copy-of select="@*"/>
      <note place="margin"><xsl:value-of select="replace(@n, 'P', '§')"/></note>
      <xsl:apply-templates/>
    </xsl:copy>
  </xsl:template>
  
   <xsl:template match="tei:said[atilf:saidGuilOuTiret(.)] | tei:seg[@rendition='dialogue']">
   <xsl:if test="not(descendant::tei:c)">
     <xsl:choose>
       <xsl:when test="atilf:isFirstSaid(.)">
	 <xsl:text>«</xsl:text>
       </xsl:when>
       <xsl:otherwise>
	 <xsl:text>\Fpar --</xsl:text>
       </xsl:otherwise>
     </xsl:choose>
   </xsl:if>
   <xsl:apply-templates/>
   <xsl:choose>
     <xsl:when test="atilf:isLastSaid(.)">
       <xsl:text>»</xsl:text>
     </xsl:when>
     <xsl:otherwise>
       <!--<xsl:value-of select="atilf:isLastSaidDebug(.)"/>-->
     </xsl:otherwise>
   </xsl:choose>
 </xsl:template>


 <xsl:template match="*" mode="inRdg">
   <xsl:copy>
     <xsl:apply-templates select="@* | node()" mode="inRdg"/>
   </xsl:copy>
 </xsl:template>

 <xsl:template match="tei:add[@place='above']" mode="inRdg">
   <hi rend="exp"><xsl:apply-templates mode="inRdg"/></hi>
 </xsl:template>
 
 <xsl:template match="@*" mode="inRdg">
   <xsl:copy/>
 </xsl:template>

 <xsl:template match="text()"  mode="inRdg">
   <xsl:value-of select="replace(replace(.,'&#x0a;', ' '), '#', '\\#')"/>
 </xsl:template>

 <xsl:template match="tei:app" mode="inRdg">
   <xsl:apply-templates select="tei:lem" mode="inRdg"/>
   <xsl:text> (</xsl:text>
   <xsl:for-each select="tei:rdg">
     <xsl:if test="not(text())">
       <hi rend="ital"><xsl:text>mq </xsl:text></hi>
     </xsl:if>
     <xsl:apply-templates mode="inRdg"/>
     <xsl:text> </xsl:text>
     <xsl:copy-of select="atilf:ecrireManuscrits(@wit)"/>
     <xsl:if test="not(position()=last())">
       <xsl:text> ; </xsl:text>
     </xsl:if>
   </xsl:for-each>
   <xsl:text>) </xsl:text>
 </xsl:template>

 <xsl:template match="tei:note[@type='notecritique']" mode="inRdg">
   <note place="footB"><xsl:apply-templates/></note>
 </xsl:template>
 
 <xsl:template match="tei:num">
   <xsl:text>·</xsl:text><hi rend="sc"><xsl:apply-templates/></hi><xsl:text>·</xsl:text>
 </xsl:template>

 <xsl:template match="tei:seg[@ana='chanson']">
   <xsl:text>{\itshape </xsl:text><xsl:apply-templates/><xsl:text>}</xsl:text>
 </xsl:template>

 <xsl:template match="tei:lg">
   <!--<xsl:text>\\
   </xsl:text>-->
   <!--<xsl:text>\vspace{0.1cm}</xsl:text>-->
   <xsl:apply-templates/>
   <!--<xsl:text>\vspace{0.1cm}</xsl:text>-->
 </xsl:template>

 <xsl:template match="tei:l">
     <xsl:text>\\
     </xsl:text>
   <xsl:apply-templates/>
 </xsl:template>


 <xsl:template match="tei:hi[@rend='latin']">
   <hi rend="sc">
     <xsl:apply-templates/>
   </hi>
 </xsl:template>


 <xsl:template match="tei:del"  mode="inRdg">
   <xsl:text>›</xsl:text><xsl:apply-templates/><xsl:text>‹</xsl:text>
 </xsl:template>

 <xsl:template match="tei:num" mode="inRdg">
    <xsl:text>·</xsl:text><hi rend="sc"><xsl:apply-templates/></hi><xsl:text>·</xsl:text>
 </xsl:template>

   <xsl:template match="tei:add" mode="inRdg">
    <xsl:choose>
      <xsl:when test="@place='above'">
	<hi rend="exp"><xsl:apply-templates/></hi>
      </xsl:when>
      <xsl:otherwise>
	<xsl:apply-templates/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>


 
</xsl:stylesheet>
