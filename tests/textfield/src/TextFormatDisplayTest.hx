package;

import openfl.errors.TypeError;
import openfl.text.StyleSheet;
import openfl.text.TextField;
import openfl.text.TextFormat;
import openfl.text.TextFormatDisplay;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives.
**/
class TextFormatDisplayTest extends Test
{
	public function test_constants()
	{
		Assert.equals("block", (TextFormatDisplay.BLOCK : Dynamic));
		Assert.equals("inline", (TextFormatDisplay.INLINE : Dynamic));
	}

	public function test_display()
	{
		var format = new TextFormat();
		Assert.equals("block", (format.display : Dynamic));

		format.display = TextFormatDisplay.INLINE;
		Assert.equals("inline", (format.display : Dynamic));
		format.display = cast "none";
		Assert.equals("none", (format.display : Dynamic));
		format.display = TextFormatDisplay.BLOCK;
		Assert.equals("block", (format.display : Dynamic));

		for (value in ["INLINE", "", "table"])
		{
			format.display = TextFormatDisplay.BLOCK;
			format.display = cast value;
			Assert.isNull(format.display);
		}
	}

	public function test_display_null()
	{
		var format = new TextFormat();
		format.display = TextFormatDisplay.INLINE;

		try
		{
			format.display = null;
			Assert.fail();
		}
		catch (error:TypeError)
		{
			Assert.equals(2007, error.errorID);
		}

		Assert.equals("inline", (format.display : Dynamic));
	}

	// A text field does not take it over
	public function test_textField()
	{
		var format = new TextFormat("Arial", 20);
		format.display = TextFormatDisplay.INLINE;

		var textField = new TextField();
		textField.defaultTextFormat = format;
		textField.text = "abc";
		textField.setTextFormat(format, 0, 2);

		Assert.equals("block", (textField.defaultTextFormat.display : Dynamic));
		Assert.equals("block", (textField.getTextFormat(0, 1).display : Dynamic));
		Assert.equals("block", (textField.getTextRuns()[0].textFormat.display : Dynamic));
	}

	#if !flash
	public function test_clone()
	{
		var format = new TextFormat();
		format.display = TextFormatDisplay.INLINE;
		Assert.equals("inline", (format.clone().display : Dynamic));
		format.display = "other";
		Assert.isNull(format.clone().display);
	}
	#end

	public function test_transform()
	{
		var styleSheet = new StyleSheet();
		Assert.equals("none", (styleSheet.transform({display: "none"}).display : Dynamic));
		Assert.equals("inline", (styleSheet.transform({display: "inline"}).display : Dynamic));
		Assert.equals("block", (styleSheet.transform({display: "block"}).display : Dynamic));
		Assert.isNull(styleSheet.transform({display: "bogus"}).display);
		Assert.equals("block", (styleSheet.transform({}).display : Dynamic));
		Assert.equals("block", (styleSheet.transform({display: null}).display : Dynamic));
		Assert.equals("block", (styleSheet.transform({display: ""}).display : Dynamic));
	}
}
