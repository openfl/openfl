package;

import openfl.errors.ArgumentError;
import openfl.errors.Error;
import openfl.errors.IllegalOperationError;
import openfl.errors.RangeError;
import openfl.events.Event;
import openfl.text.StyleSheet;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatAlign;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives, unless a comment says otherwise.
**/
class TextFieldRichTextTest extends Test
{
	private static inline var ATTRIBUTES = 'underline="false" url="" target="" align="left" leftMargin="0" rightMargin="0" indent="0" leading="0" blockIndent="0" kerning="false" letterSpacing="0" display="block"';

	private var textField:TextField;

	private function setup():Void
	{
		textField = new TextField();
		textField.multiline = true;
		textField.defaultTextFormat = new TextFormat("Arial", 12);
		textField.text = "0123";
	}

	private function insert(attributes:String, body:String = "(Q)"):TextFormat
	{
		setup();
		textField.insertXMLText(1, 2, '<flashrichtext version="1"><textformat $attributes>$body</textformat></flashrichtext>');
		return textField.getTextFormat(1, 2);
	}

	private function insertBody(body:String):String
	{
		insert("", body);
		return textField.getRawText();
	}

	private function assertRuns(expected:String):Void
	{
		Assert.equals(expected, [
			for (run in textField.getTextRuns()) run.beginIndex + "-" + run.endIndex + ":" + run.textFormat.size
		].join(" "));
	}

	private function assertParseError(richText:String, beginIndex:Int = 1):Void
	{
		try
		{
			textField.insertXMLText(beginIndex, 2, richText);
			Assert.fail(richText);
		}
		catch (error:Error)
		{
			Assert.equals(2138, error.errorID);
		}

		Assert.equals("0123", textField.getRawText());
	}

	private function assertRangeError(beginIndex:Int, endIndex:Int):Void
	{
		try
		{
			textField.insertXMLText(beginIndex, endIndex, '<flashrichtext version="1"><textformat>(Q)</textformat></flashrichtext>');
			Assert.fail('$beginIndex, $endIndex');
		}
		catch (error:RangeError)
		{
			Assert.equals(2006, error.errorID);
		}

		#if flash
		// Flash inserts the text before it finds that the index is too high
		textField.text = "0123";
		#end
		Assert.equals("0123", textField.getRawText());
	}

	public function test_getRawText()
	{
		Assert.equals("", new TextField().getRawText());
		textField.text = "a\nb\rc";
		Assert.equals("a\nb\nc", textField.getRawText());
		textField.displayAsPassword = true;
		Assert.equals("a\nb\nc", textField.getRawText());
		textField.displayAsPassword = false;
		textField.htmlText = "a<b>b</b>&lt;";
		Assert.equals("ab<", textField.getRawText());
	}

	public function test_getXMLText()
	{
		textField.text = "a<b>&\"\nc";
		textField.setTextFormat(new TextFormat("Times New Roman", 20, 0xFF0000, true, true), 1, 3);

		Assert.equals('<flashrichtext version="1">\n'
			+ '  <textformat font="Arial" size="12" color="0" bold="false" italic="false" $ATTRIBUTES>(a)</textformat>\n'
			+ '  <textformat font="Times New Roman" size="20" color="16711680" bold="true" italic="true" $ATTRIBUTES>(&lt;b)</textformat>\n'
			+ '  <textformat font="Arial" size="12" color="0" bold="false" italic="false" $ATTRIBUTES>(&gt;&amp;"\nc)</textformat>\n'
			+ '</flashrichtext>', textField.getXMLText());

		Assert.equals('<flashrichtext version="1">\n'
			+ '  <textformat font="Times New Roman" size="20" color="16711680" bold="true" italic="true" $ATTRIBUTES>(b)</textformat>\n'
			+ '</flashrichtext>', textField.getXMLText(2, 3));
	}

	public function test_getXMLText_attributes()
	{
		var format = new TextFormat("Arial", 12, 0, false, false, true, "a?b&\"c\"<d>", "_blank", TextFormatAlign.CENTER, 1, 2, 3, 4);
		format.blockIndent = 5;
		format.kerning = true;
		format.letterSpacing = 1.5;
		format.bullet = true;
		format.tabStops = [1, 2];
		textField.setTextFormat(format);

		Assert.equals('<flashrichtext version="1">\n'
			+
			'  <textformat font="Arial" size="12" color="0" bold="false" italic="false" underline="true" url="a?b&amp;&quot;c&quot;&lt;d>" target="_blank" align="center" leftMargin="1" rightMargin="2" indent="3" leading="4" blockIndent="5" kerning="true" letterSpacing="1.5" display="block">(0123)</textformat>\n'
			+ '</flashrichtext>', textField.getXMLText());
	}

