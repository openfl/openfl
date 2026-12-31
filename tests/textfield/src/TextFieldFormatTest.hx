package;

import openfl.errors.RangeError;
import openfl.text.AntiAliasType;
import openfl.text.GridFitType;
import openfl.text.TextField;
import openfl.text.TextFormat;
import utest.Assert;
import utest.Test;

/**
	The formats that text has and gets, and what editing it does to them. The
	values are those of AIR 32.
**/
class TextFieldFormatTest extends Test
{
	private function createTextField(text:String):TextField
	{
		var textField = new TextField();
		textField.text = text;
		return textField;
	}

	private function getSizes(textField:TextField):String
	{
		return [for (i in 0...textField.length) Std.string(textField.getTextFormat(i, i + 1).size)].join(" ");
	}

	private function assertOutOfBounds(call:Void->Void, message:String, ?pos:haxe.PosInfos):Void
	{
		try
		{
			call();
			Assert.fail(message + " throws no error", pos);
		}
		catch (e:RangeError)
		{
			Assert.equals(2006, e.errorID, message, pos);
		}
	}

	public function test_setTextFormat_keepsDefault()
	{
		var textField = createTextField("abc");
		textField.setTextFormat(new TextFormat(null, 20));
		Assert.equals("20 20 20", getSizes(textField));
		Assert.equals(12, textField.defaultTextFormat.size);
		textField.text = "xy";
		Assert.equals("12 12", getSizes(textField));
	}

	public function test_defaultTextFormat_keepsText()
	{
		var textField = createTextField("abc");
		textField.defaultTextFormat = new TextFormat(null, 20);
		Assert.equals("12 12 12", getSizes(textField));
		Assert.equals(20, textField.defaultTextFormat.size);

		// It is for the text that is set from then on, be it the same
		textField.text = "abc";
		Assert.equals("20 20 20", getSizes(textField));
	}

	public function test_defaultTextFormat_ofEmptyText()
	{
		var textField = createTextField("");
		textField.defaultTextFormat = new TextFormat(null, 20);
		textField.appendText("ab");
		Assert.equals("20 20", getSizes(textField));
	}

	public function test_defaultTextFormat_isCopied()
	{
		var textField = createTextField("a");
		var format = new TextFormat(null, 20);
		format.tabStops = [10, 20];
		textField.defaultTextFormat = format;
		format.size = 30;
		format.tabStops.push(30);
		Assert.equals(20, textField.defaultTextFormat.size);
		Assert.equals("10,20", textField.defaultTextFormat.tabStops.join(","));
		textField.defaultTextFormat.size = 40;
		textField.defaultTextFormat.tabStops.push(40);
		Assert.equals(20, textField.defaultTextFormat.size);
		Assert.equals("10,20", textField.defaultTextFormat.tabStops.join(","));
	}

	public function test_defaultTextFormat_values()
	{
		var format = new TextField().defaultTextFormat;
		Assert.equals(12, format.size);
		Assert.equals(0, format.color);
		Assert.isFalse(format.bold);
		Assert.isFalse(format.kerning);
		Assert.equals("", format.url);
		Assert.equals("", format.target);
		Assert.equals(0, format.tabStops.length);
	}

	public function test_setTextFormat_ranges()
	{
		var large = new TextFormat(null, 20);

		var textField = createTextField("abcd");
		textField.setTextFormat(large, 1);
		Assert.equals("12 20 12 12", getSizes(textField));

		textField = createTextField("abcd");
		textField.setTextFormat(large, 1, -1);
		Assert.equals("12 20 12 12", getSizes(textField));

		textField = createTextField("abcd");
		textField.setTextFormat(large, -1, 2);
		Assert.equals("20 20 12 12", getSizes(textField));

		textField = createTextField("abcd");
		textField.setTextFormat(large, 1, 3);
		Assert.equals("12 20 20 12", getSizes(textField));

		// one that begins at its end or after it changes nothing
		textField = createTextField("abcd");
		textField.setTextFormat(large, 2, 2);
		textField.setTextFormat(large, 3, 1);
		Assert.equals("12 12 12 12", getSizes(textField));
	}

	public function test_setTextFormat_overOtherRanges()
	{
		var textField = createTextField("abcdef");
		textField.setTextFormat(new TextFormat(null, 20), 1, 3);
		textField.setTextFormat(new TextFormat(null, 30), 4, 5);
		Assert.equals("12 20 20 12 30 12", getSizes(textField));

		var bold = new TextFormat();
		bold.bold = true;
		textField.setTextFormat(bold, 2, 5);
		Assert.equals("12 20 20 12 30 12", getSizes(textField));
		Assert.equals("false false true true true false", [for (i in 0...6) Std.string(textField.getTextFormat(i, i + 1).bold)].join(" "));

		textField.setTextFormat(new TextFormat(null, 12), 1, 5);
		Assert.equals("12 12 12 12 12 12", getSizes(textField));
	}

