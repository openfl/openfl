package;

import openfl.errors.ArgumentError;
import openfl.errors.RangeError;
import openfl.events.EventDispatcher;
import openfl.text.engine.ContentElement;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.GraphicElement;
import openfl.text.engine.GroupElement;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import openfl.text.engine.TextRotation;
import utest.Assert;

class GroupElementTest extends EngineTest
{
	private var format:ElementFormat = new ElementFormat();

	/** Six elements: ab, a graphic, cde, an empty text, a group of fg and h, i. **/
	private function make():GroupElement
	{
		return new GroupElement(list([
			new TextElement("ab", format),
			new GraphicElement(null, 5, 5, format),
			new TextElement("cde", format),
			new TextElement("", format),
			new GroupElement(list([new TextElement("fg", format), new TextElement("h", format)]), format),
			new TextElement("i", format)
		]), format);
	}

	private function text(value:String):TextElement
	{
		return new TextElement(value, format);
	}

	/** The elements as a text: a graphic is *, and a group has brackets. **/
	private function show(group:GroupElement):String
	{
		return [for (i in 0...group.elementCount) showOne(group.getElementAt(i))].join(" ");
	}

	private function showOne(element:ContentElement):String
	{
		if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (element, GroupElement)) return "[" + show(cast element) + "]";
		if (#if (haxe_ver >= 4.2) Std.isOfType #else Std.is #end (element, GraphicElement)) return "*";
		return element.text == null ? "null" : element.text == "" ? "-" : element.text;
	}

	private inline static var ALL:String = "ab * cde - [fg h] i";

	public function test_text()
	{
		Assert.isNull(new GroupElement().text);
		Assert.isNull(new GroupElement().rawText);
		Assert.isNull(new GroupElement(list([])).rawText);

		var group = make();
		Assert.equals("abcdefghi", group.text);
		Assert.equals("ab\uFDEFcdefghi", group.rawText);

		var graphic = new GroupElement(list([new GraphicElement()]));
		Assert.equals("", graphic.text);
		Assert.equals("\uFDEF", graphic.rawText);
		var empty = new GroupElement(list([text(""), text("")]));
		Assert.equals("", empty.text);
		Assert.equals("", empty.rawText);
		var none = new GroupElement(list([text(null), text(null)]));
		Assert.isNull(none.text);
		Assert.equals("", none.rawText);
		var nested = new GroupElement(list([new GroupElement()]));
		Assert.isNull(nested.text);
		Assert.equals("", nested.rawText);
		var late = new GroupElement(list([text(null), text("ab")]));
		Assert.equals("ab", late.text);
		Assert.equals("ab", late.rawText);
		Assert.equals("ab", new GroupElement(list([text("ab"), text(null)])).rawText);
		#if !flash
		// AIR itself ends on this question
		Assert.equals("ab", new GroupElement(list([text("ab"), text(null)])).text);
		#end
	}

	public function test_textOfElementsWithoutText()
	{
		// without any characters, the last element decides between an empty text and none
		var graphic = function():ContentElement return new GraphicElement();
		var group = function(elements:Array<ContentElement>):ContentElement return new GroupElement(list(elements));
		var check = function(expected:String, make:Void->Array<ContentElement>, ?pos:haxe.PosInfos)
		{
			Assert.equals(expected, new GroupElement(list(make())).text, null, pos);
			var other = new GroupElement(list([text(null)]));
			other.replaceElements(0, 1, list(make()));
			Assert.equals(expected, other.text, null, pos);
		}
		check(null, function() return [text(null)]);
		check("", function() return [text("")]);
		check(null, function() return [graphic(), group([])]);
		check("", function() return [group([]), graphic()]);
		check(null, function() return [text(null), group([])]);
		check(null, function() return [group([]), text(null)]);
		check(null, function() return [text(""), group([])]);
		check("", function() return [group([]), text("")]);
		check("", function() return [text(""), group([]), graphic()]);
		check(null, function() return [text(""), graphic(), group([])]);
		check(null, function() return [text(""), group([]), graphic(), group([])]);
		check(null, function() return [text(""), group([group([])])]);
		check("", function() return [text(null), group([text(null)]), graphic()]);
		check("Hello!", function() return [text(null), group([text("Hello!")])]);
		check("Hello", function() return [group([]), text("Hello")]);
	}

