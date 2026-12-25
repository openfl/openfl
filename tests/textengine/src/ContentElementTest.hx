package;

import openfl.errors.ArgumentError;
import openfl.errors.ReferenceError;
import openfl.errors.TypeError;
import openfl.events.EventDispatcher;
import openfl.text.engine.ContentElement;
import openfl.text.engine.ElementFormat;
import openfl.text.engine.GraphicElement;
import openfl.text.engine.GroupElement;
import openfl.text.engine.TextBlock;
import openfl.text.engine.TextElement;
import openfl.text.engine.TextRotation;
import utest.Assert;

class ContentElementTest extends EngineTest
{
	public function test_constant()
	{
		Assert.equals(0xFDEF, ContentElement.GRAPHIC_ELEMENT);
	}

	public function test_cannotBeInstantiated()
	{
		assertError(ArgumentError, 2012, function() new ContentElement());
	}

	public function test_ownSubclass()
	{
		var element = new OwnElement();
		Assert.isNull(element.text);
		Assert.isNull(element.rawText);
		Assert.isTrue(element.textRotation == TextRotation.ROTATE_0);
		Assert.equals(-1, element.textBlockBeginIndex);
		assertError(ArgumentError, 2004, function() new GroupElement(list([element])));
	}

	public function test_defaults()
	{
		for (element in ([new TextElement(), new GroupElement(), new GraphicElement()] : Array<ContentElement>))
		{
			Assert.isNull(element.elementFormat);
			Assert.isNull(element.eventMirror);
			Assert.isNull(element.groupElement);
			Assert.isNull(element.textBlock);
			Assert.equals(-1, element.textBlockBeginIndex);
			Assert.isTrue(element.textRotation == TextRotation.ROTATE_0);
			Assert.isTrue(element.userData == null);
		}
	}

	public function test_constructorArguments()
	{
		var format = new ElementFormat();
		var mirror = new EventDispatcher();
		for (element in ([
			new TextElement("a", format, mirror, TextRotation.ROTATE_90),
			new GroupElement(null, format, mirror, TextRotation.ROTATE_90),
			new GraphicElement(null, 1, 1, format, mirror, TextRotation.ROTATE_90)
		] : Array<ContentElement>))
		{
			Assert.isTrue(element.elementFormat == format);
			Assert.isTrue(element.eventMirror == mirror);
			Assert.isTrue(element.textRotation == TextRotation.ROTATE_90);
		}
	}

	public function test_elementFormat()
	{
		var element = new TextElement("a");
		var format = new ElementFormat();
		Assert.isFalse(format.locked);
		element.elementFormat = format;
		Assert.isTrue(element.elementFormat == format);
		Assert.isTrue(format.locked);

		var other = new TextElement("b", format);
		Assert.isTrue(other.elementFormat == format);

		element.elementFormat = null;
		Assert.isNull(element.elementFormat);
	}

	public function test_eventMirror()
	{
		var element = new TextElement("a");
		var mirror = new EventDispatcher();
		element.eventMirror = mirror;
		Assert.isTrue(element.eventMirror == mirror);
		element.eventMirror = null;
		Assert.isNull(element.eventMirror);
	}

	public function test_textRotation()
	{
		var element = new TextElement("a");
		for (rotation in [TextRotation.ROTATE_90, TextRotation.ROTATE_180, TextRotation.ROTATE_270, TextRotation.ROTATE_0])
		{
			element.textRotation = rotation;
			Assert.isTrue(element.textRotation == rotation);
		}
		assertError(ArgumentError, 2008, function() element.textRotation = TextRotation.AUTO, "textRotation");
		assertError(ArgumentError, 2008, function() element.textRotation = cast "rotate45", "textRotation");
		assertError(TypeError, 2007, function() element.textRotation = null, "textRotation");
		Assert.isTrue(element.textRotation == TextRotation.ROTATE_0);

		assertError(ArgumentError, 2008, function() new TextElement("a", null, null, TextRotation.AUTO), "textRotation");
		assertError(ArgumentError, 2008, function() new GroupElement(null, null, null, TextRotation.AUTO), "textRotation");
		assertError(ArgumentError, 2008, function() new GraphicElement(null, 1, 1, null, null, TextRotation.AUTO), "textRotation");
		// before the elements are looked at
		assertError(ArgumentError, 2008, function() new GroupElement(list([null]), null, null, TextRotation.AUTO), "textRotation");
	}

