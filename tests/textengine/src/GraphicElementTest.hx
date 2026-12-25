package;

import openfl.display.Shape;
import openfl.display.Sprite;
import openfl.text.engine.GraphicElement;
import utest.Assert;

class GraphicElementTest extends EngineTest
{
	public function test_defaults()
	{
		var element = new GraphicElement();
		Assert.isNull(element.graphic);
		Assert.equals(15.0, element.elementWidth);
		Assert.equals(15.0, element.elementHeight);
		Assert.equals("", element.text);
		Assert.equals("\uFDEF", element.rawText);
	}

	public function test_size()
	{
		var element = new GraphicElement(null, 20, 30);
		Assert.equals(20.0, element.elementWidth);
		Assert.equals(30.0, element.elementHeight);
		// nothing is refused
		for (value in [5.5, 0.0, -1.0, 1e7])
		{
			element.elementWidth = value;
			element.elementHeight = value + 1;
			Assert.equals(value, element.elementWidth);
			Assert.equals(value + 1, element.elementHeight);
		}
	}

	public function test_graphicIsPutIntoAContainer()
	{
		var parent = new Sprite();
		var shape = new Shape();
		shape.x = 3;
		parent.addChild(shape);
		var element = new GraphicElement(shape);
		Assert.isTrue(element.graphic == shape);
		var container = shape.parent;
		Assert.isOfType(container, Sprite);
		Assert.isFalse(container == parent);
		Assert.equals(0, parent.numChildren);
		Assert.isNull(container.parent);
		Assert.equals(1, container.numChildren);
		Assert.equals(3.0, shape.x);

		// another graphic takes its place in the same container
		var other = new Shape();
		element.graphic = other;
		Assert.isNull(shape.parent);
		Assert.isTrue(other.parent == container);
		Assert.equals(1, container.numChildren);

		element.graphic = null;
		Assert.isNull(element.graphic);
		Assert.isNull(other.parent);
		Assert.equals(0, container.numChildren);
	}

	public function test_graphicOfTwoElements()
	{
		var shape = new Shape();
		var first = new GraphicElement(shape);
		var container = shape.parent;
		var second = new GraphicElement(shape);
		Assert.isFalse(shape.parent == container);
		Assert.equals(0, container.numChildren);
		Assert.isTrue(first.graphic == shape);
		Assert.isTrue(second.graphic == shape);
	}

	public function test_graphicMovedElsewhere()
	{
		var shape = new Shape();
		var element = new GraphicElement(shape);
		var parent = new Sprite();
		parent.addChild(shape);
		Assert.isTrue(element.graphic == shape);
		element.graphic = null;
		Assert.isNull(element.graphic);
	}
}
