import 'dart:convert';
import 'dart:typed_data';
import 'document_model.dart';
import 'output_formats.dart';

Uint8List hwpx(PaperSpec paper, String title, List<Uint8List> images) {
  const decl = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
  const ns =
      'xmlns:hp="http://www.hancom.co.kr/hwpml/2011/paragraph" xmlns:hs="http://www.hancom.co.kr/hwpml/2011/section" xmlns:hh="http://www.hancom.co.kr/hwpml/2011/head" xmlns:hc="http://www.hancom.co.kr/hwpml/2011/core" xmlns:ha="http://www.hancom.co.kr/hwpml/2011/app"';
  final w = (paper.width * 100).round(), h = (paper.height * 100).round();
  final files = <String, Uint8List>{'mimetype': bytes('application/hwp+zip')};
  void add(String path, String content) => files[path] = bytes(decl + content);
  add('version.xml',
      '<hv:HCFVersion xmlns:hv="http://www.hancom.co.kr/hwpml/2011/version" targetApplication="WORDPROCESSOR" major="5" minor="1" micro="0" buildNumber="1" os="1" xmlVersion="1.5" application="MONUN" appVersion="0.11.1"/>');
  add('META-INF/container.xml',
      '<ocf:container xmlns:ocf="urn:oasis:names:tc:opendocument:xmlns:container" version="1.0"><ocf:rootfiles><ocf:rootfile full-path="Contents/content.hpf" media-type="application/hwpml-package+xml"/></ocf:rootfiles></ocf:container>');
  add('META-INF/manifest.xml',
      '<manifest:manifest xmlns:manifest="urn:oasis:names:tc:opendocument:xmlns:manifest:1.0"/>');
  add('settings.xml',
      '<ha:HWPApplicationSetting $ns><ha:CaretPosition listIDRef="0" paraIDRef="0" pos="0"/></ha:HWPApplicationSetting>');
  final manifest = StringBuffer(), section = StringBuffer('<hs:sec $ns>');
  final fonts = [
    'HANGUL',
    'LATIN',
    'HANJA',
    'JAPANESE',
    'OTHER',
    'SYMBOL',
    'USER'
  ]
      .map((l) =>
          '<hh:fontface lang="$l" fontCnt="1"><hh:font id="0" face="함초롬바탕" type="TTF" isEmbedded="0"/></hh:fontface>')
      .join();
  String langs(int v) =>
      'hangul="$v" latin="$v" hanja="$v" japanese="$v" other="$v" symbol="$v" user="$v"';
  final edges = ['left', 'right', 'top', 'bottom']
      .map((k) => '<hh:${k}Border type="NONE" width="0.1 mm" color="#000000"/>')
      .join();
  add('Contents/header.xml',
      '''<hh:head $ns version="1.5" secCnt="1"><hh:beginNum page="1" footnote="1" endnote="1" pic="1" tbl="1" equation="1"/><hh:refList>
<hh:fontfaces itemCnt="7">$fonts</hh:fontfaces><hh:borderFills itemCnt="1"><hh:borderFill id="1" threeD="0" shadow="0" centerLine="NONE" breakCellSeparateLine="0"><hh:slash type="NONE" Crooked="0" isCounter="0"/><hh:backSlash type="NONE" Crooked="0" isCounter="0"/>$edges<hh:diagonal type="SOLID" width="0.1 mm" color="#000000"/></hh:borderFill></hh:borderFills>
<hh:charProperties itemCnt="1"><hh:charPr id="0" height="1000" textColor="#000000" shadeColor="none" useFontSpace="0" useKerning="0" symMark="NONE" borderFillIDRef="1"><hh:fontRef ${langs(0)}/><hh:ratio ${langs(100)}/><hh:spacing ${langs(0)}/><hh:relSz ${langs(100)}/><hh:offset ${langs(0)}/></hh:charPr></hh:charProperties>
<hh:tabProperties itemCnt="1"><hh:tabPr id="0" autoTabLeft="0" autoTabRight="0"/></hh:tabProperties>
<hh:paraProperties itemCnt="1"><hh:paraPr id="0" tabPrIDRef="0" condense="0" fontLineHeight="0" snapToGrid="1" suppressLineNumbers="0" checked="0"><hh:align horizontal="LEFT" vertical="BASELINE"/><hh:heading type="NONE" idRef="0" level="0"/><hh:breakSetting breakLatinWord="KEEP_WORD" breakNonLatinWord="BREAK_WORD" widowOrphan="0" keepWithNext="0" keepLines="0" pageBreakBefore="0" lineWrap="BREAK"/><hh:autoSpacing eAsianEng="0" eAsianNum="0"/><hh:margin>${[
    'intent',
    'left',
    'right',
    'prev',
    'next'
  ].map((e) => '<hc:$e value="0" unit="HWPUNIT"/>').join()}</hh:margin><hh:lineSpacing type="PERCENT" value="160" unit="HWPUNIT"/><hh:border borderFillIDRef="1" offsetLeft="0" offsetRight="0" offsetTop="0" offsetBottom="0" connect="0" ignoreMargin="0"/></hh:paraPr></hh:paraProperties><hh:styles itemCnt="1"><hh:style id="0" type="PARA" name="바탕글" engName="Normal" paraPrIDRef="0" charPrIDRef="0" nextStyleIDRef="0" langID="1042" lockForm="0"/></hh:styles></hh:refList><hh:compatibleDocument targetProgram="HWP201X"><hh:layoutCompatibility/></hh:compatibleDocument></hh:head>''');
  const matrix = 'e1="1" e2="0" e3="0" e4="0" e5="1" e6="0"';
  for (int i = 0; i < images.length; i++) {
    final id = 'image${i + 1}', path = 'BinData/$id.png';
    files[path] = images[i];
    manifest.write(
        '<opf:item id="$id" href="$path" media-type="image/png" isEmbeded="1"/>');
    section.write(
        '<hp:p id="$i" paraPrIDRef="0" styleIDRef="0" pageBreak="${i == 0 ? 0 : 1}" columnBreak="0" merged="0"><hp:run charPrIDRef="0">');
    if (i == 0)
      section.write(
          '''<hp:secPr id="0" textDirection="HORIZONTAL" spaceColumns="1134" tabStop="8000" tabStopVal="4000" tabStopUnit="HWPUNIT" outlineShapeIDRef="0" memoShapeIDRef="0" textVerticalWidthHead="0" masterPageCnt="0"><hp:grid lineGrid="0" charGrid="0" wonggojiFormat="0"/><hp:startNum pageStartsOn="BOTH" page="0" pic="0" tbl="0" equation="0"/><hp:visibility hideFirstHeader="0" hideFirstFooter="0" hideFirstMasterPage="0" border="SHOW_ALL" fill="SHOW_ALL" hideFirstPageNum="0" hideFirstEmptyLine="0" showLineNumber="0"/><hp:pagePr landscape="${paper.landscape ? 'NARROWLY' : 'WIDELY'}" width="${paper.landscape ? h : w}" height="${paper.landscape ? w : h}" gutterType="LEFT_ONLY"><hp:margin header="0" footer="0" gutter="0" left="0" right="0" top="0" bottom="0"/></hp:pagePr></hp:secPr><hp:ctrl><hp:colPr id="" type="NEWSPAPER" layout="LEFT" colCount="1" sameSz="1" sameGap="0"/></hp:ctrl>''');
    section.write(
        '''<hp:pic id="${10000 + i}" zOrder="$i" numberingType="PICTURE" textWrap="BEHIND_TEXT" textFlow="BOTH_SIDES" lock="0" dropcapstyle="None" href="" groupLevel="0" instid="${20000 + i}" reverse="0">
<hp:offset x="0" y="0"/><hp:orgSz width="$w" height="$h"/><hp:curSz width="$w" height="$h"/><hp:flip horizontal="0" vertical="0"/><hp:rotationInfo angle="0" centerX="${w ~/ 2}" centerY="${h ~/ 2}" rotateimage="1"/><hp:renderingInfo><hc:transMatrix $matrix/><hc:scaMatrix $matrix/><hc:rotMatrix $matrix/></hp:renderingInfo>
<hp:imgRect><hc:pt0 x="0" y="0"/><hc:pt1 x="$w" y="0"/><hc:pt2 x="$w" y="$h"/><hc:pt3 x="0" y="$h"/></hp:imgRect><hp:imgClip left="0" right="$w" top="0" bottom="$h"/><hp:inMargin left="0" right="0" top="0" bottom="0"/><hp:imgDim dimwidth="$w" dimheight="$h"/><hc:img binaryItemIDRef="$id" bright="0" contrast="0" effect="REAL_PIC" alpha="0"/>
<hp:sz width="$w" widthRelTo="ABSOLUTE" height="$h" heightRelTo="ABSOLUTE" protect="0"/><hp:pos treatAsChar="0" affectLSpacing="0" flowWithText="0" allowOverlap="1" holdAnchorAndSO="0" vertRelTo="PAPER" horzRelTo="PAPER" vertAlign="TOP" horzAlign="LEFT" vertOffset="0" horzOffset="0"/><hp:outMargin left="0" right="0" top="0" bottom="0"/><hp:shapeComment>모눈 ${i + 1}쪽</hp:shapeComment></hp:pic><hp:t/></hp:run></hp:p>''');
  }
  add('Contents/section0.xml', '$section</hs:sec>');
  final safe = const HtmlEscape(HtmlEscapeMode.element)
      .convert(title.replaceAll(RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'), ''));
  add('Contents/content.hpf',
      '''<opf:package xmlns:opf="http://www.idpf.org/2007/opf/" version="" unique-identifier="" id=""><opf:metadata><opf:title>$safe</opf:title><opf:language>ko</opf:language></opf:metadata><opf:manifest><opf:item id="header" href="Contents/header.xml" media-type="application/xml"/>$manifest<opf:item id="section0" href="Contents/section0.xml" media-type="application/xml"/><opf:item id="settings" href="settings.xml" media-type="application/xml"/></opf:manifest><opf:spine><opf:itemref idref="header" linear="yes"/><opf:itemref idref="section0" linear="yes"/></opf:spine></opf:package>''');
  files['Preview/PrvText.txt'] = bytes(title);
  files['Preview/PrvImage.png'] = images.first;
  return pack(files);
}