	public function test_getXMLText_empty()
	{
		Assert.equals('<flashrichtext version="1"/>', new TextField().getXMLText());
		Assert.equals('<flashrichtext version="1"/>', textField.getXMLText(2, 2));
	}

	public function test_insertXMLText()
	{
		textField.text = "0123456789";
		var xml = '<flashrichtext version="1"><textformat size="30" bold="true">(XY)</textformat></flashrichtext>';
		textField.insertXMLText(2, 4, xml);
		Assert.equals("01XY456789", textField.getRawText());
		assertRuns("0-2:12 2-4:30 4-10:12");
		Assert.isTrue(textField.getTextFormat(2, 4).bold);
		Assert.isFalse(textField.getTextFormat(4, 5).bold);

		// The other way round, and past the end
		textField.text = "0123456789";
		textField.insertXMLText(4, 2, xml, true);
		Assert.equals("01XY456789", textField.getRawText());
		textField.insertXMLText(5, 20, xml);
		Assert.equals("01XY4XY", textField.getRawText());
		textField.insertXMLText(7, 7, xml);
		Assert.equals("01XY4XYXY", textField.getRawText());
		assertRuns("0-2:12 2-4:30 4-5:12 5-9:30");
	}

	public function test_insertXMLText_runs()
	{
		textField.insertXMLText(4, 4,
			'<flashrichtext version="1"><textformat size="30">(XY)</textformat> <textformat size="8" bold="true">(Z)</textformat></flashrichtext>');
		Assert.equals("0123XYZ", textField.getRawText());
		assertRuns("0-4:12 4-6:30 6-7:8");
	}

	// What the XML does not set is as it is before the text or, where text is replaced, after it
	public function test_insertXMLText_inherits()
	{
		var xml = '<flashrichtext version="1"><textformat>(Q)</textformat></flashrichtext>';
		textField.text = "0123456789";
		textField.setTextFormat(new TextFormat("Arial", 20), 0, 4);
		textField.setTextFormat(new TextFormat("Arial", 30), 4, 10);
		textField.insertXMLText(4, 4, xml);
		assertRuns("0-5:20 5-11:30");
		textField.insertXMLText(0, 0, xml);
		#if flash
		assertRuns("0-6:20 6-12:30");
		#else
		// OpenFL gives text at the very start the default format, as replaceText() does
		assertRuns("0-1:12 1-6:20 6-12:30");
		#end
		textField.insertXMLText(2, 7, xml);
		Assert.equals("30", Std.string(textField.getTextFormat(2, 3).size));
	}

	public function test_insertXMLText_body()
	{
		Assert.equals("0Q23", insertBody("Q"));
		Assert.equals("0Q23", insertBody(" Q "));
		Assert.equals("0Q23", insertBody("\n(Q)\n"));
		Assert.equals("0 Q 23", insertBody("( Q )"));
		Assert.equals("0(Q)23", insertBody("((Q))"));
		Assert.equals("023", insertBody("()"));
		Assert.equals("023", insertBody("(Q"));
		Assert.equals("023", insertBody("Q)"));
		Assert.equals("0a)23", insertBody("(a)b"));
		Assert.equals("0a<&A23", insertBody("(a&lt;&amp;&#65;)"));
		Assert.equals("0Q23", insertBody("<![CDATA[(Q)]]>"));
		Assert.equals("0ab\nc23", insertBody("(a&#13;b&#10;c)"));
	}

