package openfl.geom;

#if !flash
import haxe.io.FPHelper;
import openfl.display.DisplayObject;
import openfl.errors.ArgumentError;
import openfl.errors.TypeError;
import openfl.utils._internal.Lib;

/**
	The `PerspectiveProjection` class provides an easy way to assign or modify the perspective
	transformations of a display object and all of its children. For more complex or custom
	perspective transformations, use the `Matrix3D` class. While the `PerspectiveProjection` class
	provides basic three-dimensional presentation properties, the `Matrix3D` class provides more
	detailed control over the three-dimensional presentation of display objects.

	Projection is a way of representing a three-dimensional object in a two-dimensional space,
	like a cube projected onto a computer screen. Perspective projection uses a viewing frustum
	(a rectangular pyramid) to model and project a three-dimensional world and its objects on the screen.
	The viewing frustum becomes increasingly wider as it moves further from the origin of the viewpoint.
	The origin of the viewpoint could be a camera or the eyes of an observer facing the screen.
	The projected perspective produces the illusion of three dimensions with depth and distance,
	where the objects closer to the screen appear larger than the objects farther from the screen.

	![Frustum viewing area](/images/frustum.jpg)

	A default `PerspectiveProjection` object is a framework defined for perspective transformation of
	the root object, based on the field of view and aspect ratio (dimensions) of the stage.
	The projection center, the vanishing point, is set to the center of the stage, which means the
	three-dimensional display objects disappear toward the center of the stage as they move
	back in the z axis. The default viewpoint is at point (0,0) looking down the positive z axis.
	The y-axis points down toward the bottom of the screen. You can gain access to the root display
	object's perspective projection settings and change the field of view and projection center
	properties of the perspectiveProjection property through the root object's `DisplayObject.transform`
	property.

	You can also set a different perspective projection setting for a display object through the parent's
	perspective projection. First, create a `PerspectiveProjection` object and set its `fieldOfView` and
	projectionCenter properties. Next, assign the `PerspectiveProjection` object to the parent display
	object using the `DisplayObject.transform` property. The specified projection matrix and transformation
	will then apply to all the display object's three-dimensional children.
**/
#if !openfl_debug
@:fileXml('tags="haxe,release"')
@:noDebug
#end
@:access(openfl.display.DisplayObject)
class PerspectiveProjection
{
	@SuppressWarnings("checkstyle:FieldDocComment")
	@:dox(hide) @:noCompletion public static inline var TO_RADIAN:Float = 0.01745329251994329577; // Math.PI / 180

	/**
		Specifies an angle, as a degree between 0 and 180, for the field of view in three dimensions.
		This value determines how strong the perspective transformation and distortion apply to a
		three-dimensional display object with a non-zero z-coordinate.

		A degree close to 0 means that the screen's two-dimensional x- and y-coordinates are roughly
		the same as the three-dimensional x-, y-, and z-coordinates with little or no distortion.
		In other words, for a small angle, a display object moving down the z axis appears to stay
		near the same size and moves little.

		A value close to 180 degrees results in a fisheye lens effect: positions with a z value smaller
		than 0 are magnified, while positions with a z value larger than 0 are minimized. With a
		large angle, a display object moving down the z axis appears to change size quickly and moves
		a great distance. If the field of view is set to 0 or 180, nothing is seen on the screen.

		The default value is 55.

		@throws ArgumentError The value is not greater than 0 and less than 180.
	**/
	public var fieldOfView(get, set):Float;

	/**
		The distance between the eye or the viewpoint's origin (0,0,0) and the display object located
		in the z axis. During the perspective transformation, the `focalLength` is calculated dynamically
		using the angle of the field of view and a width: the width of the content (`loaderInfo.width`),
		which does not change with the window, for the projection of a display object other than the
		stage, 500 otherwise. Setting `focalLength` changes `fieldOfView` to match.

		@throws ArgumentError The value is not greater than 0.
	**/
	public var focalLength(get, set):Float;

	/**
		A two-dimensional point representing the center of the projection, the vanishing point for the display object.

		The projectionCenter property is an offset to the default registration point that is the upper left of the stage,
		point (0,0). The default projection transformation center is in the middle of the stage, which means the
		three-dimensional display objects disappear toward the center of the stage as they move backwards in the z axis.
		A new `PerspectiveProjection` has its center at (250, 250); the root's default is the center of the
		content (`loaderInfo.width` and `loaderInfo.height`), which stays when the window is resized.

		Reading the property returns a copy, and setting it copies the given point.

		@throws TypeError The value is `null`.
	**/
	public var projectionCenter(get, set):Point;

	// Set on the objects that Transform.perspectiveProjection returns: they read and write the
	// display object's projection, as in Flash, while it has one, and their own values once it is removed
	@:noCompletion private var __displayObject:DisplayObject;
	@:noCompletion private var __fieldOfView:Float;
	@:noCompletion private var __projectionCenter:Point;

