package;

import openfl.display.BitmapData;
import openfl.display.Stage;
import openfl.events.Event;
import openfl.events.KeyboardEvent;
import openfl.events.TextEvent;
import openfl.text.TextField;
import openfl.text.TextFieldType;
import openfl.text.TextFormat;
import openfl.ui.Keyboard;
import openfl.Lib;
import utest.Assert;
import utest.Test;
#if (!flash && lime)
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
#end

/**
	Expected values are what Adobe AIR 32 gives, unless a comment says otherwise.
	What keys do was asked of it with keys that were posted to its window.
**/
#if (!flash && lime)
@:access(openfl.display.Stage)
@:access(openfl.text.TextField)
#end
class TextFieldSelectionTest extends Test
{
	private var stage:Stage;
	private var textField:TextField;
	private var other:TextField;

	private function setup():Void
	{
		#if flash
		stage = Lib.current.stage;
		#elseif lime
		stage = TestStage.create();
		#end

		textField = createField();
		other = createField();
	}

	private function teardown():Void
	{
		if (stage == null) return;
		stage.focus = null;
		stage.removeChild(textField);
		stage.removeChild(other);
		#if !flash
		TestStage.dispose(stage);
		#end
	}

	private function createField():TextField
	{
		var textField = new TextField();
		textField.type = TextFieldType.INPUT;
		textField.multiline = true;
		textField.defaultTextFormat = new TextFormat(TestFont.getSans(), 20);
		textField.text = "0123456789";
		if (stage != null) stage.addChild(textField);
		return textField;
	}

	private function assertSelection(beginIndex:Int, endIndex:Int, caretIndex:Int, selectedText:String):Void
	{
		Assert.equals(beginIndex, textField.selectionBeginIndex);
		Assert.equals(endIndex, textField.selectionEndIndex);
		Assert.equals(caretIndex, textField.caretIndex);
		Assert.equals(selectedText, textField.selectedText);
	}

	private function countPixels(color:Int):Int
	{
		var bitmapData = new BitmapData(200, 40, false, 0xFFFFFF);
		bitmapData.draw(textField);
		var count = 0;

		for (y in 0...bitmapData.height)
		{
			for (x in 0...bitmapData.width)
			{
				if (bitmapData.getPixel(x, y) == color) count++;
			}
		}

		return count;
	}

	public function test_selectedText()
	{
		Assert.equals("", new TextField().selectedText);
		Assert.equals("", textField.selectedText);
		textField.setSelection(2, 5);
		assertSelection(2, 5, 5, "234");
		textField.setSelection(5, 2);
		assertSelection(2, 5, 2, "234");
		textField.displayAsPassword = true;
		Assert.equals("234", textField.selectedText);
		textField.setSelection(4, 4);
		assertSelection(4, 4, 4, "");
	}

	public function test_setSelection_range()
	{
		textField.setSelection(5, 50);
		assertSelection(5, 10, 10, "56789");
		textField.setSelection(50, 5);
		assertSelection(5, 10, 5, "56789");
		textField.setSelection(50, 60);
		assertSelection(10, 10, 10, "");
		textField.setSelection(-1, 3);
		assertSelection(0, 3, 3, "012");
		textField.setSelection(3, -1);
		assertSelection(0, 3, 0, "012");
	}

	// The end may be past that of the text, the rest is ignored
	public function test_replaceText_range()
	{
		textField.replaceText(5, 30, "x");
		Assert.equals("01234x", textField.text);
		textField.replaceText(5, 3, "y");
		textField.replaceText(-1, 3, "y");
		Assert.equals("01234x", textField.text);
	}

	public function test_alwaysShowSelection()
	{
		Assert.isFalse(textField.alwaysShowSelection);
		textField.alwaysShowSelection = true;
		Assert.isTrue(textField.alwaysShowSelection);
		textField.alwaysShowSelection = false;
		Assert.isFalse(textField.alwaysShowSelection);
	}

	#if (flash || lime)
	// The selection stays when the focus goes, and is there when it comes back
	public function test_focus()
	{
		stage.focus = textField;
		textField.setSelection(2, 7);
		stage.focus = other;
		assertSelection(2, 7, 7, "23456");
		stage.focus = textField;
		assertSelection(2, 7, 7, "23456");
		stage.focus = null;
		assertSelection(2, 7, 7, "23456");
	}