	public function test_textOfGroupWithoutElements()
	{
		// it is empty after the last element was taken out, and null after all were dropped
		var group = new GroupElement(list([text("a"), text("b")]));
		group.replaceElements(0, 1, null);
		Assert.equals("b", group.text);
		group.replaceElements(0, 1, null);
		Assert.equals("", group.text);
		Assert.equals("", group.rawText);
		group.setElements(list([]));
		Assert.equals("", group.text);
		group.setElements(null);
		Assert.isNull(group.text);
		Assert.isNull(group.rawText);

		group.replaceElements(0, 0, null);
		Assert.isNull(group.text);
		group.replaceElements(0, 0, list([text(null)]));
		Assert.isNull(group.text);
		Assert.equals("", group.rawText);
		group.replaceElements(0, 1, list([]));
		Assert.equals("", group.text);
		Assert.equals("", new GroupElement(list([group])).text);
		group.replaceElements(0, 0, list([text("a")]));
		group.groupElements(0, 0);
		Assert.isNull(group.getElementAt(0).text);
	}

	public function test_getElementAt()
	{
		var group = make();
		Assert.equals(6, group.elementCount);
		Assert.equals(0, new GroupElement().elementCount);
		Assert.equals("ab", group.getElementAt(0).text);
		Assert.equals("i", group.getElementAt(5).text);
		for (index in [-1, 6, 100]) assertError(RangeError, 2006, function() group.getElementAt(index));
		assertError(RangeError, 2006, function() new GroupElement().getElementAt(0));
	}

	public function test_getElementAtCharIndex()
	{
		var group = make();
		// a graphic is one character, which is three bytes where a String holds those
		var one = group.getElementAt(1).rawText.length;
		var indices = [0 => 0, 1 => 0, 2 => 1, (1 + one) => 1, (2 + one) => 2, (4 + one) => 2, (5 + one) => 4, (7 + one) => 4, (8 + one) => 5];
		for (index in indices.keys()) Assert.isTrue(group.getElementAtCharIndex(index) == group.getElementAt(indices.get(index)), "at " + index);
		assertError(RangeError, 2006, function() group.getElementAtCharIndex(-1));
		assertError(RangeError, 2006, function() group.getElementAtCharIndex(9 + one));
		assertError(RangeError, 2006, function() new GroupElement().getElementAtCharIndex(0));

		// also in a text block, a nested group counts from its own start
		var block = new TextBlock(group);
		var inner:GroupElement = cast group.getElementAt(4);
		Assert.equals("fg", inner.getElementAtCharIndex(0).text);
		Assert.equals("fg", inner.getElementAtCharIndex(1).text);
		Assert.equals("h", inner.getElementAtCharIndex(2).text);
		assertError(RangeError, 2006, function() inner.getElementAtCharIndex(3));
		Assert.isTrue(inner.textBlock == block);
	}

	public function test_getElementIndex()
	{
		var group = make();
		var inner:GroupElement = cast group.getElementAt(4);
		Assert.equals(3, group.getElementIndex(group.getElementAt(3)));
		Assert.equals(4, group.getElementIndex(inner));
		Assert.equals(-1, group.getElementIndex(inner.getElementAt(0)));
		Assert.equals(-1, group.getElementIndex(text("ab")));
		Assert.equals(-1, group.getElementIndex(group));
		Assert.equals(-1, group.getElementIndex(null));
	}