	public function test_insertXMLText_elements()
	{
		textField.insertXMLText(0, 1,
			'<?xml version="1.0"?><flashrichtext version="1"><x><textformat>(P)</textformat></x></flashrichtext>');
		Assert.equals("P123", textField.getRawText());

		// Only its version tells what the XML is
		textField.insertXMLText(0, 1, '<a version="1"><textformat>(Z)</textformat></a>');
		Assert.equals("Z123", textField.getRawText());

		// Without a run, the range goes
		for (xml in [
			'<flashrichtext version="1"/>',
			'<flashrichtext version="1"></flashrichtext>',
			'<flashrichtext version="1">(Q)</flashrichtext>',
			'<flashrichtext version="1"><b>(Q)</b></flashrichtext>',
			'<textformat version="1">(Q)</textformat>'
		])
		{
			textField.text = "0123";
			textField.insertXMLText(1, 3, xml);
			Assert.equals("03", textField.getRawText());
			textField.insertXMLText(9, 50, xml);
			textField.insertXMLText(-1, 1, xml);
			textField.insertXMLText(1, -1, xml);
			Assert.equals("03", textField.getRawText());
		}
	}

	public function test_insertXMLText_attributes()
	{
		var format = insert('font="Times New Roman" size="30" color="255" bold="true" italic="true" underline="true" url="http://a" target="_blank" align="right" '
			+ 'leftMargin="3" rightMargin="4" indent="-5" leading="7" blockIndent="6" kerning="true" bullet="true" letterSpacing="2.5"');

		Assert.equals("Times New Roman", format.font);
		Assert.equals(30, format.size);
		Assert.equals(255, format.color);
		Assert.isTrue(format.bold);
		Assert.isTrue(format.italic);
		Assert.isTrue(format.underline);
		Assert.equals("http://a", format.url);
		Assert.equals("_blank", format.target);
		Assert.isTrue(format.align == TextFormatAlign.RIGHT);
		Assert.equals(3, format.leftMargin);
		Assert.equals(4, format.rightMargin);
		Assert.equals(-5, format.indent);
		Assert.equals(7, format.leading);
		Assert.equals(6, format.blockIndent);
		Assert.isTrue(format.kerning);
		Assert.isTrue(format.bullet);
		Assert.equals(2.5, format.letterSpacing);

		format = insert('font=""');
		Assert.equals("Arial", format.font);
		Assert.equals(12, format.size);
		Assert.equals(0, format.color);
		Assert.isFalse(format.bold);
		Assert.isTrue(format.align == TextFormatAlign.LEFT);
	}

	public function test_insertXMLText_numbers()
	{
		Assert.equals(14, insert('size="13.7"').size);
		Assert.equals(1, insert('size="0"').size);
		Assert.equals(1, insert('size="-4"').size);
		Assert.equals(1, insert('size=""').size);
		Assert.equals(1, insert('size="abc"').size);
		Assert.equals(0xFF0000, insert('color="0xff0000"').color);
		Assert.equals(0xFF0000, insert('color="16711680"').color);
		Assert.equals(0, insert('color="#ff0000"').color);
		Assert.equals(0, insert('color="red"').color);
		Assert.equals(0, insert('leading="x"').leading);
		Assert.equals(-3, insert('leftMargin="-3"').leftMargin);
	}

	public function test_insertXMLText_flags()
	{
		for (value in ["false", "TRUE", "1", "0", ""])
		{
			var format = insert('bold="$value" italic="$value" underline="$value"');
			Assert.isFalse(format.bold);
			Assert.isFalse(format.italic);
			Assert.isFalse(format.underline);
		}

		#if !flash
		// Flash reads any text but none as true for these two, so that the "false" of getXMLText() turns kerning on
		var format = insert('kerning="false" bullet="false"');
		Assert.isFalse(format.kerning);
		Assert.isFalse(format.bullet);
		#end
	}

	public function test_insertXMLText_align()
	{
		for (value in ["", "x", "RIGHT"])
		{
			try
			{
				insert('align="$value"');
				Assert.fail(value);
			}
			catch (error:ArgumentError)
			{
				Assert.equals(2008, error.errorID);
			}

			#if !flash
			// Flash has replaced the text by then
			Assert.equals("0123", textField.getRawText());
			#end
		}
	}

	public function test_insertXMLText_parseError()
	{
		assertParseError(null);
		assertParseError("");
		assertParseError("hello");
		assertParseError("<a/>");
		assertParseError("<flashrichtext/>");
		assertParseError('<flashrichtext version="2"><textformat>(Z)</textformat></flashrichtext>');
		assertParseError('<flashrichtext version="1.0"><textformat>(Z)</textformat></flashrichtext>');
		assertParseError("x", -1);
		#if !flash
		// Flash has TypeError #1085 for this, that of its XML class
		assertParseError('<flashrichtext version="1"><textformat>(a');
		#end
	}