	public function test_focus_replaceSelectedText()
	{
		stage.focus = textField;
		textField.setSelection(2, 7);
		stage.focus = other;
		textField.replaceSelectedText("x");
		Assert.equals("01x789", textField.text);
	}
	#end

	#if (!flash && ((js && html5) || lime_cairo))
	// The colors are those that AIR draws on the stage. Edges of letters may have one of them by chance
	private function assertDrawn(color:Int, ?pos:haxe.PosInfos):Void
	{
		var count = countPixels(color);
		Assert.isTrue(count > 100, 'expected the color but $count pixels have it', pos);
	}

	private function assertNotDrawn(color:Int, ?pos:haxe.PosInfos):Void
	{
		var count = countPixels(color);
		Assert.isTrue(count < 20, 'expected not the color but $count pixels have it', pos);
	}

	public function test_alwaysShowSelection_draw()
	{
		var gray = 0xD4D4D4;
		var highlight = 0x112233;
		textField.selectionHighlightColor = highlight;

		stage.focus = textField;
		assertNotDrawn(highlight);
		textField.setSelection(2, 7);
		assertDrawn(highlight);
		assertNotDrawn(gray);

		stage.focus = other;
		assertNotDrawn(highlight);
		assertNotDrawn(gray);

		textField.alwaysShowSelection = true;
		assertNotDrawn(highlight);
		assertDrawn(gray);
		textField.setSelection(3, 3);
		assertNotDrawn(gray);
		textField.setSelection(2, 7);
		assertDrawn(gray);

		stage.focus = textField;
		assertDrawn(highlight);
		assertNotDrawn(gray);

		stage.focus = null;
		assertDrawn(gray);
		textField.alwaysShowSelection = false;
		assertNotDrawn(gray);

		stage.focus = textField;
		assertDrawn(highlight);
	}

	// The text of the selection is black on gray
	public function test_alwaysShowSelection_textColor()
	{
		textField.selectionTextColor = 0xFF0000;
		textField.setSelection(0, 10);
		Assert.isTrue(countPixels(0xFF0000) > 0);
		textField.alwaysShowSelection = true;
		Assert.equals(0, countPixels(0xFF0000));
		textField.textColor = 0x00FF00;
		Assert.isTrue(countPixels(0x000000) > 0);
	}

	// OpenFL has always highlighted what setSelection() selects without the focus, Flash does not
	public function test_setSelection_draw()
	{
		var highlight = 0x112233;
		textField.selectionHighlightColor = highlight;
		textField.setSelection(2, 7);
		assertDrawn(highlight);

		stage.focus = textField;
		stage.focus = other;
		assertNotDrawn(highlight);
	}
	#end

	#if (!flash && lime)
	private function press(key:KeyCode, modifier:Int = 0):Void
	{
		textField.window_onKeyDown(key, cast modifier);
	}

	private function pressSelectAll(modifier:Int = -1):Void
	{
		if (modifier == -1) modifier = #if (mac || ios || tvos) KeyModifier.LEFT_META #else KeyModifier.LEFT_CTRL #end;
		stage.__onLimeKeyDown(stage.window, KeyCode.A, cast modifier);
	}