	public function test_setTextFormat_values()
	{
		var textField = createTextField("a");
		textField.setTextFormat(new TextFormat(null, 0, 0xFF123456));
		Assert.equals(1, textField.getTextFormat().size);
		Assert.equals(0x123456, textField.getTextFormat().color);
	}

	public function test_setTextFormat_outOfBounds()
	{
		var textField = createTextField("abcd");
		var format = new TextFormat(null, 20);
		assertOutOfBounds(function() textField.setTextFormat(format, 4, 5), "4 to 5");
		assertOutOfBounds(function() textField.setTextFormat(format, 0, 5), "0 to 5");
		assertOutOfBounds(function() textField.setTextFormat(format, -2, 1), "-2 to 1");
		assertOutOfBounds(function() textField.setTextFormat(format, 1, -2), "1 to -2");
		assertOutOfBounds(function() textField.setTextFormat(format, 4), "4");
		Assert.equals("12 12 12 12", getSizes(textField));
	}

	public function test_getTextFormat_ranges()
	{
		var textField = createTextField("abcd");
		textField.setTextFormat(new TextFormat(null, 20), 1, 2);
		Assert.isNull(textField.getTextFormat().size);
		Assert.equals(20, textField.getTextFormat(1).size);
		Assert.equals(12, textField.getTextFormat(2, 4).size);
		Assert.isNull(textField.getTextFormat(1, 3).size);
		Assert.isNull(textField.getTextFormat(-1, 2).size);
		Assert.equals(12, textField.getTextFormat(-1, 1).size);
		// also what is only in the middle counts
		Assert.isNull(textField.getTextFormat(0, 4).size);
		Assert.equals(false, textField.getTextFormat(0, 4).bold);
		Assert.isNull(textField.getTextFormat(2, 2).size);
		Assert.isNull(textField.getTextFormat(3, 1).bold);
	}

	public function test_getTextFormat_outOfBounds()
	{
		var textField = createTextField("abcd");
		assertOutOfBounds(function() textField.getTextFormat(4), "4");
		assertOutOfBounds(function() textField.getTextFormat(0, 5), "0 to 5");
		assertOutOfBounds(function() textField.getTextFormat(-2, 1), "-2 to 1");
		assertOutOfBounds(function() textField.getTextFormat(1, -2), "1 to -2");
	}

	public function test_lines_outOfBounds()
	{
		var textField = createTextField("abcd");
		assertOutOfBounds(function() textField.getLineOffset(-1), "getLineOffset");
		assertOutOfBounds(function() textField.getLineText(-1), "getLineText");
	}

	public function test_appendText_format()
	{
		var textField = createTextField("abc");
		textField.setTextFormat(new TextFormat(null, 20), 2, 3);
		textField.appendText("de");
		Assert.equals("12 12 20 20 20", getSizes(textField));
	}

	public function test_replaceText_keepsSelection()
	{
		var textField = createTextField("abcdef");
		textField.setSelection(1, 3);
		textField.replaceText(4, 6, "x");
		Assert.equals("abcdx", textField.text);
		Assert.equals(1, textField.selectionBeginIndex);
		Assert.equals(3, textField.selectionEndIndex);
	}

	public function test_textColor()
	{
		var textField = createTextField("abc");
		textField.setTextFormat(new TextFormat(null, null, 0x00FF00), 1, 2);
		textField.textColor = 0xFF123456;
		Assert.equals(0x123456, textField.textColor);
		Assert.equals(0x123456, textField.getTextFormat().color);
	}

	public function test_backgroundAndBorderColor()
	{
		var textField = new TextField();
		textField.backgroundColor = 0xFF123456;
		textField.borderColor = 0xFF654321;
		Assert.equals(0x123456, textField.backgroundColor);
		Assert.equals(0x654321, textField.borderColor);
	}

	public function test_sharpness()
	{
		var textField = new TextField();
		Assert.equals(0, textField.sharpness);
		textField.sharpness = 401;
		Assert.equals(400, textField.sharpness);
		textField.sharpness = -401;
		Assert.equals(-400, textField.sharpness);
		textField.sharpness = 399;
		Assert.equals(399, textField.sharpness);
	}

	public function test_antiAliasType()
	{
		var textField = new TextField();
		Assert.equals(AntiAliasType.NORMAL, textField.antiAliasType);
		textField.antiAliasType = ADVANCED;
		Assert.equals(AntiAliasType.ADVANCED, textField.antiAliasType);
		textField.antiAliasType = NORMAL;
		Assert.equals(AntiAliasType.NORMAL, textField.antiAliasType);
	}

	public function test_gridFitType()
	{
		var textField = new TextField();
		Assert.equals(GridFitType.PIXEL, textField.gridFitType);
		textField.gridFitType = SUBPIXEL;
		Assert.equals(GridFitType.SUBPIXEL, textField.gridFitType);
		textField.gridFitType = NONE;
		Assert.equals(GridFitType.NONE, textField.gridFitType);
	}
}
