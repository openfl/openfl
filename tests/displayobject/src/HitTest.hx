package;

import openfl.display.DisplayObject;
import openfl.display.Stage;
import openfl.geom.Matrix;

class HitTest
{
	/** What `hitTestPoint()` gives for an object on the stage, where these tests have one only in Flash. **/
	@:access(openfl.display.DisplayObject)
	public static function test(object:DisplayObject, x:Float, y:Float, shapeFlag:Bool):Bool
	{
		#if flash
		return object.hitTestPoint(x, y, shapeFlag);
		#else
		if (object.stage != null) return object.hitTestPoint(x, y, shapeFlag);

		var stage = Type.createEmptyInstance(Stage);
		stage.__renderTransform = new Matrix();
		object.stage = stage;
		var hit = object.hitTestPoint(x, y, shapeFlag);
		object.stage = null;
		return hit;
		#end
	}
}
