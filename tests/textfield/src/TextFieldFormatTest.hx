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
}
