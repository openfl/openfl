package openfl.utils._internal;

import openfl.display.Sprite;
import openfl.geom.Point;
import openfl.geom.Rectangle;

/**
	An object that follows the mouse or a touch point.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
@:access(openfl.geom.Matrix)
@SuppressWarnings("checkstyle:FieldDocComment")
class SpriteDrag
{
	public var bounds:Rectangle;
	public var lockCenter:Bool;
	public var object:Sprite;
	// Where the mouse or the touch point was, on the stage
	public var stageX:Float;
	public var stageY:Float;
	// Whether the object was not moved yet
	public var waiting:Bool;
	// Where the object would be without the bounds, in its parent
	public var x:Float;
	public var y:Float;

	private var objectX:Float;
	private var objectY:Float;

	public function new(object:Sprite, stageX:Float, stageY:Float, lockCenter:Bool, bounds:Rectangle)
	{
		this.object = object;
		this.stageX = stageX;
		this.stageY = stageY;
		this.lockCenter = lockCenter;
		this.bounds = bounds == null ? null : normalize(bounds);
		waiting = true;
		x = objectX = object.x;
		y = objectY = object.y;
	}

	public function moveTo(stageX:Float, stageY:Float):Void
	{
		waiting = false;

		var place = toParent(stageX, stageY);

		if (lockCenter)
		{
			x = place.x;
			y = place.y;
		}
		else
		{
			// It goes on from where the program put it
			if (object.x != objectX) x = object.x;
			if (object.y != objectY) y = object.y;

			// Both in the parent as it is now, as that may have moved, or be another one
			var last = toParent(this.stageX, this.stageY);
			x += place.x - last.x;
			y += place.y - last.y;
		}

		this.stageX = stageX;
		this.stageY = stageY;

		object.x = bounds == null ? x : Math.max(bounds.x, Math.min(bounds.right, x));
		object.y = bounds == null ? y : Math.max(bounds.y, Math.min(bounds.bottom, y));
		objectX = object.x;
		objectY = object.y;
	}

	private function toParent(stageX:Float, stageY:Float):Point
	{
		var point = new Point(stageX, stageY);
		if (object.parent != null) object.parent.__getWorldTransform().__transformInversePoint(point);
		return point;
	}

	private static function normalize(bounds:Rectangle):Rectangle
	{
		return new Rectangle(Math.min(bounds.x, bounds.right), Math.min(bounds.y, bounds.bottom), Math.abs(bounds.width), Math.abs(bounds.height));
	}
}