	public function test_userData()
	{
		var element = new TextElement("a");
		element.userData = 5;
		Assert.equals(5, element.userData);
		element.userData = null;
		Assert.isNull(element.userData);
	}

	public function test_textIsReadOnly()
	{
		var group:ContentElement = new GroupElement();
		assertError(ReferenceError, 1074, function() group.text = "a");
		var graphic:ContentElement = new GraphicElement();
		assertError(ReferenceError, 1074, function() graphic.text = "a");
		Assert.equals("", graphic.text);

		// of a text element it is not, whatever the variable's type
		var text:ContentElement = new TextElement();
		text.text = "a";
		Assert.equals("a", text.text);
	}

	public function test_textBlock()
	{
		var first = new TextElement("ab");
		var graphic = new GraphicElement();
		var deep = new TextElement("cde");
		var last = new TextElement("f");
		var inner = new GroupElement(list([graphic, deep, last]));
		var empty = new TextElement("");
		var none = new TextElement();
		var end = new TextElement("g");
		var group = new GroupElement(list([first, inner, empty, none, end]));
		for (element in ([group, first, inner, deep] : Array<ContentElement>))
		{
			Assert.isNull(element.textBlock);
			Assert.equals(-1, element.textBlockBeginIndex);
		}

		// a graphic is one character, which is three bytes where a String holds those
		var one = graphic.rawText.length;
		var block = new TextBlock(group);
		for (element in ([group, first, inner, graphic, deep, last, empty, none, end] : Array<ContentElement>))
		{
			Assert.isTrue(element.textBlock == block);
		}
		Assert.equals(0, group.textBlockBeginIndex);
		Assert.equals(0, first.textBlockBeginIndex);
		Assert.equals(2, inner.textBlockBeginIndex);
		Assert.equals(2, graphic.textBlockBeginIndex);
		Assert.equals(2 + one, deep.textBlockBeginIndex);
		Assert.equals(5 + one, last.textBlockBeginIndex);
		Assert.equals(6 + one, empty.textBlockBeginIndex);
		Assert.equals(6 + one, none.textBlockBeginIndex);
		Assert.equals(6 + one, end.textBlockBeginIndex);

		first.text = "longer";
		Assert.equals(10 + one, end.textBlockBeginIndex);

		var removed = group.replaceElements(1, 2, null);
		Assert.isTrue(removed[0] == inner);
		Assert.isNull(inner.textBlock);
		Assert.isNull(deep.textBlock);
		Assert.equals(-1, deep.textBlockBeginIndex);
		Assert.equals(6, end.textBlockBeginIndex);

		block.content = null;
		Assert.isNull(group.textBlock);
		Assert.equals(-1, end.textBlockBeginIndex);
	}

	public function test_contentOfABlockIsTaken()
	{
		var element = new TextElement("a");
		var block = new TextBlock(element);
		assertError(ArgumentError, 2004, function() new GroupElement(list([element])));
		Assert.isTrue(element.textBlock == block);

		var graphic = new GraphicElement();
		var other = new TextBlock(graphic);
		assertError(ArgumentError, 2004, function() new GroupElement(list([graphic])));
		Assert.isTrue(graphic.textBlock == other);

		var group = new GroupElement();
		var third = new TextBlock(group);
		assertError(ArgumentError, 2004, function() new GroupElement(list([group])));
		Assert.isTrue(group.textBlock == third);

		block.content = null;
		var free = new GroupElement(list([element]));
		Assert.isTrue(element.groupElement == free);
	}
}

private class OwnElement extends ContentElement
{
	public function new()
	{
		super();
	}
}