	public function test_refusedElements()
	{
		var taken = text("a");
		var group = new GroupElement(list([taken]));
		Assert.isTrue(taken.groupElement == group);
		var free = text("b");
		var self = new GroupElement();
		var target = make();
		var inBlock = text("c");
		var block = new TextBlock(inBlock);
		for (elements in ([[null], [free, null], [free, free], [free, taken], [free, inBlock]] : Array<Array<ContentElement>>))
		{
			assertError(ArgumentError, 2004, function() new GroupElement(list(elements)));
			assertError(ArgumentError, 2004, function() self.setElements(list(elements)));
			assertError(ArgumentError, 2004, function() target.replaceElements(0, 1, list(elements)));
			// before the range is looked at
			assertError(ArgumentError, 2004, function() target.replaceElements(0, 100, list(elements)));
			Assert.isNull(free.groupElement);
			Assert.equals(0, self.elementCount);
			Assert.equals(ALL, show(target));
		}
		Assert.isTrue(taken.groupElement == group);
		Assert.isTrue(inBlock.textBlock == block);
		assertError(ArgumentError, 2004, function() self.setElements(list([self])));
		assertError(ArgumentError, 2004, function() target.replaceElements(0, 1, list([target])));

		self.setElements(list([free]));
		Assert.isTrue(free.groupElement == self);
	}

	#if !flash
	// AIR takes it, and then has no end to the text
	public function test_groupInsideItself()
	{
		var inner = new GroupElement();
		var middle = new GroupElement(list([inner]));
		var outer = new GroupElement(list([middle]));
		assertError(ArgumentError, 2004, function() inner.setElements(list([outer])));
		Assert.isNull(outer.groupElement);
		Assert.equals("[[]]", show(outer));
	}
	#end

	public function test_vectorIsNotKept()
	{
		var elements = list([text("a")]);
		var group = new GroupElement(elements);
		elements.push(text("b"));
		elements[0] = null;
		Assert.equals("a", show(group));
	}

	public function test_setElements()
	{
		var a = text("a");
		var b = text("b");
		var group = new GroupElement(list([a, b]));
		group.setElements(list([text("c"), text("d"), text("e")]));
		Assert.equals("c d e", show(group));
		Assert.isTrue(group.getElementAt(2).groupElement == group);

		// an empty Vector changes nothing, and only null empties the group
		group.setElements(list([]));
		Assert.equals("c d e", show(group));
		group.setElements(null);
		Assert.equals(0, group.elementCount);

		#if !flash
		// AIR still names the group that they were in, and no other group takes them
		Assert.isNull(a.groupElement);
		Assert.isNull(b.groupElement);
		#end

		group.setElements(list([text("f")]));
		var own = group.getElementAt(0);
		assertError(ArgumentError, 2004, function() group.setElements(list([own])));
		Assert.equals("f", show(group));
		Assert.isTrue(own.groupElement == group);
	}

	public function test_replaceElements()
	{
		var results = [
			[0, 2] => "N M cde - [fg h] i", [2, 2] => "ab * N M cde - [fg h] i", [0, 0] => "N M ab * cde - [fg h] i", [6, 6] => "ab * cde - [fg h] i N M",
			[0, 6] => "N M", [5, 6] => "ab * cde - [fg h] N M"
		];
		for (range in results.keys())
		{
			var group = make();
			var old = [for (i in range[0]...range[1]) group.getElementAt(i)];
			var added = [text("N"), text("M")];
			var removed = group.replaceElements(range[0], range[1], list([added[0], added[1]]));
			Assert.equals(results.get(range), show(group));
			Assert.isTrue(added[0].groupElement == group);
			Assert.isTrue(added[1].groupElement == group);
			Assert.equals(old.length, removed.length);
			for (i in 0...old.length)
			{
				Assert.isTrue(removed[i] == old[i]);
				Assert.isNull(old[i].groupElement);
			}
		}
	}

