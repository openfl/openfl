package;

import openfl.display.Loader;
import openfl.display.Sprite;
import openfl.errors.TypeError;
import openfl.text.StaticText;
import openfl.text.TextField;
import openfl.text.TextSnapshot;
import utest.Assert;
import utest.Test;

/**
	Expected values are what Adobe AIR 32 gives for a container without static
	text. What it does with static text follows the ActionScript 3.0 reference.
**/
#if !flash
@:access(openfl.text.StaticText)
#end
class TextSnapshotTest extends Test
{
	private function assertEmpty(snapshot:TextSnapshot):Void
	{
		Assert.equals(0, snapshot.charCount);
		Assert.equals(-1, snapshot.findText(0, "a", false));
		Assert.isFalse(snapshot.getSelected(0, 1));
		Assert.equals("", snapshot.getSelectedText());
		Assert.equals("", snapshot.getSelectedText(true));
		Assert.equals("", snapshot.getText(0, 1));
		Assert.equals("", snapshot.getText(0, 1, true));
		Assert.equals(0, snapshot.getTextRunInfo(0, 1).length);
		Assert.equals(-1.0, snapshot.hitTestTextNearPos(0, 0));
		Assert.equals(-1.0, snapshot.hitTestTextNearPos(0, 0, 5));
		snapshot.setSelectColor();
		snapshot.setSelectColor(0xFF0000);
		snapshot.setSelected(0, 1, true);
		Assert.isFalse(snapshot.getSelected(0, 1));
	}

	public function test_withoutStaticText()
	{
		var sprite = new Sprite();
		assertEmpty(sprite.textSnapshot);
		assertEmpty(new Loader().textSnapshot);

		// The text of other objects is not in it
		var textField = new TextField();
		textField.text = "abc";
		sprite.addChild(textField);
		assertEmpty(sprite.textSnapshot);
		Assert.isFalse(sprite.textSnapshot == sprite.textSnapshot);
	}

	public function test_findText_null()
	{
		try
		{
			new Sprite().textSnapshot.findText(0, null, true);
			Assert.fail();
		}
		catch (error:TypeError)
		{
			Assert.equals(2007, error.errorID);
		}
	}

	#if !flash
	private function createSnapshot():TextSnapshot
	{
		var sprite = new Sprite();
		for (text in ["Hello", null, "World", ""])
		{
			var staticText = new StaticText();
			staticText.text = text;
			sprite.addChild(staticText);
			sprite.addChild(new Sprite());
		}

		var inner = new Sprite();
		var staticText = new StaticText();
		staticText.text = "inner";
		inner.addChild(staticText);
		sprite.addChild(inner);

		return sprite.textSnapshot;
	}

	public function test_getText()
	{
		var snapshot = createSnapshot();
		Assert.equals(10, snapshot.charCount);
		Assert.equals("HelloWorld", snapshot.getText(0, 10));
		Assert.equals("Hello\nWorld", snapshot.getText(0, 10, true));
		Assert.equals("loWo", snapshot.getText(3, 7));
		Assert.equals("lo\nWo", snapshot.getText(3, 7, true));
		Assert.equals("World", snapshot.getText(5, 100, true));
		Assert.equals("HelloWorld", snapshot.getText(-3, 100));

		// At least one character
		Assert.equals("e", snapshot.getText(1, 1));
		Assert.equals("e", snapshot.getText(1, 0));
		Assert.equals("", snapshot.getText(10, 12));
	}

	public function test_findText()
	{
		var snapshot = createSnapshot();
		Assert.equals(2, snapshot.findText(0, "l", true));
		Assert.equals(8, snapshot.findText(4, "l", true));
		Assert.equals(4, snapshot.findText(-1, "oW", true));
		Assert.equals(-1, snapshot.findText(0, "OW", true));
		Assert.equals(4, snapshot.findText(0, "OW", false));
		Assert.equals(-1, snapshot.findText(5, "OW", false));
		Assert.equals(-1, snapshot.findText(0, "", true));
	}

	public function test_setSelected()
	{
		var snapshot = createSnapshot();
		Assert.isFalse(snapshot.getSelected(0, 10));
		snapshot.setSelected(3, 7, true);
		Assert.isTrue(snapshot.getSelected(0, 10));
		Assert.isFalse(snapshot.getSelected(0, 3));
		Assert.isTrue(snapshot.getSelected(3, 3));
		Assert.isTrue(snapshot.getSelected(6, 20));
		Assert.isFalse(snapshot.getSelected(7, 20));
		Assert.equals("loWo", snapshot.getSelectedText());
		Assert.equals("lo\nWo", snapshot.getSelectedText(true));
		snapshot.setSelected(4, 4, false);
		Assert.equals("lWo", snapshot.getSelectedText());
		snapshot.setSelected(-2, 50, true);
		Assert.equals("HelloWorld", snapshot.getSelectedText());
	}
	#end
}
