package;

#if (!flash && lime && ((js && html5) || lime_cairo))
import openfl.display.BitmapData;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;
import utest.Assert;
import utest.Test;

/**
	What a text field draws, which needs a renderer that draws text
**/
@:access(openfl.text.TextField)
class TextFieldDrawTest extends Test
{
	private static inline var RED:Int = 0xFF0000;

	private var textField:TextField;

	private function setup():Void
	{
		textField = new TextField();
		textField.type = TextFieldType.INPUT;
		textField.multiline = true;
		textField.width = 200;
		textField.height = 200;
	}

	private function draw():BitmapData
	{
		textField.__dirty = true;
		textField.__setRenderDirty();
		var bitmapData = new BitmapData(200, 200, false, 0xFFFFFF);
		bitmapData.draw(textField);
		return bitmapData;
	}

	private function createFormat(size:Int, leading:Int = 0):TextFormat
	{
		var format = new TextFormat(TestFont.getSans(), size, 0);
		format.leading = leading;
		return format;
	}

	#if (haxe4 && lime_cairo && !(js && html5))
	// A letter for private use, which no font of the system has
	public function test_missingCharacter()
	{
		var missing = "\u{E000}";
		textField.defaultTextFormat = createFormat(30);
		textField.text = missing + "I";
		textField.setSelection(0, 0);
		textField.__showCursor = false;

		var expected = textField.getCharBoundaries(missing.length);
		Assert.isTrue(expected.x > 5);

		var ink = draw().getColorBoundsRect(0xFFFFFF, 0xFFFFFF, false);
		Assert.isTrue(ink.width > 0 && ink.x >= expected.x && ink.right <= expected.right + 1, 'drawn at $ink, measured at $expected');
	}

	public function test_missingCharacter_selection()
	{
		var missing = "\u{E000}";
		textField.defaultTextFormat = createFormat(30);
		textField.selectionTextColor = RED;
		textField.selectionHighlightColor = 0xFFFFFF;

		textField.text = "I";
		textField.setSelection(0, 1);
		var count = countRed(draw());
		Assert.isTrue(count > 0);

		// Only the letters that are selected are drawn again, also behind one that is not drawn
		textField.text = missing + "IH";
		textField.setSelection(missing.length, missing.length + 1);
		Assert.equals(count, countRed(draw()));
		textField.setSelection(0, missing.length);
		Assert.equals(0, countRed(draw()));
	}

	private function countRed(bitmapData:BitmapData):Int
	{
		var count = 0;
		for (y in 0...60)
		{
			for (x in 0...200)
			{
				if (bitmapData.getPixel(x, y) == RED) count++;
			}
		}
		return count;
	}
	#end
}
#end