	public function test_replaceElementsWithNothing()
	{
		for (elements in [null, list([])])
		{
			var group = make();
			var removed = group.replaceElements(1, 3, elements);
			Assert.equals(2, removed.length);
			Assert.equals("cde", removed[1].text);
			Assert.equals("ab - [fg h] i", show(group));

			// nothing out and nothing in: the indices do not matter
			for (index in [0, 4, 7, -1]) Assert.isNull(group.replaceElements(index, index, elements));
			Assert.equals("ab - [fg h] i", show(group));

			Assert.equals(4, group.replaceElements(0, 4, elements).length);
			Assert.equals(0, group.elementCount);
		}
	}

	public function test_replaceElementsWithItsOwn()
	{
		var group = make();
		assertError(ArgumentError, 2004, function() group.replaceElements(0, 1, list([group.getElementAt(0)])));
		assertError(ArgumentError, 2004, function() group.replaceElements(0, 1, list([group.getElementAt(3)])));
		Assert.equals(ALL, show(group));
		Assert.isTrue(group.getElementAt(0).groupElement == group);

		// once out, they can go in again
		var removed = group.replaceElements(0, 1, null);
		group.replaceElements(5, 5, removed);
		Assert.equals("* cde - [fg h] i ab", show(group));
	}

	public function test_ranges()
	{
		var group = make();
		var added = text("N");
		for (range in [[-1, 2], [0, 7], [7, 8], [-2, -1]])
		{
			assertError(RangeError, 2006, function() group.replaceElements(range[0], range[1], null));
			assertError(RangeError, 2006, function() group.replaceElements(range[0], range[1], list([added])));
			Assert.isNull(added.groupElement);
			assertError(RangeError, 2006, function() group.groupElements(range[0], range[1]));
			assertError(RangeError, 2006, function() group.mergeTextElements(range[0], range[1]));
		}
		assertError(RangeError, 2006, function() group.replaceElements(7, 7, list([added])));
		Assert.isNull(added.groupElement);
		assertError(RangeError, 2006, function() group.groupElements(2, 1));
		for (index in [6, 7])
		{
			assertError(RangeError, 2006, function() group.groupElements(index, index));
			assertError(RangeError, 2006, function() group.mergeTextElements(index, index));
		}
		#if !flash
		// AIR itself ends on these
		assertError(RangeError, 2006, function() group.replaceElements(2, 1, null));
		assertError(RangeError, 2006, function() group.replaceElements(2, 1, list([added])));
		Assert.isNull(added.groupElement);
		assertError(RangeError, 2006, function() group.mergeTextElements(2, 1));
		#end
		Assert.equals(ALL, show(group));
	}

	public function test_groupElements()
	{
		var results = [[0, 2] => "[ab *] cde - [fg h] i", [2, 2] => "ab * [] cde - [fg h] i", [3, 6] => "ab * cde [- [fg h] i]", [0, 6] => "[" + ALL + "]"];
		for (range in results.keys())
		{
			var group = make();
			var inner = group.groupElements(range[0], range[1]);
			Assert.equals(results.get(range), show(group));
			Assert.equals(range[0], group.getElementIndex(inner));
			Assert.isTrue(inner.groupElement == group);
			Assert.isNull(inner.elementFormat);
			Assert.isNull(inner.eventMirror);
			Assert.isTrue(inner.textRotation == TextRotation.ROTATE_0);
			for (i in 0...inner.elementCount) Assert.isTrue(inner.getElementAt(i).groupElement == inner);
		}

		var group = make();
		var block = new TextBlock(group);
		var inner = group.groupElements(2, 5);
		Assert.isTrue(inner.textBlock == block);
		Assert.equals(group.getElementAt(1).rawText.length + 2, inner.textBlockBeginIndex);
	}

