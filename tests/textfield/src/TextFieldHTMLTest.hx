package;

import openfl.display.BitmapData;
import openfl.geom.Rectangle;
import openfl.text.StyleSheet;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import utest.Assert;
import utest.Test;

// What Adobe's player makes of HTML, and the HTML that it writes
class TextFieldHTMLTest extends Test
{
	// The font of a text without one, for which AIR has the Mac's own
	private static var DEFAULT_FONT:String = #if air openfl.system.Capabilities.os.indexOf("Mac") == 0 ? "Times Roman" : #end "Times New Roman";

	private function assertRuns(expected:String, html:String, css:String = null, singleLine:Bool = false, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected, getRuns(createTextField(html, css, singleLine)), null, pos);
	}

	private function createTextField(html:String, css:String = null, singleLine:Bool = false):TextField
	{
		var textField = new TextField();
		textField.multiline = !singleLine;
		if (css != null) textField.styleSheet = createStyleSheet(css);
		textField.htmlText = html;
		return textField;
	}

	private function createStyleSheet(css:String):StyleSheet
	{
		var styleSheet = new StyleSheet();
		styleSheet.parseCSS(css);
		return styleSheet;
	}

	// The text with the runs that differ from the default format, such as "ab [1-2 b 20]"
	private function getRuns(textField:TextField):String
	{
		var result = textField.text.split("\r").join("\n");

		for (run in textField.getTextRuns())
		{
			var format = getFormat(run.textFormat);
			if (format != "") result += " [" + run.beginIndex + "-" + run.endIndex + format + "]";
		}

		return result;
	}

	private function getFormat(format:TextFormat):String
	{
		var result = "";
		if (format.font != DEFAULT_FONT) result += " " + format.font;
		if (format.size != 12) result += " " + format.size;
		if (format.color != 0) result += " #" + StringTools.hex(format.color, 6);
		if (format.bold) result += " b";
		if (format.italic) result += " i";
		if (format.underline) result += " u";
		if (format.url != "") result += " url=" + format.url;
		if (format.target != "") result += " target=" + format.target;
		if (format.align != TextFormatAlign.LEFT) result += " " + format.align;
		if (format.bullet) result += " bullet";
		if (format.leftMargin != 0) result += " leftMargin=" + format.leftMargin;
		if (format.rightMargin != 0) result += " rightMargin=" + format.rightMargin;
		if (format.indent != 0) result += " indent=" + format.indent;
		if (format.blockIndent != 0) result += " blockIndent=" + format.blockIndent;
		if (format.leading != 0) result += " leading=" + format.leading;
		if (format.tabStops != null && format.tabStops.length > 0) result += " tabStops=" + format.tabStops.join(",");
		if (format.letterSpacing != 0) result += " letterSpacing=" + format.letterSpacing;
		if (format.kerning) result += " kerning";
		return result;
	}

	public function test_tags()
	{
		assertRuns("abcd [1-2 b] [2-3 b i] [3-4 b]", "a<b>b<i>c</i>d");
		assertRuns("ab [0-1 u]", "<U>a</u>b");
		assertRuns("a b", "<foo>a</foo><img src='x'> <strong>b</strong>");
		assertRuns("ab [0-1 b]", "<b/>a</b>b");
	}

	public function test_closingTag()
	{
		// It counts only if it closes the tag that was opened last
		assertRuns("abc [0-1 b] [1-3 b i]", "<b>a<i>b</b>c");
		assertRuns("abc", "a</b>b</foo>c");
		assertRuns("abcd [1-2 b] [2-3 b i] [3-4 b]", "a<b>b<i>c</b></i>d");
	}

	public function test_attributes()
	{
		assertRuns("a [0-1 20 #FF0000]", "<font  SIZE = '20'\n color=\"#ff0000\" >a</font>");
		assertRuns("a [0-1 20 #FF0000]", "<font size='20'color='#ff0000'>a</font>");
		assertRuns("a [0-1 14]", "<font size='20' size='14'>a</font>");
		assertRuns("a [0-1 url=x>y]", "<a href='x>y'>a</a>");
		assertRuns("a [0-1 url=x&y\"]", "<a href='x&amp;y&quot;'>a</a>");
	}

	public function test_fontTag()
	{
		assertRuns("a [0-1 Arial,Verdana]", "<font face='Arial,Verdana'>a</font>");
		assertRuns("abc [0-1 20] [1-2 23] [2-3 15]", "<font size='20'>a<font size='+3'>b</font></font><font size='+3'>c</font>");
		assertRuns("ab [0-1 20] [1-2 17]", "<font size='20'>a<font size='-3'>b</font></font>");
		assertRuns("a [0-1 1]", "<font size='0'>a</font>");
		assertRuns("a", "<font size='x'>a</font>");
		assertRuns("a [0-1 20]", "<font size='20px'>a</font>");
		assertRuns("a [0-1 #000F00]", "<font color='#f00'>a</font>");
		assertRuns("a", "<font color='red'>a</font>");
		assertRuns("a [0-1 letterSpacing=1.5 kerning]", "<font letterspacing='1.5' kerning='1'>a</font>");
	}

	public function test_link()
	{
		assertRuns("abc [0-1 url=x target=y] [1-2 url=z target=y] [2-3 url=x target=y]", "<a href='x' target='y'>a<a href='z'>b</a>c</a>");
		assertRuns("a", "<a href=''>a</a>");
		assertRuns("a", "<a>a</a>");
	}

	public function test_paragraph()
	{
		assertRuns("a\nb\nc", "<p>a</p><p>b</p>c");
		assertRuns("abc", "<p>a</p><p>b</p>c", null, true);
		assertRuns("ab\nc", "a<p>b</p>c");
		assertRuns("a\nb\nc [0-2 center] [2-4 right]", "<p align='CENTER'>a</p><p align='right'>b</p>c");
		assertRuns("a", "<p align='x'>a");
	}

	public function test_paragraphEndFormat()
	{
		// The end of a paragraph is in the default format, or in that of the last font tag that was closed
		assertRuns("a\nd [0-1 b center] [1-2 center]", "<b><p align='center'>a</p></b>d");
		assertRuns("a\nd [0-1 20 center] [1-2 center]", "<font size='20'><p align='center'>a</p></font>d");
		assertRuns("a\nd [0-2 20 center]", "<p align='center'><font size='20'>a</font></p>d");
		assertRuns("ab\nd [0-1 20] [2-3 20]", "<p><font size='20'>a</font>b</p>d");
		assertRuns("a\n\nb\n [0-5 Arial 20]",
			"<P><FONT FACE='Arial' SIZE='20'>a</FONT></P><P><FONT FACE='Arial' SIZE='20'></FONT></P><P><FONT FACE='Arial' SIZE='20'>b</FONT></P>");
	}

	public function test_paragraphWithOpenTag()
	{
		assertRuns("a\nb [0-1 b]", "<p><b>a</p>b");
	}

	public function test_break()
	{
		assertRuns("a\nb", "a<br>b");
		assertRuns("a\nb", "a<br/>b");
		assertRuns("ab", "a<br>b", null, true);
		assertRuns("ab", "a</br>b");
		assertRuns("a\nb", "a\nb", null, true);
		assertRuns("a\tb", "a<tab>b");
	}

	public function test_list()
	{
		assertRuns("a\nb\nc\nd [2-6 bullet]", "a<li>b</li><li>c</li>d");
		assertRuns("abcd [1-3 bullet]", "a<li>b</li><li>c</li>d", null, true);
		assertRuns("a\nb\n [0-4 bullet]", "<ul><li>a</li><li>b</li></ul>");
	}

	public function test_bullet()
	{
		var textField = new TextField();
		textField.multiline = true;
		#if !flash
		textField.defaultTextFormat = new TextFormat(TestFont.getSans());
		#end
		textField.htmlText = "<li>i</li>i<li></li><li>i i</li>";
		textField.width = 45;
		textField.height = 200;
		textField.wordWrap = true;
		#if flash
		// It tells the place of a character only on the stage
		flash.Lib.current.addChild(textField);
		#end
		Assert.equals("i\ni\n\ni i\n", textField.text.split("\r").join("\n"));

		// The text of an item is 36 pixels further in
		Assert.equals(38, textField.getCharBoundaries(0).x);
		Assert.equals(2, textField.getCharBoundaries(2).x);
		Assert.equals(38, textField.getCharBoundaries(5).x);
		Assert.equals(38, textField.getCharBoundaries(7).x);

		// Its bullet is drawn in the middle of that, beside its first line, if it has any text
		var bitmapData = new BitmapData(45, 200, false, 0xFFFFFF);
		bitmapData.draw(textField);
		var bullets = [];

		for (line in 0...4)
		{
			var y = Math.round(textField.getLineMetrics(0).height) * line + 2;
			var left = bitmapData.clone();
			left.fillRect(new Rectangle(28, 0, 17, 200), 0xFFFFFF);
			left.fillRect(new Rectangle(0, 0, 45, y), 0xFFFFFF);
			left.fillRect(new Rectangle(0, y + textField.getLineMetrics(0).height, 45, 200), 0xFFFFFF);
			var ink = left.getColorBoundsRect(0xFFFFFF, 0xFFFFFF, false);
			bullets.push(ink.width == 0 ? "none" : ink.x < 18 ? "text" : "bullet");
		}

		Assert.equals("bullet text none bullet", bullets.join(" "));
		#if flash
		flash.Lib.current.removeChild(textField);
		#end
	}

	public function test_textFormatTag()
	{
		assertRuns("a [0-1 leftMargin=1 rightMargin=2 indent=3 blockIndent=4 leading=5 tabStops=10,20]",
			"<textformat leftmargin='1' rightmargin='2' indent='3' blockindent='4' leading='5' tabstops='10,20'>a</textformat>");
		assertRuns("a [0-1 leftMargin=-1 indent=-3 leading=-5]", "<textformat leftmargin='-1' rightmargin='x' indent='-3' leading='-5'>a</textformat>");
	}

	public function test_entities()
	{
		assertRuns("<b>&\"'", "&lt;b&gt;&amp;&QUOT;&apos;");
		assertRuns("AAA", "&#65;&#x41;&#65x;");
		assertRuns("<b>a", "&#60;b&#62;a");
		assertRuns("&copy;&#;&amp &", "&copy;&#;&amp;amp &");
		#if !neko
		assertRuns("\u00A0a", "&nbsp;a");
		#end
	}

	public function test_commentsAndDeclarations()
	{
		assertRuns("ab", "a<!-- <b> - > -->b");
		assertRuns("ab", "a<![CDATA[<b>x</b>]]>b");
		assertRuns("ab", "<?xml version='1.0'?><!DOCTYPE html>ab");
		assertRuns("a", "a<!-- b");
	}

	#if !flash
	public function test_malformedTag()
	{
		// Flash ends the text there, OpenFL doesn't
		assertRuns("ab [0-1 b]", "<b foo>a</b>b");
		assertRuns("ab", "<font color=#FF0000>a</font>b");
		assertRuns("ab [0-1 #FF0000]", "<font foo color='#FF0000'>a</font>b");
		assertRuns("a  b c [5-6 b]", "a < b <b>c</b>");
		assertRuns("ab", "a<b");
	}

	public function test_extensions()
	{
		assertRuns("a [0-1 i]", "<em>a</em>");
		assertRuns("a [0-1 #FF0000 b]", "<b>a</b>", "b { color: #FF0000}");
		assertRuns("ab [1-2 #FF0000]", "a<span class='x'>b</span>", "p.x { color: #0000FF} span.x { color: #FF0000}");
	}
	#end

	public function test_condenseWhite()
	{
		var textField = new TextField();
		textField.multiline = true;
		textField.condenseWhite = true;

		textField.htmlText = "  a   b \n c <b>  d  </b> <br>  e\t f <p>  g </p>  h ";
		Assert.equals("a b c d \ne f g \nh  [6-8 b]", getRuns(textField));

		textField.htmlText = "<ul>\n<li>a</li>\n <li> b </li>\n</ul>\n";
		Assert.equals("a\nb \n [0-5 bullet]", getRuns(textField));

		textField.htmlText = "b&#32;&#32;c\r\n\r\nd";
		Assert.equals("b  c d", getRuns(textField));
	}

	public function test_styleSheet()
	{
		assertRuns("a\nb [0-2 #FF0000]", "<p>a</p>b", "p { color: #FF0000}");
		assertRuns("abc [1-2 #FF0000]", "a<span class='x'>b</span>c", ".x { color: #FF0000}");
		// A class comes after the tag, and attributes after both
		assertRuns("a\n [0-2 20 #FF0000]", "<p class='x'>a</p>", ".x { color: #FF0000} p { color: #00FF00; font-size: 20}");
		assertRuns("a [0-1 #00FF00]", "<font color='#00FF00' class='x'>a</font>", ".x { color: #FF0000}");
		assertRuns("a\n [0-2 right]", "<p align='right'>a</p>", "p { text-align: center}");
		assertRuns("ab", "<foo>a</foo>b", "p { color: #FF0000}");
	}

	public function test_styleSheetWithLink()
	{
		assertRuns("abcd [1-2 #FF0000 b url=x] [3-4 #FF0000 b]", "a<a href='x'>b</a>c<a>d</a>",
			"a:link { color: #FF0000} a { color: #0000FF; font-weight: bold} a:hover { color: #00FF00}");
	}

	public function test_styleSheetWithCustomTag()
	{
		// It is a block, which ends its line even without multiline
		assertRuns("a\nb [0-2 #FF0000]", "<foo>a</foo>b", "foo { color: #FF0000}");
		assertRuns("a\nb [0-2 #FF0000]", "<foo>a</foo>b", "foo { color: #FF0000}", true);
		assertRuns("ab [0-1 #FF0000]", "<foo>a</foo>b", "foo { color: #FF0000; display: inline}");
		assertRuns("a\nc [1-2 #FF0000]", "a<foo>b</foo>c", "foo { color: #FF0000; display: none}");
		// One that ends after another one that is in it adds no other line end
		assertRuns("abc\nde [0-1 #FF0000] [1-4 20 #FF0000] [4-5 #FF0000]", "<foo>a<bar>bc</bar>d</foo>e", "foo { color: #FF0000} bar { font-size: 20}");
		assertRuns("a\nb [0-1 #FF0000]", "<foo><p>a</p></foo>b", "foo { color: #FF0000}");
		assertRuns("a\nb [0-2 #FF0000]", "<p><foo>a</foo></p>b", "foo { color: #FF0000}");
		assertRuns("a\n\nb [0-3 #FF0000]", "<foo>a\n</foo>b", "foo { color: #FF0000}");
	}

	public function test_setStyleSheet()
	{
		var textField = createTextField("<p>a</p>b");
		textField.styleSheet = createStyleSheet("p { color: #FF0000}");
		Assert.equals("a\nb\n [1-2 #FF0000] [3-4 #FF0000]", getRuns(textField));

		textField.htmlText = "<p>a</p>b";
		textField.styleSheet = createStyleSheet("p { color: #00FF00}");
		Assert.equals("a\nb [0-2 #00FF00]", getRuns(textField));
		Assert.equals("<p>a</p>b", textField.htmlText);

		// The text keeps its formats
		textField.styleSheet = null;
		Assert.equals("a\nb [0-2 #00FF00]", getRuns(textField));
		Assert.isTrue(textField.htmlText.indexOf('COLOR="#00FF00"') != -1);
	}

	public function test_setTextWithStyleSheet()
	{
		var textField = new TextField();
		textField.multiline = true;
		textField.styleSheet = createStyleSheet("p { color: #FF0000}");
		Assert.equals("", textField.htmlText);
		textField.text = "<p>a</p>b";
		Assert.equals("a\nb [0-2 #FF0000]", getRuns(textField));
		Assert.equals("<p>a</p>b", textField.htmlText);
	}

	private static var FONT:String = '<FONT FACE="$DEFAULT_FONT" SIZE="12" COLOR="#000000" LETTERSPACING="0" KERNING="0">';

	private function assertHTML(expected:String, html:String, ?pos:haxe.PosInfos):Void
	{
		Assert.equals(expected, createTextField(html).htmlText, null, pos);
	}

	public function test_getHTMLText()
	{
		assertHTML("", "");
		assertHTML('<P ALIGN="LEFT">${FONT}a</FONT></P>', "a");
		assertHTML('<P ALIGN="LEFT">${FONT}a</FONT></P><P ALIGN="CENTER">${FONT}b</FONT></P>', "a<br><p align='center'>b</p>");
		assertHTML('<P ALIGN="LEFT">$FONT</FONT></P>', "<br>");
		assertHTML('<LI>${FONT}a</FONT></LI>', "<li>a</li>");
		assertHTML('<P ALIGN="LEFT">${FONT}&lt;b&gt;&amp;&quot;&apos;</FONT></P>', "&lt;b&gt;&amp;&quot;&apos;");
		assertHTML('<P ALIGN="LEFT">${FONT}a<A HREF="x" TARGET="y"><B><I><U>b</U></I></B></A>c</FONT></P>', "a<a href='x' target='y'><u><i><b>b</b></i></u></a>c");
		assertHTML('<TEXTFORMAT LEFTMARGIN="1" RIGHTMARGIN="2" INDENT="3" LEADING="4" BLOCKINDENT="5" TABSTOPS="10,20"><P ALIGN="LEFT">${FONT}a</FONT></P></TEXTFORMAT>',
			"<textformat leftmargin='1' rightmargin='2' indent='3' leading='4' blockindent='5' tabstops='10,20'>a</textformat>");
	}

	public function test_getHTMLTextWithFonts()
	{
		// Only what is new is written for a font within another one
		assertHTML('<P ALIGN="LEFT">${FONT}a<FONT SIZE="20">b</FONT>c</FONT></P>', "a<font size='20'>b</font>c");
		assertHTML('<P ALIGN="LEFT">${FONT}a<FONT COLOR="#FF0000">b<FONT FACE="Arial">c<FONT FACE="$DEFAULT_FONT" COLOR="#00FF00">d</FONT></FONT>e</FONT>f</FONT></P>',
			"a<font color='#ff0000'>b<font face='Arial'>c</font></font><font color='#00ff00'>d</font><font color='#ff0000'>e</font>f");
		// One that is open is used again only for a run that looks as the one it was opened for
		assertHTML('<P ALIGN="LEFT">${FONT}a<B>b</B><FONT COLOR="#FF0000"><B>c</B><FONT COLOR="#000000"><B>d</B>e</FONT></FONT></FONT></P>',
			"a<b>b<font color='#ff0000'>c</font>d</b>e");
		// The end of the line has a format, too
		assertHTML('<P ALIGN="LEFT">${FONT}a<FONT COLOR="#FF0000"></FONT></FONT></P><P ALIGN="LEFT">${FONT}b</FONT></P>', "a<font color='#ff0000'><br></font>b");
	}

	public function test_getHTMLTextOfText()
	{
		var textField = new TextField();
		textField.text = "a<b>";
		Assert.equals('<P ALIGN="LEFT">${FONT}a&lt;b&gt;</FONT></P>', textField.htmlText);

		textField.setTextFormat(new TextFormat("Arial", 20), 1, 2);
		Assert.equals('<P ALIGN="LEFT">${FONT}a<FONT FACE="Arial" SIZE="20">&lt;</FONT>b&gt;</FONT></P>', textField.htmlText);
	}

	public function test_addToHTMLText()
	{
		var textField = new TextField();
		textField.htmlText = "a<b>b</b>";
		textField.htmlText += "c";
		Assert.equals("abc [1-2 b]", getRuns(textField));

		textField.multiline = true;
		textField.htmlText += "d";
		Assert.equals("abc\nd [1-2 b]", getRuns(textField));
	}
}
