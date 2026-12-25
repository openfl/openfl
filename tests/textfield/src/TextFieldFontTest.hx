package;

import openfl.errors.Error;
import openfl.text.Font;
import openfl.text.FontStyle;
import openfl.text.TextField;
import utest.Assert;
import utest.Test;
#if sys
import sys.FileSystem;
#end

// The expected values are what AIR 32 gives, for fonts of the same names that it had embedded
#if !flash
@:access(openfl.text.Font)
#end
class TextFieldFontTest extends Test
{
	public function test_isFontCompatible_unknown()
	{
		Assert.isFalse(TextField.isFontCompatible("No Such Font", FontStyle.REGULAR));
		Assert.isFalse(TextField.isFontCompatible("", FontStyle.REGULAR));
		Assert.isFalse(TextField.isFontCompatible(null, FontStyle.REGULAR));
		Assert.isFalse(TextField.isFontCompatible("No Such Font", null));
	}

	#if !flash
	public function test_isFontCompatible()
	{
		Font.registerFont(createFont("Compatible Regular", FontStyle.REGULAR));
		Assert.isTrue(TextField.isFontCompatible("Compatible Regular", FontStyle.REGULAR));
		Assert.isTrue(TextField.isFontCompatible("compatible regular", "REGULAR"));
		Assert.isTrue(TextField.isFontCompatible("Compatible Regular", ""));
		Assert.isTrue(TextField.isFontCompatible("Compatible Regular", null));
		Assert.isFalse(TextField.isFontCompatible("Compatible Regular", FontStyle.BOLD));
		Assert.isFalse(TextField.isFontCompatible("Compatible Regular", FontStyle.ITALIC));
		Assert.isFalse(TextField.isFontCompatible("Compatible Regular", FontStyle.BOLD_ITALIC));

		Font.registerFont(createFont("Compatible Bold", FontStyle.BOLD));
		Assert.isTrue(TextField.isFontCompatible("Compatible Bold", FontStyle.BOLD));
		Assert.isFalse(TextField.isFontCompatible("Compatible Bold", FontStyle.REGULAR));

		// As on HTML5, where the browser does not tell the style
		Font.registerFont(createFont("Compatible Unknown", null));
		Assert.isTrue(TextField.isFontCompatible("Compatible Unknown", FontStyle.REGULAR));
		Assert.isFalse(TextField.isFontCompatible("Compatible Unknown", FontStyle.BOLD));
	}

	private function createFont(name:String, style:FontStyle):Font
	{
		var font = new Font();
		font.fontName = name;
		font.fontStyle = style;
		// There is no file to read either from
		font.__initialized = true;
		return font;
	}
	#end

	#if (sys && lime_cffi && !flash)
	// A font of the system, which a text field has found by its file, is not an embedded one
	public function test_isFontCompatible_system()
	{
		var path = "assets/fonts/NotoMono-Regular.ttf";
		var depth = 0;
		while (!FileSystem.exists(path) && depth++ < 8)
		{
			// OpenFL's own font, from wherever under the repository the suite runs
			path = "../" + path;
		}

		var textField = new TextField();
		textField.defaultTextFormat = new openfl.text.TextFormat(path, 12);
		textField.text = "abc";
		Assert.isTrue(textField.textWidth > 0);

		var font = Font.fromFile(path);
		Assert.notNull(font);
		Assert.isFalse(TextField.isFontCompatible(font.fontName, FontStyle.REGULAR));
		Font.registerFont(font);
		Assert.isTrue(TextField.isFontCompatible(font.fontName, FontStyle.REGULAR));
	}
	#end

	public function test_getImageReference()
	{
		var textField = new TextField();
		textField.htmlText = "<p>abc</p>";
		Assert.isNull(textField.getImageReference("a"));
		Assert.isNull(textField.getImageReference(""));

		var id = 0;
		try
		{
			textField.getImageReference(null);
		}
		catch (e:Error)
		{
			id = e.errorID;
		}
		Assert.equals(2007, id);
	}
}