	public function test_insertXMLText_range()
	{
		assertRangeError(-1, 2);
		assertRangeError(0, -1);
		assertRangeError(5, 6);
	}

	public function test_insertXMLText_styleSheet()
	{
		textField.styleSheet = new StyleSheet();

		try
		{
			textField.insertXMLText(-1, 1, '<flashrichtext version="1"><textformat>(Q)</textformat></flashrichtext>');
			Assert.fail();
		}
		catch (error:IllegalOperationError)
		{
			Assert.equals(2009, error.errorID);
		}

		try
		{
			textField.insertXMLText(0, 1, "x");
			Assert.fail();
		}
		catch (error:Error)
		{
			Assert.equals(2138, error.errorID);
		}
	}

	public function test_insertXMLText_limits()
	{
		var xml = '<flashrichtext version="1"><textformat>(ABC&#10;DEF)</textformat></flashrichtext>';
		var changes = 0;
		textField.addEventListener(Event.CHANGE, function(event) changes++);
		textField.maxChars = 5;
		textField.restrict = "0-9";
		textField.multiline = false;
		textField.insertXMLText(1, 3, xml);
		Assert.equals("0ABC\nDEF3", textField.getRawText());
		Assert.equals(0, changes);
	}

	public function test_insertXMLText_pasting()
	{
		var xml = '<flashrichtext version="1"><textformat size="30">(ABCDEF)</textformat></flashrichtext>';

		var expected = ["0123", "0123", "01A23", "01AB23", "01ABC23"];

		for (i in 0...expected.length)
		{
			setup();
			textField.maxChars = i + 3;
			textField.insertXMLText(2, 2, xml, true);
			Assert.equals(expected[i], textField.getRawText());
		}

		assertRuns("0-2:12 2-5:30 5-7:12");
		textField.maxChars = 5;
		textField.text = "0123";
		textField.insertXMLText(1, 3, xml, true);
		Assert.equals("0ABC3", textField.getRawText());
		textField.multiline = false;
		textField.restrict = "0-9";
		textField.maxChars = 0;
		textField.text = "01";
		textField.insertXMLText(1, 1, '<flashrichtext version="1"><textformat>(a&#10;b)</textformat></flashrichtext>', true);
		Assert.equals("0a\nb1", textField.getRawText());
	}

	public function test_insertXMLText_selection()
	{
		textField.text = "0123456789";
		textField.setSelection(3, 5);
		textField.insertXMLText(0, 1, '<flashrichtext version="1"><textformat>(AB)</textformat><textformat>(CD)</textformat></flashrichtext>');
		Assert.equals("ABCD123456789", textField.getRawText());
		Assert.equals(3, textField.selectionBeginIndex);
		Assert.equals(5, textField.selectionEndIndex);
		Assert.equals(5, textField.caretIndex);
		#if !flash
		// Not asked of Flash: replaceText() does so
		textField.setSelection(12, 13);
		textField.insertXMLText(0, 13, '<flashrichtext version="1"><textformat>(AB)</textformat></flashrichtext>');
		Assert.equals(2, textField.selectionBeginIndex);
		Assert.equals(2, textField.caretIndex);
		#end
	}

	// The whole text takes the format, new text does not
	public function test_insertXMLText_defaultTextFormat()
	{
		textField.insertXMLText(0, 4, '<flashrichtext version="1"><textformat size="30">(ABCD)</textformat></flashrichtext>');
		assertRuns("0-4:30");
		Assert.equals(12, textField.defaultTextFormat.size);

		textField.text = "";
		textField.insertXMLText(0, 0, '<flashrichtext version="1"><textformat size="30">(ABCD)</textformat></flashrichtext>');
		assertRuns("0-4:30");
		Assert.equals(12, textField.defaultTextFormat.size);
	}

	public function test_roundTrip()
	{
		textField.text = " a<&\n\"b ";
		textField.setTextFormat(new TextFormat("Times New Roman", 20, 0xFF8000, true, false, true, "http://a?b=1&c=2"), 0, 3);
		var xml = textField.getXMLText();
		var other = new TextField();
		other.multiline = true;
		other.insertXMLText(0, 0, xml);
		Assert.equals(" a<&\n\"b ", other.getRawText());
		#if !flash
		// Flash turns kerning on
		Assert.equals(xml, other.getXMLText());
		#end
	}
}
