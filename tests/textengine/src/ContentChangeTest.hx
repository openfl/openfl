package;

import openfl.display.Shape;
import openfl.events.EventDispatcher;
import openfl.text.engine.ContentElement;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.FontDescription;
import openfl.text.engine.GraphicElement;
import openfl.text.engine.GroupElement;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import openfl.text.engine.TextLine;
import openfl.text.engine.TextLineCreationResult;
import openfl.text.engine.TextRotation;
import utest.Assert;

/**
	Which lines of a text block an edit of its content makes invalid: those from the line
	before the one with the character at which the edited element begins.
**/
@:access(openfl.text.engine)
class ContentChangeTest extends EngineTest
{
	/** Nothing becomes invalid, and the result of the last line stays. **/
	private static inline var NOTHING:Int = -2;

	/** Nothing becomes invalid, but the result of the last line is forgotten. **/
	private static inline var RESULT:Int = -1;

	private var format:ElementFormat = new ElementFormat(new FontDescription("Arial"), 14);

	private var root:GroupElement;
	private var middle:GroupElement;
	private var end:GroupElement;
	private var deep:GroupElement;

	private function text(value:String):TextElement
	{
		return new TextElement(value, format);
	}

	private function make():Void
	{
		// 0 to 12, 12 to 24 (12, 18), 24 to 36, 36 to 48 (36, 42 (42, 45)). Each word has a line of its own
		deep = new GroupElement(list([text("mm "), text("mm ")]));
		middle = new GroupElement(list([text("mm mm "), text("mm mm ")]));
		end = new GroupElement(list([text("mm mm "), deep]));
		root = new GroupElement(list([text("mm mm mm mm "), middle, text("mm mm mm mm "), end]));
	}

	private function check(expected:Int, edit:Void->Void, ?pos:haxe.PosInfos):Void
	{
		make();
		checkBlock(root, 16, expected, edit, pos);
	}

