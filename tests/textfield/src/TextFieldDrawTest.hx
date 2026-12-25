package;

#if (!flash && lime && ((js && html5) || lime_cairo))
import openfl.display.BitmapData;
import openfl.geom.Rectangle;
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

	// Where the caret is, which is all that differs between a field that shows it and one that does not
	private function getCaret(index:Int):Rectangle
	{
		textField.setSelection(index, index);
		textField.__showCursor = false;
		var without = draw();
		textField.__showCursor = true;
		var with = draw();
		textField.__stopCursorTimer();

		var difference:Dynamic = with.compare(without);
		if (!#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (difference, BitmapData)) return new Rectangle();
		return (difference : BitmapData).getColorBoundsRect(0xFFFFFFFF, 0, false);
	}

	private function createFormat(size:Int, leading:Int = 0):TextFormat
	{
		var format = new TextFormat(TestFont.getSans(), size, 0);
		format.leading = leading;
		return format;
	}

	private function getCaretOf(text:String, index:Int, format:TextFormat):Rectangle
	{
		textField.defaultTextFormat = format;
		textField.text = text;
		return getCaret(index);
	}

	// In AIR 32 as well, the caret is as high as its line, whatever the format of the field or of the letters beside it
	public function test_caret_line()
	{
		var small = getCaretOf("abc", 1, createFormat(12));
		var big = getCaretOf("abc", 1, createFormat(30));
		Assert.isTrue(small.height > 5);
		Assert.isTrue(big.height > small.height + 10);

		textField.defaultTextFormat = createFormat(12);
		textField.text = "abc";
		textField.setTextFormat(createFormat(30));
		Assert.equals(big.height, getCaret(1).height);

		textField.defaultTextFormat = createFormat(30);
		textField.text = "abc";
		textField.setTextFormat(createFormat(12));
		Assert.equals(small.height, getCaret(1).height);

		textField.defaultTextFormat = createFormat(12);
		textField.text = "ab\ncde\nfg";
		textField.setTextFormat(createFormat(30), 4, 5);
		var first = getCaret(1);
		var second = getCaret(3);
		var third = getCaret(8);
		Assert.equals(small.height, first.height);
		Assert.equals(small.height, third.height);
		// The line may start between two pixels
		Assert.isTrue(Math.abs(big.height - second.height) <= 1, '${second.height} instead of ${big.height}');
		Assert.isTrue(second.y > first.bottom && third.y > second.bottom);
	}

	// Leading is no part of the caret, nor is it in AIR 32
	public function test_caret_leading()
	{
		var height = getCaretOf("abc\nde", 1, createFormat(20)).height;
		var emptyHeight = getCaretOf("", 0, createFormat(20)).height;
		Assert.equals(height, getCaretOf("abc\nde", 1, createFormat(20, 10)).height);
		Assert.equals(height, getCaretOf("abc\nde", 1, createFormat(20, -5)).height);
		Assert.equals(emptyHeight, getCaretOf("", 0, createFormat(20, 10)).height);
		Assert.isTrue(Math.abs(height - emptyHeight) <= 1);
	}

	public function test_caret_emptyLine()
	{
		var height = getCaretOf("abc", 1, createFormat(20)).height;
		Assert.isTrue(Math.abs(height - getCaretOf("abc\n", 4, createFormat(20)).height) <= 1);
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