	private function pressPaste():Void
	{
		press(KeyCode.V, #if (mac || ios || tvos) KeyModifier.LEFT_META #else KeyModifier.LEFT_CTRL #end);
	}

	public function test_keys_selectAll()
	{
		textField.type = TextFieldType.DYNAMIC;
		stage.focus = textField;
		textField.setSelection(2, 3);

		pressSelectAll(0);
		assertSelection(2, 3, 3, "2");

		pressSelectAll();
		assertSelection(0, 10, 10, "0123456789");

		textField.setSelection(2, 3);
		textField.displayAsPassword = true;
		pressSelectAll();
		assertSelection(0, 10, 10, "0123456789");
		textField.displayAsPassword = false;

		textField.setSelection(2, 3);
		textField.selectable = false;
		pressSelectAll();
		assertSelection(2, 3, 3, "2");
		textField.selectable = true;

		// Another field has the focus
		stage.focus = other;
		pressSelectAll();
		assertSelection(2, 3, 3, "2");
	}

	// What the key does comes after all listeners of its event, and an event that a program dispatches does nothing
	public function test_keys_selectAll_prevented()
	{
		textField.type = TextFieldType.DYNAMIC;
		stage.focus = textField;
		textField.setSelection(2, 3);
		textField.dispatchEvent(new KeyboardEvent(KeyboardEvent.KEY_DOWN, true, true, 1, Keyboard.A, 0, true));
		assertSelection(2, 3, 3, "2");

		var prevent = function(event:KeyboardEvent)
		{
			event.preventDefault();
		};
		stage.addEventListener(KeyboardEvent.KEY_DOWN, prevent);
		pressSelectAll();
		assertSelection(2, 3, 3, "2");

		stage.removeEventListener(KeyboardEvent.KEY_DOWN, prevent);
		pressSelectAll();
		assertSelection(0, 10, 10, "0123456789");
	}

	// The index where a character starts, which is counted in bytes on Neko
	private function at(before:String):Int
	{
		return before.length;
	}

	#if haxe4
	public function test_keys_surrogates()
	{
		var emoji = "\u{1F600}";
		textField.text = "a" + emoji + "b";
		stage.focus = textField;
		textField.setSelection(0, 0);

		var indices = [];
		for (i in 0...4)
		{
			press(KeyCode.RIGHT);
			indices.push(textField.caretIndex);
		}
		Assert.same([at("a"), at("a" + emoji), at("a" + emoji + "b"), at("a" + emoji + "b")], indices);

		indices = [];
		for (i in 0...4)
		{
			press(KeyCode.LEFT);
			indices.push(textField.caretIndex);
		}
		Assert.same([at("a" + emoji), at("a"), 0, 0], indices);

		press(KeyCode.RIGHT);
		press(KeyCode.RIGHT, KeyModifier.LEFT_SHIFT);
		Assert.equals(emoji, textField.selectedText);
	}

	public function test_keys_backspaceAndDelete()
	{
		var emoji = "\u{1F600}";
		var changes = 0;
		textField.addEventListener(Event.CHANGE, function(event) changes++);
		textField.text = "a" + emoji + "b";
		stage.focus = textField;
		textField.setSelection(at("a" + emoji), at("a" + emoji));
		press(KeyCode.BACKSPACE);
		Assert.equals("ab", textField.text);
		Assert.equals(1, textField.caretIndex);
		Assert.equals(1, changes);
		press(KeyCode.BACKSPACE);
		Assert.equals("b", textField.text);
		press(KeyCode.BACKSPACE);
		Assert.equals("b", textField.text);
		Assert.equals(2, changes);

		textField.text = "a" + emoji + "b";
		textField.setSelection(1, 1);
		press(KeyCode.DELETE);
		Assert.equals("ab", textField.text);
		Assert.equals(1, textField.caretIndex);
		press(KeyCode.DELETE);
		press(KeyCode.DELETE);
		Assert.equals("a", textField.text);
		Assert.equals(4, changes);
	}

	// Only the halves of a pair go together: an accent of its own, a joiner or a flag is a step for each part
	public function test_keys_otherSequences()
	{
		var parts = ["e", "\u0301", "\u200D", "\u{1F1E9}", "\u{1F1EA}", "\u1100", "\u1161"];
		textField.text = parts.join("");
		stage.focus = textField;
		textField.setSelection(0, 0);
		var before = "";

		for (part in parts)
		{
			before += part;
			press(KeyCode.RIGHT);
			Assert.equals(at(before), textField.caretIndex);
		}
	}

	#if !neko
	// From between the halves, each key takes the half beside it. Lone halves are a character each
	public function test_keys_withinSurrogates()
	{
		var emoji = "\u{1F600}";
		stage.focus = textField;
		textField.text = "a" + emoji + "b";
		textField.setSelection(2, 2);
		press(KeyCode.RIGHT);
		Assert.equals(3, textField.caretIndex);
		textField.setSelection(2, 2);
		press(KeyCode.LEFT);
		Assert.equals(1, textField.caretIndex);
		textField.setSelection(2, 2);
		press(KeyCode.BACKSPACE);
		Assert.equals("a" + emoji.charAt(1) + "b", textField.text);
		textField.setSelection(1, 1);
		press(KeyCode.RIGHT);
		Assert.equals(2, textField.caretIndex);

		textField.text = "a" + emoji + "b";
		textField.setSelection(2, 2);
		press(KeyCode.DELETE);
		Assert.equals("a" + emoji.charAt(0) + "b", textField.text);
		textField.setSelection(1, 1);
		press(KeyCode.RIGHT);
		Assert.equals(2, textField.caretIndex);
	}
	#end
	#end

	// What the keys for copy and paste do, without the clipboard of the system
	private function paste(text:String):Void
	{
		textField.__pasteText(text, text);
	}

	public function test_useRichTextClipboard()
	{
		Assert.isFalse(textField.useRichTextClipboard);

		other.useRichTextClipboard = true;
		other.text = "ab\ncd";
		other.setTextFormat(new TextFormat(null, 30, 0xFF0000), 1, 4);
		other.setSelection(1, 4);
		other.__copyRichText();

		textField.useRichTextClipboard = true;
		textField.text = "xyz";
		textField.setSelection(1, 2);
		paste("b\r\nc");
		Assert.equals("xb\ncz", textField.getRawText());
		Assert.equals("[1-4:30]", showRuns(30));
		assertSelection(4, 4, 4, "");
		Assert.equals(0xFF0000, textField.getTextFormat(1, 2).color);

		// Text from elsewhere has the format that there is
		paste("other");
		Assert.equals("xb\ncotherz", textField.getRawText());
		textField.text = "xyz";
		paste("other");
		Assert.equals("[]", showRuns(30));
	}

	public function test_useRichTextClipboard_bothFields()
	{
		other.setTextFormat(new TextFormat(null, 30), 0, 10);
		other.setSelection(1, 3);

		// Copied with it, but pasted without
		other.useRichTextClipboard = true;
		other.__copyRichText();
		textField.setSelection(0, 0);
		paste("12");
		Assert.equals("120123456789", textField.text);
		Assert.equals("[]", showRuns(30));

		// Copied without it, which also forgets what was copied before
		other.useRichTextClipboard = false;
		other.__copyRichText();
		textField.useRichTextClipboard = true;
		paste("12");
		Assert.equals("12120123456789", textField.text);
		Assert.equals("[]", showRuns(30));
	}

	// The formatting comes with all the text, but only as much of it as maxChars allows
	public function test_useRichTextClipboard_limits()
	{
		other.useRichTextClipboard = true;
		other.setTextFormat(new TextFormat(null, 30), 0, 10);
		other.setSelection(1, 6);
		other.__copyRichText();
		textField.useRichTextClipboard = true;
		textField.text = "xyz";
		textField.maxChars = 5;
		textField.setSelection(1, 1);
		paste("12345");
		Assert.equals("x12yz", textField.text);
		assertSelection(3, 3, 3, "");
	}

	#if js
	// The browser gives what is pasted as text input, after the key
	public function test_useRichTextClipboard_key()
	{
		other.useRichTextClipboard = true;
		other.setTextFormat(new TextFormat(null, 30), 0, 10);
		other.setSelection(1, 2);
		other.__copyRichText();
		textField.useRichTextClipboard = true;
		textField.setSelection(0, 0);

		textField.window_onTextInput("1");
		Assert.equals("[]", showRuns(30));
		pressPaste();
		textField.window_onTextInput("1");
		Assert.equals("[1-2:30]", showRuns(30));
		textField.window_onTextInput("1");
		pressPaste();
		press(KeyCode.A);
		textField.window_onTextInput("1");
		Assert.equals("11110123456789", textField.text);
	}
	#end

	private function showRuns(size:Int):String
	{
		var runs = [];
		for (run in textField.getTextRuns())
		{
			if (run.textFormat.size == size) runs.push(run.beginIndex + "-" + run.endIndex + ":" + size);
		}
		return "[" + runs.join(" ") + "]";
	}
	#end
}