	public function test_ungroupElements()
	{
		var group = make();
		var inner:GroupElement = cast group.getElementAt(4);
		var first = inner.getElementAt(0);
		group.ungroupElements(4);
		Assert.equals("ab * cde - fg h i", show(group));
		Assert.isNull(inner.groupElement);
		Assert.isTrue(group.getElementAt(4) == first);
		Assert.isTrue(first.groupElement == group);
		#if !flash
		// AIR's group still has them, though they are in the other one
		Assert.equals(0, inner.elementCount);
		#end

		for (index in [0, 1, 3, 6]) assertError(ArgumentError, 2004, function() group.ungroupElements(index));
		for (index in [-1, 7]) assertError(RangeError, 2006, function() group.ungroupElements(index));

		// an empty group stays
		var empty = new GroupElement();
		var other = new GroupElement(list([text("a"), empty, text("b")]));
		other.ungroupElements(1);
		Assert.equals("a [] b", show(other));
		Assert.isTrue(empty.groupElement == other);
	}

	public function test_splitTextElement()
	{
		var group = make();
		var element = group.getElementAt(2);
		element.userData = "u";
		var mirror = new EventDispatcher();
		element.eventMirror = mirror;
		element.textRotation = TextRotation.ROTATE_90;

		// the element keeps the second part and all that it has, but for the format
		var second = group.splitTextElement(2, 1);
		Assert.equals("ab * c de - [fg h] i", show(group));
		Assert.isTrue(second == element);
		Assert.isTrue(group.getElementAt(3) == element);
		Assert.equals("u", element.userData);
		Assert.isTrue(element.eventMirror == mirror);
		var first = group.getElementAt(2);
		Assert.isTrue(first.groupElement == group);
		Assert.isTrue(first.elementFormat == format);
		Assert.isTrue(first.userData == null);
		Assert.isNull(first.eventMirror);
		Assert.isTrue(first.textRotation == TextRotation.ROTATE_0);

		group.splitTextElement(0, 0);
		Assert.equals("- ab * c de - [fg h] i", show(group));

		group = make();
		for (index in [-1, 2, 3]) assertError(RangeError, 2006, function() group.splitTextElement(0, index));
		for (index in [-1, 6]) assertError(RangeError, 2006, function() group.splitTextElement(index, 0));
		assertError(RangeError, 2006, function() group.splitTextElement(3, 0));
		for (index in [1, 4]) assertError(ArgumentError, 2004, function() group.splitTextElement(index, 0));
		Assert.equals(ALL, show(group));
		assertError(RangeError, 2006, function() new GroupElement(list([text(null)])).splitTextElement(0, 0));
	}

	public function test_mergeTextElements()
	{
		var other = new ElementFormat(null, 30);
		var a = text("ab");
		var b = new TextElement("cd", other);
		a.userData = "u";
		b.userData = "v";
		var mirror = new EventDispatcher();
		a.eventMirror = mirror;
		a.textRotation = TextRotation.ROTATE_90;
		var group = new GroupElement(list([a, b, text(null), text("e"), text("f")]));

		// the first one keeps all that it has
		var merged = group.mergeTextElements(0, 4);
		Assert.isTrue(merged == a);
		Assert.equals("abcde f", show(group));
		Assert.equals("u", a.userData);
		Assert.isTrue(a.eventMirror == mirror);
		Assert.isTrue(a.textRotation == TextRotation.ROTATE_90);
		Assert.isTrue(a.elementFormat == format);
		Assert.isTrue(a.groupElement == group);
		Assert.isNull(b.groupElement);
		Assert.equals("cd", b.text);
		Assert.equals("cd", show(new GroupElement(list([b]))));

		// one or none
		Assert.isTrue(group.mergeTextElements(1, 2) == group.getElementAt(1));
		Assert.isTrue(group.mergeTextElements(1, 1) == group.getElementAt(1));
		Assert.equals("abcde f", show(group));
		var none = new GroupElement(list([text(null)]));
		none.mergeTextElements(0, 0);
		Assert.equals("null", show(none));
		Assert.equals("", none.mergeTextElements(0, 1).text);

		group = make();
		for (range in [[0, 2], [0, 6], [3, 6], [1, 2], [1, 1], [4, 4]])
		{
			assertError(ArgumentError, 2004, function() group.mergeTextElements(range[0], range[1]));
		}
		Assert.equals(ALL, show(group));
	}
}