	#if openfljs
	@:noCompletion private static function __init__()
	{
		untyped Object.defineProperties(PerspectiveProjection.prototype, {
			"fieldOfView": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_fieldOfView (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_fieldOfView (v); }")
			},
			"focalLength": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_focalLength (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_focalLength (v); }")
			},
			"projectionCenter": {
				get: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function () { return this.get_projectionCenter (); }"),
				set: untyped #if haxe4 js.Syntax.code #else __js__ #end ("function (v) { return this.set_projectionCenter (v); }")
			},
		});
	}
	#end

	/**
		Creates an instance of a PerspectiveProjection object, with a field of view of 55 degrees and
		its projection center at (250, 250).
	**/
	public function new()
	{
		__fieldOfView = 55;
		__projectionCenter = new Point(250, 250);
	}

	/**
		Returns the underlying Matrix3D object of the display object.

		A display object, like the root object, can have a `PerspectiveProjection` object without needing a `Matrix3D`
		property defined for its transformations. In fact, use either a `PerspectiveProjection` or a `Matrix3D` object
		to specify the perspective transformation. If when using the `PerspectiveProjection` object, a `Matrix3D`
		object was needed, the `toMatrix3D()` method can retrieve the underlying `Matrix3D` object of the display object.
		For example, the `toMatrix3D()` method can be used with the `Utils3D.projectVectors()` method.

		The matrix scales x and y by `focalLength` and copies z into w. It does not include `projectionCenter`.

		@return The underlying `Matrix3D` object.
	**/
	public function toMatrix3D():Matrix3D
	{
		return toMatrix3DToOutput(null);
	}

	/**
		Returns the underlying Matrix3D object of the display object.

		A display object, like the root object, can have a `PerspectiveProjection` object without needing a `Matrix3D`
		property defined for its transformations. In fact, use either a `PerspectiveProjection` or a `Matrix3D` object
		to specify the perspective transformation. If when using the `PerspectiveProjection` object, a `Matrix3D`
		object was needed, the `toMatrix3D()` method can retrieve the underlying `Matrix3D` object of the display object.
		For example, the `toMatrix3D()` method can be used with the `Utils3D.projectVectors()` method.

		@param output An optional Matrix3D to be set to the underlying Matrix3D, avoiding the creation of a new object.
		@return The underlying `Matrix3D` object.
	**/
	public function toMatrix3DToOutput(output:Matrix3D):Matrix3D
	{
		if (output == null)
		{
			output = new Matrix3D();
		}

		var focalLength = get_focalLength();
		var rawData = output.rawData;

		for (i in 0...16)
		{
			rawData[i] = 0;
		}

		rawData[0] = focalLength;
		rawData[5] = focalLength;
		rawData[10] = 1;
		rawData[11] = 1;

		return output;
	}

	// The projection to read: the display object's while it has one, or this one
	@:noCompletion private function __getSource():PerspectiveProjection
	{
		var source = __displayObject != null ? __displayObject.__perspectiveProjection : null;
		return source != null ? source : this;
	}

	// The projection to change: the display object's, where the stage and the root store their default for
	// it, or this one. __changed() follows.
	@:noCompletion private function __getTarget():PerspectiveProjection
	{
		var target = __displayObject != null ? __displayObject.__getPerspectiveProjection(true) : null;
		return target != null ? target : this;
	}

	@:noCompletion private function __changed(target:PerspectiveProjection):Void
	{
		if (target != this)
		{
			// AIR 32 (air-oracle): once the display object's is removed, this one has the values it wrote last
			__copyFrom(target);
			// The display object draws again with the changed projection
			__displayObject.__setRenderDirty();
		}
	}

	@:noCompletion private function __copyFrom(projection:PerspectiveProjection):Void
	{
		__fieldOfView = projection.__fieldOfView;
		__projectionCenter.copyFrom(projection.__projectionCenter);
	}

	// Flash measures the focal length against the width of the content for a display object's projection, but
	// against 500 for the stage's own and for one that belongs to no display object
	@:noCompletion private function __getWidth():Float
	{
		if (__displayObject != null && __displayObject.stage != __displayObject)
		{
			var size = new Point();
			__getContentSize(size);
			return size.x;
		}

		return 500;
	}

	// The size that projections are measured against, into `size`: the content's own, in Flash the one written
	// in the SWF file, so it stays when the window is resized. With no window, 500 by 500.
	@:noCompletion private static function __getContentSize(size:Point):Void
	{
		var loaderInfo = Lib.current.__loaderInfo;

		if (loaderInfo != null && loaderInfo.width > 0 && loaderInfo.height > 0)
		{
			size.setTo(loaderInfo.width, loaderInfo.height);
		}
		else
		{
			size.setTo(500, 500);
		}
	}

	// Flash stores the focal length as a 32-bit float
	@:noCompletion private static function __getFocalLength(fieldOfView:Float, width:Float):Float
	{
		return FPHelper.i32ToFloat(FPHelper.floatToI32((width / 2) / Math.tan(fieldOfView * TO_RADIAN / 2)));
	}

	// Getters & Setters
	@:noCompletion private function get_fieldOfView():Float
	{
		return __getSource().__fieldOfView;
	}

	@:noCompletion private function set_fieldOfView(value:Float):Float
	{
		if (!(value > 0 && value < 180))
		{
			throw new ArgumentError("Error #2182: Invalid fieldOfView value.  The value must be greater than 0 and less than 180.", 2182);
		}

		var target = __getTarget();
		target.__fieldOfView = value;
		__changed(target);
		return value;
	}

	@:noCompletion private function get_focalLength():Float
	{
		return __getFocalLength(get_fieldOfView(), __getWidth());
	}

	@:noCompletion private function set_focalLength(value:Float):Float
	{
		if (!(value > 0 && value < Math.POSITIVE_INFINITY))
		{
			throw new ArgumentError("Error #2186: Invalid focalLength " + value + ".", 2186);
		}

		var target = __getTarget();
		target.__fieldOfView = 2 * Math.atan((__getWidth() / 2) / value) * 180 / Math.PI;
		__changed(target);
		return value;
	}

	@:noCompletion private function get_projectionCenter():Point
	{
		return __getSource().__projectionCenter.clone();
	}

	@:noCompletion private function set_projectionCenter(value:Point):Point
	{
		if (value == null)
		{
			throw new TypeError("Error #2007: Parameter point must be non-null.", 2007);
		}

		var target = __getTarget();
		target.__projectionCenter.setTo(value.x, value.y);
		__changed(target);
		return value;
	}
}
#else
typedef PerspectiveProjection = flash.geom.PerspectiveProjection;
#end