	private function checkBlock(content:ContentElement, count:Int, expected:Int, edit:Void->Void, pos:haxe.PosInfos):Void
	{
		var block = new TextBlock(content);
		var lines:Array<TextLine> = [];
		var line = block.createTextLine(null, 30);
		while (line != null)
		{
			Assert.equals(lines.length * 3, line.textBlockBeginIndex, pos);
			lines.push(line);
			line = block.createTextLine(line, 30);
		}
		Assert.equals(count, lines.length, pos);
		edit();
		var valid = 0;
		while (valid < lines.length && lines[valid].validity == "valid") valid++;
		for (i in valid...lines.length) Assert.isTrue(lines[i].validity == "invalid", "line " + i, pos);
		Assert.equals(expected < 0 ? lines.length : Std.int(Math.max(0, Std.int(expected / 3) - 1)), valid, pos);
		if (expected == NOTHING) Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.COMPLETE, "result", pos);
		else
			Assert.isNull(block.textLineCreationResult, pos);
		#if !flash
		// all of the text that is there now, and no other
		line = block.createTextLine();
		Assert.equals(openfl.text._internal.TextUnicode.getUnits(content.rawText).length, line == null ? 0 : line.rawTextLength, pos);
		#end
	}

	private function getLines(block:TextBlock, line:TextLine):String
	{
		var result = [];
		line = block.createTextLine(line);
		while (line != null)
		{
			result.push(line.textBlockBeginIndex + "+" + line.rawTextLength);
			line = block.createTextLine(line);
		}
		return result.join(" ") + " " + block.textLineCreationResult;
	}

	public function test_textRemoved()
	{
		var edits:Array<GroupElement->Void> = [function(group) group.setElements(list([text("")])), function(group) group.setElements(null)];
		for (edit in edits)
		{
			var group = new GroupElement(list([text("mm ")]));
			var block = new TextBlock(new GroupElement(list([text("mm mm "), group, text("mm mm")])));
			var line = block.createTextLine(null, 60);
			Assert.equals(6, line.rawTextLength);
			edit(group);
			Assert.isTrue(line.validity == "valid");
			Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.SUCCESS);
			Assert.equals(11, block.content.rawText.length);
			// the text of the content
			Assert.equals(8, block.findNextWordBoundary(6));
			Assert.equals(11, block.findNextAtomBoundary(10));
			assertError(openfl.errors.RangeError, 2006, function() block.findNextAtomBoundary(11));
			assertError(openfl.errors.RangeError, 2006, function() block.findPreviousAtomBoundary(11));
			// AIR 32 makes lines of the text that is gone, until something else changes
			Assert.equals(#if flash "6+8 complete" #else "6+5 complete" #end, getLines(block, line));
			Assert.equals(#if flash "0+14 complete" #else "0+11 complete" #end, getLines(block, null));

			// a line that has the text itself is still followed by the end of the text
			group = new GroupElement(list([text("mm mm ")]));
			block = new TextBlock(new GroupElement(list([group, text("mm mm")])));
			line = block.createTextLine(null, 60);
			Assert.equals(6, line.rawTextLength);
			edit(group);
			Assert.equals("6+5 complete", getLines(block, line));

			// all of it
			group = new GroupElement(list([text("mm ")]));
			block = new TextBlock(group);
			line = block.createTextLine(null, 60);
			edit(group);
			Assert.isTrue(line.validity == "valid");
			Assert.isTrue(block.textLineCreationResult == TextLineCreationResult.SUCCESS);
			Assert.equals(#if flash "0+3 complete" #else " complete" #end, getLines(block, null));
		}
	}

	public function test_properties()
	{
		check(NOTHING, function() {});
		check(0, function() root.elementFormat = format);
		check(12, function() middle.elementFormat = format);
		check(18, function() middle.getElementAt(1).elementFormat = format);
		check(45, function() deep.getElementAt(1).elementFormat = format.clone());
		check(24, function() root.getElementAt(2).textRotation = TextRotation.ROTATE_0);
		check(36, function() end.textRotation = TextRotation.ROTATE_90);
		check(NOTHING, function() middle.eventMirror = new EventDispatcher());
		check(NOTHING, function() middle.userData = 1);
		check(NOTHING, function() assertError(openfl.errors.ArgumentError, 2008, function() middle.textRotation = TextRotation.AUTO));
	}

	public function test_propertiesOfNoText()
	{
		var makers:Array<Void->ContentElement> = [
			function() return text(""),
			function() return text(null),
			function() return new GroupElement(list([])),
			function() return new GroupElement(list([text("")]))
		];
		var edits:Array<ContentElement->Void> = [
			function(element) element.elementFormat = format,
			function(element) element.elementFormat = null,
			function(element) element.textRotation = TextRotation.ROTATE_90,
			function(element) element.eventMirror = new EventDispatcher()
		];
		for (makeElement in makers)
		{
			for (edit in edits)
			{
				var element = makeElement();
				checkBlock(new GroupElement(list([text("mm mm "), element, text("mm mm ")])), 4, NOTHING, function() edit(element), null);
			}
		}
	}

	public function test_elementsOfNoText()
	{
		var checkGroup = function(value:String, expected:Int, edit:GroupElement->Void, ?pos:haxe.PosInfos)
		{
			var group = new GroupElement(value == null ? list([]) : list([text(value)]));
			checkBlock(new GroupElement(list([text("mm mm "), group, text("mm mm")])), value == "mm " ? 5 : 4, expected, function() edit(group), pos);
		}
		for (value in [null, "", "mm "])
		{
			checkGroup(value, value == null || value == "" ? NOTHING : 6, function(group) group.setElements(list([])));
			checkGroup(value, NOTHING, function(group) group.setElements(list([text("")])));
			checkGroup(value, 6, function(group) group.setElements(list([text("mm ")])));
			checkGroup(value, value == null ? NOTHING : value == "" ? 6 : 9, function(group) group.replaceElements(0, 0, list([text("")])));
		}
		checkGroup(null, 6, function(group) group.replaceElements(0, 0, list([text("mm ")])));
		checkGroup("", 6, function(group) group.replaceElements(0, 1, null));
		checkGroup("", 6, function(group) group.replaceElements(0, 1, list([text("")])));
	}

	public function test_text()
	{
		check(0, function() (cast root.getElementAt(0) : TextElement).text = "m");
		check(12, function() (cast middle.getElementAt(0) : TextElement).text = "mm mm ");
		check(18, function() (cast middle.getElementAt(1) : TextElement).text = null);
		check(42, function() (cast deep.getElementAt(0) : TextElement).text = "mm");
	}

	public function test_afterTheLastLine()
	{
		// the lines from 0 to 6, and an element from the index on
		for (index in [5, 6, 7, 9])
		{
			var expected = index < 6 ? "invalid" : "valid";
			for (edit in [
				function(group:GroupElement, last:TextElement) last.elementFormat = format,
				function(group:GroupElement, last:TextElement) last.text = "m",
				function(group:GroupElement, last:TextElement) group.replaceElements(1, 2, list([text("m")]))
			])
			{
				var last = text("mm mm mm mm ".substr(index));
				var group = new GroupElement(list([text("mm mm mm mm ".substr(0, index)), last]));
				var block = new TextBlock(group);
				var first = block.createTextLine(null, 30), second = block.createTextLine(first, 30);
				Assert.equals(3, second.textBlockBeginIndex);
				edit(group, last);
				Assert.equals(expected, (first.validity : String));
				Assert.equals(expected, (second.validity : String));
				Assert.isNull(block.textLineCreationResult);
			}
		}
	}

	public function test_noTextLeft()
	{
		// taken off the end of the text, lines stay valid
		check(RESULT, function() cast(deep.getElementAt(1), TextElement).text = "");
		check(RESULT, function() cast(deep.getElementAt(1), TextElement).text = null);
		check(12, function() cast(middle.getElementAt(0), TextElement).text = "");
		var alone = text("mm mm ");
		checkBlock(alone, 2, RESULT, function() alone.text = "", null);
		// but not when replaceText() does it
		alone = text("mm mm ");
		checkBlock(alone, 2, 0, function() alone.replaceText(0, 6, ""), null);
		check(0, function() cast(deep.getElementAt(1), TextElement).replaceText(0, 3, ""));
	}

	public function test_replaceText()
	{
		// all of them, whatever the element
		check(0, function() (cast deep.getElementAt(1) : TextElement).replaceText(3, 3, "m"));
		check(0, function() (cast deep.getElementAt(1) : TextElement).replaceText(0, 1, "m"));
		check(0, function() (cast deep.getElementAt(1) : TextElement).replaceText(0, 1, null));
		check(NOTHING, function() (cast root.getElementAt(0) : TextElement).replaceText(0, 0, null));
		check(NOTHING, function() (cast root.getElementAt(0) : TextElement).replaceText(1, 1, ""));
		check(NOTHING, function() assertError(openfl.errors.RangeError, 2006, function() (cast root.getElementAt(0) : TextElement).replaceText(0, 13, "")));
	}

	public function test_graphic()
	{
		var graphic:GraphicElement = null;
		var checkGraphic = function(expected:Int, edit:Void->Void, ?pos:haxe.PosInfos)
		{
			graphic = new GraphicElement(null, 1, 1, format);
			checkBlock(new GroupElement(list([text("mm mm mm mm"), graphic, text("mm ")])), 5, expected, edit, pos);
		}
		// the graphic is the last character of the fourth word, and stands with it
		var place = 11;
		checkGraphic(place, function() graphic.elementWidth = 1);
		checkGraphic(place, function() graphic.elementHeight = 2);
		checkGraphic(NOTHING, function() graphic.graphic = new Shape());
		checkGraphic(NOTHING, function() graphic.graphic = null);
	}

	public function test_removal()
	{
		// from what comes to stand at the place
		check(12, function() middle.replaceElements(0, 1, null));
		check(18, function() middle.replaceElements(1, 2, null));
		check(12, function() root.replaceElements(1, 3, null));
		check(42, function() deep.replaceElements(0, 1, null));
		check(0, function() root.replaceElements(0, 1, null));
		// nothing does
		check(RESULT, function() deep.replaceElements(1, 2, null));
		check(RESULT, function() root.replaceElements(2, 4, null));
		check(RESULT, function() root.replaceElements(0, 4, null));
		check(NOTHING, function() middle.replaceElements(1, 1, null));
		check(NOTHING, function() assertError(openfl.errors.RangeError, 2006, function() middle.replaceElements(1, 3, null)));
	}

	public function test_replacement()
	{
		check(12, function() middle.replaceElements(0, 1, list([text("m")])));
		check(45, function() deep.replaceElements(1, 2, list([text("m")])));
		check(0, function() root.replaceElements(0, 4, list([text("m")])));
		check(12, function() root.replaceElements(1, 2, list([text("m"), text("mm")])));
	}

	public function test_insertion()
	{
		for (index in 0...3)
		{
			// only from what follows the group, and from where that stood before
			check(24, function() middle.replaceElements(index, index, list([text("mm ")])));
			check(24, function() middle.replaceElements(index, index, list([text("mm mm mm mm ")])));
			check(RESULT, function() end.replaceElements(index, index, list([text("mm ")])));
			check(RESULT, function() deep.replaceElements(index, index, list([text("mm ")])));
			check(RESULT, function() root.replaceElements(index, index, list([text("mm ")])));
		}
		check(RESULT, function() root.replaceElements(4, 4, list([text("mm "), text("mm ")])));
	}

	public function test_lastInANestedGroup()
	{
		// what follows is then what follows the group around it
		var inner:GroupElement = null;
		var checkInner = function(expected:Int, edit:Void->Void, ?pos:haxe.PosInfos)
		{
			// 0 to 12, 12 to 24 (12, 18), 24 to 36
			inner = new GroupElement(list([text("mm mm ")]));
			checkBlock(new GroupElement(list([text("mm mm mm mm "), new GroupElement(list([text("mm mm "), inner])), text("mm mm mm mm ")])), 12, expected,
				edit, pos);
		}
		checkInner(24, function() inner.replaceElements(1, 1, list([text("mm ")])));
		checkInner(24, function() inner.replaceElements(0, 0, list([text("mm ")])));
		checkInner(18, function() inner.replaceElements(0, 1, null));
	}

	public function test_setElements()
	{
		check(NOTHING, function() middle.setElements(null));
		check(12, function() middle.setElements(list([])));
		check(36, function() end.setElements(list([text("m")])));
	}

	public function test_splitMergeAndGroup()
	{
		check(NOTHING, function() middle.splitTextElement(0, 3));
		check(NOTHING, function() middle.groupElements(0, 2));
		check(NOTHING, function() middle.groupElements(0, 0));
		check(NOTHING, function() root.ungroupElements(1));
		check(42, function() deep.mergeTextElements(0, 2));
		check(18, function() middle.mergeTextElements(1, 2));
		check(NOTHING, function() middle.mergeTextElements(1, 1));
		// in its new place
		check(12, function()
		{
			root.ungroupElements(1);
			(cast root.getElementAt(1) : TextElement).text = "m";
		});
	}
}
