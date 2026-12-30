package;

import openfl.errors.RangeError;
import openfl.text.engine.TextElement;
import utest.Assert;

class TextElementTest extends EngineTest
{
	private function replaced(text:String, beginIndex:Int, endIndex:Int, newText:String):String
	{
		var element = new TextElement(text);
		element.replaceText(beginIndex, endIndex, newText);
		return element.text;
	}

	public function test_text()
	{
		var element = new TextElement();
		Assert.isNull(element.text);
		Assert.isNull(element.rawText);
		element.text = "abc";
		Assert.equals("abc", element.text);
		Assert.equals("abc", element.rawText);
		element.text = "";
		Assert.equals("", element.text);
		Assert.equals("", element.rawText);
		element.text = null;
		Assert.isNull(element.text);
		Assert.equals("xyz", new TextElement("xyz").text);
	}

	public function test_replaceText()
	{
		Assert.equals("Xabcdef", replaced("abcdef", 0, 0, "X"));
		Assert.equals("abcdefX", replaced("abcdef", 6, 6, "X"));
		Assert.equals("aXYdef", replaced("abcdef", 1, 3, "XY"));
		Assert.equals("acdef", replaced("abcdef", 1, 2, ""));
		Assert.equals("acdef", replaced("abcdef", 1, 2, null));
		Assert.equals("abcdef", replaced("abcdef", 2, 2, null));
		Assert.equals("abcdef", replaced("abcdef", 2, 2, ""));
		Assert.equals("", replaced("abcdef", 0, 6, null));
		Assert.equals("X", replaced("", 0, 0, "X"));
		// the text after the end is kept, also where the end comes first
		Assert.equals("abcXbcdef", replaced("abcdef", 3, 1, "X"));
	}

	public function test_replaceTextOfNull()
	{
		Assert.equals("X", replaced(null, 0, 0, "X"));
		Assert.isNull(replaced(null, 0, 0, null));
		Assert.equals("", replaced(null, 0, 0, ""));
		assertError(RangeError, 2006, function() replaced(null, 0, 1, "X"));
		assertError(RangeError, 2006, function() replaced(null, 1, 1, ""));
		assertError(RangeError, 2006, function() replaced(null, -1, -1, null));
	}

	public function test_replaceNothingOutOfRange()
	{
		// the indices of nothing are not looked at
		for (index in [-100, -1, 4, 100])
		{
			Assert.equals("abc", replaced("abc", index, index, ""));
			Assert.equals("abc", replaced("abc", index, index, null));
			Assert.equals("", replaced("", index, index, ""));
			assertError(RangeError, 2006, function() replaced("abc", index, index, "X"));
			assertError(RangeError, 2006, function() replaced("abc", index, index + 1, ""));
		}
	}

	public function test_replaceTextOutOfRange()
	{
		for (range in [[-1, 2], [0, 7], [7, 7], [5, 100], [-1, -1], [100, 100], [2, -1], [7, 0]])
		{
			var element = new TextElement("abcdef");
			assertError(RangeError, 2006, function() element.replaceText(range[0], range[1], "X"));
			Assert.equals("abcdef", element.text);
		}
	}
}
