package;

import openfl.display.DisplayObject;
import openfl.display.InteractiveObject;
import openfl.display.MorphShape;
import openfl.display.Shape;
import openfl.display.Sprite;
import utest.Assert;
import utest.Test;

class MorphShapeTest extends Test
{
	public function test_type()
	{
		for (object in ([new Shape(), new Sprite()] : Array<DisplayObject>))
		{
			Assert.isFalse((object is MorphShape));
		}
		Assert.equals(DisplayObject, Type.getSuperClass(MorphShape));
	}

	#if !flash
	public function test_new_()
	{
		// AIR throws an ArgumentError, but the class of a library's shape tween may use it
		var shape:DisplayObject = @:privateAccess new MorphShape();
		Assert.isOfType(shape, MorphShape);
		Assert.isFalse((shape is InteractiveObject));
	}
	#end
}
